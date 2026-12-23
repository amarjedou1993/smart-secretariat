import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/meetings.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/staff.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/meetings/meetings_screen.dart';

import 'helpers.dart';

final _clock = DateTime(2026, 12, 7, 10, 47);

Future<(ProviderContainer, SilentAnnouncer)> _pump(
  WidgetTester tester,
  Future<void> Function(FakeAuthRepository) signIn, {
  Size size = const Size(1440, 900),
  DateTime? at,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository();
  await signIn(auth);
  final announcer = SilentAnnouncer();
  final when = at ?? _clock;
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.dashboard),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => when),
      announcerProvider.overrideWithValue(announcer),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const SmartSecretariatApp(),
    ),
  );
  await tester.pumpAndSettle();
  return (container, announcer);
}

Future<void> _director(FakeAuthRepository a) =>
    a.signInWithEmail('directeur@demo.mr', 'demo1234');

Future<void> _minister(FakeAuthRepository a) =>
    a.signInWithPin(DemoData.ministerProfile, '1234');

Person _person(String id) => DemoData.people.firstWhere((p) => p.id == id);

void main() {
  testWidgets('the minister convenes a meeting and sees the board', (
    tester,
  ) async {
    final (container, _) = await _pump(tester, _minister);
    container.read(routerProvider).go('/meetings');
    await tester.pumpAndSettle();
    expect(find.byType(MeetingsScreen), findsOneWidget);
    expect(find.byType(MeetingCard), findsWidgets);
    expect(
      findText('Préparation du Festival des villes anciennes'),
      findsWidgets,
    );

    // The form names what is missing.
    await tester.tap(findText('Nouvelle réunion'));
    await tester.pumpAndSettle();
    await tester.tap(findText('Convoquer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('objet'), findsWidgets);

    await tester.enterText(
      find.byType(TextField).first,
      'Bilan de la Nuit des musées',
    );
    // Six people first; the others are found by name.
    for (final (typed, name) in [
      ('ahmed s', 'Ahmed Salem Ould Mohamed'),
      ('sidi m', 'Sidi Mohamed Ould Brahim'),
    ]) {
      await tester.enterText(
        find.widgetWithText(TextField, 'Nom ou fonction'),
        typed,
      );
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
        tester.element(findText(name).last),
        alignment: .5,
      );
      await tester.pumpAndSettle();
      await tester.tap(findText(name).last);
    }
    await tester.pumpAndSettle();
    await tester.tap(findText('Convoquer'));
    await tester.pumpAndSettle();

    final all = container.read(meetingsProvider).value!;
    final m = all.firstWhere((m) => m.title == 'Bilan de la Nuit des musées');
    expect(m.inviteeIds, containsAll(['p-as', 'p-sb']));
    expect(
      m.invitees.every((i) => i.response == MeetingResponse.pending),
      isTrue,
    );
    expect(findText('Bilan de la Nuit des musées'), findsOneWidget);
  });

  testWidgets('a director is invited, answers, and is represented', (
    tester,
  ) async {
    final (container, announcer) = await _pump(tester, _director);
    expect(findText('Mes réunions', skipOffstage: false), findsWidgets);

    // A new invitation arrives while the director is signed in.
    final m = await container
        .read(meetingServiceProvider)
        .save(
          title: 'Comité des manuscrits',
          // The alert compares with the real clock: keep it ahead of now.
          start: DateTime.now().add(const Duration(days: 1)),
          minutes: 60,
          invitees: [_person('p-sb')],
        );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(findText('Invitation à une réunion'), findsOneWidget);
    expect(announcer.chimes, greaterThan(0));
    await tester.pump(const Duration(seconds: 21));
    await tester.pumpAndSettle();

    Meeting mine() => container
        .read(myMeetingsProvider)
        .value!
        .firstWhere((x) => x.id == m.id);
    await container
        .read(meetingServiceProvider)
        .respond(
          mine(),
          MeetingResponse.represented,
          delegate: 'Brahim Ould Ely',
        );
    await tester.pumpAndSettle();
    final me = mine().inviteeOf('p-sb')!;
    expect(me.response, MeetingResponse.represented);
    expect(me.delegate, 'Brahim Ould Ely');
  });

  testWidgets('a decision becomes an instruction for its owner', (
    tester,
  ) async {
    final (container, _) = await _pump(tester, _minister);
    final svc = container.read(meetingServiceProvider);
    final m = container
        .read(meetingsProvider)
        .value!
        .firstWhere((m) => m.id == 'meet-d1');
    await svc.addDecision(
      m,
      text: 'Arrêter la liste des sites du Festival',
      person: _person('p-ma'),
      dueAt: _clock.add(const Duration(days: 5)),
      asInstruction: true,
    );
    await tester.pumpAndSettle();
    final after = container
        .read(meetingsProvider)
        .value!
        .firstWhere((m) => m.id == 'meet-d1');
    final d = after.decisions.single;
    expect(d.instructionId, isNotNull);
    final ins = container
        .read(instructionsProvider)
        .value!
        .firstWhere((i) => i.id == d.instructionId);
    expect(ins.toPersonId, 'p-ma');
    expect(ins.title, 'Arrêter la liste des sites du Festival');
    expect(ins.status, InstructionStatus.sent);
  });

  testWidgets('present invitees show "en réunion" while it runs', (
    tester,
  ) async {
    // 16:20: the Festival meeting (16:00, 90 min) is under way.
    final (container, _) = await _pump(
      tester,
      _minister,
      at: DateTime(2026, 12, 7, 16, 20),
    );
    final presence = container.read(presenceProvider).value!;
    expect(presence['p-as'], Presence.meeting);
    expect(presence['p-ma'], Presence.meeting);
    expect(presence['p-ac'], isNot(Presence.meeting));
  });

  testWidgets('a director asks for a meeting with a body; it is convened', (
    tester,
  ) async {
    final (container, _) = await _pump(tester, _director);
    final svc = container.read(meetingServiceProvider);
    final me = _person('p-sb');
    final r = await svc.request(
      me: me,
      subject: 'Exposition des manuscrits à la presse',
      urgent: false,
      minutes: 60,
      preferred: [_clock.add(const Duration(days: 2))],
      organIds: const ['org-presse'],
      attendeeIds: const ['p-ma'],
    );
    expect(r.kind, RequestKind.meeting);
    expect(r.status, AudienceStatus.pending);

    // The minister or the secretariat accepts: the meeting is created.
    final start = _clock.add(const Duration(days: 2, hours: 1));
    final organs = {for (final o in DemoData.organs) o.id: o};
    final m = await svc.acceptRequest(
      r,
      start,
      people: DemoData.people,
      organs: organs,
    );
    expect(m.inviteeIds, containsAll(['p-sb', 'p-ma']));
    expect(m.organIds, ['org-presse']);
    expect(m.guests.single.name, 'Mohamed Vall Ould Sidi');
    expect(m.requestId, r.id);
    await tester.pumpAndSettle();
    final after = container
        .read(myAudiencesProvider)
        .value!
        .firstWhere((x) => x.id == r.id);
    expect(after.status, AudienceStatus.accepted);
    expect(after.meetingId, m.id);
    expect(after.scheduledStart, start);
  });

  testWidgets('an urgent meeting request rings the minister', (tester) async {
    final (container, announcer) = await _pump(tester, _minister);
    await container
        .read(audienceRepositoryProvider)
        .create(
          AudienceRequest(
            id: '',
            kind: RequestKind.meeting,
            fromUid: 'u-dir',
            fromPersonId: 'p-sb',
            fromName: 'Sidi Mohamed Ould Brahim',
            fromTitleFr: 'Conservateur national du patrimoine',
            fromTitleAr: 'المحافظ الوطني للتراث',
            subject: 'Incident au musée',
            urgent: true,
            minutes: 30,
            organIds: const ['org-musees'],
            createdAt: _clock,
          ),
        );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(findText('Demande de réunion urgente'), findsOneWidget);
    expect(announcer.spoken, isNotEmpty);
    await tester.pump(const Duration(seconds: 41));
    await tester.pumpAndSettle();
  });

  testWidgets('bodies under supervision show in the directory', (tester) async {
    final (container, _) = await _pump(tester, _minister);
    container.read(routerProvider).go('/directory');
    await tester.pumpAndSettle();
    await tester.ensureVisible(findFilter('Organismes sous tutelle'));
    await tester.pumpAndSettle();
    await tester.tap(findFilter('Organismes sous tutelle'));
    await tester.pumpAndSettle();
    expect(findText('Agence nationale de presse'), findsOneWidget);
    await tester.tap(findText('Agence nationale de presse'));
    await tester.pumpAndSettle();
    expect(findText('Khadijetou Mint Ahmed'), findsOneWidget);
  });

  testWidgets('the minutes: for the desk as they are written, for the others '
      'once the meeting is closed', (tester) async {
    const size = Size(420, 1600);
    final button = findText('Compte rendu');
    Future<void> open(ProviderContainer c, String title) async {
      c.read(routerProvider).go('/meetings');
      await tester.pumpAndSettle();
      await tester.ensureVisible(findText(title).first);
      await tester.pumpAndSettle();
      await tester.tap(findText(title).first);
      await tester.pumpAndSettle();
    }

    const running = 'Préparation du Festival des villes anciennes';
    const closed = 'Numérisation des manuscrits de Chinguetti';
    var (c, _) = await _pump(tester, _minister, size: size);
    await open(c, running);
    // It starts at 16:00.
    expect(button, findsNothing);

    (c, _) = await _pump(
      tester,
      _minister,
      size: size,
      at: DateTime(2026, 12, 7, 16, 20),
    );
    await open(c, running);
    expect(button, findsOneWidget);

    (c, _) = await _pump(tester, _minister, size: size);
    await open(c, closed);
    await tester.tap(button);
    await tester.pump(const Duration(seconds: 1));
    expect(findText('Compte rendu de réunion'), findsOneWidget);
    expect(findText('Imprimer · PDF'), findsOneWidget);
    expect(find.byTooltip('Partager'), findsOneWidget);
  });
}
