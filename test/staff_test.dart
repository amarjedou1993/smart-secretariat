import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/staff.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/core/widgets/ui.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/staff/my_space_screen.dart';

import 'helpers.dart';

final _clock = DateTime(2026, 12, 7, 10, 47);

Future<(ProviderContainer, SilentAnnouncer)> _pump(
  WidgetTester tester,
  Future<void> Function(FakeAuthRepository) signIn, {
  Size size = const Size(1440, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository();
  await signIn(auth);
  final announcer = SilentAnnouncer();
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.dashboard),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => _clock),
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

void main() {
  testWidgets('a director only gets "Mon espace", without the directory', (
    tester,
  ) async {
    final (container, _) = await _pump(tester, _director);
    expect(find.byType(MySpaceScreen), findsOneWidget);
    expect(findText('Annuaire'), findsNothing);
    expect(findText('Sidi Mohamed Ould Brahim'), findsWidgets);

    // The directory is refused even by address.
    container.read(routerProvider).go('/directory');
    await tester.pumpAndSettle();
    expect(find.byType(MySpaceScreen), findsOneWidget);

    // Availability, seen by everyone else.
    await tester.tap(findText('En réunion'));
    await tester.pumpAndSettle();
    expect(container.read(presenceProvider).value?['p-sb'], Presence.meeting);
  });

  testWidgets('a director asks for an audience and hears the answer', (
    tester,
  ) async {
    final (container, announcer) = await _pump(tester, _director);
    // The reminder that opens over the corner leaves first.
    await tester.pump(const Duration(seconds: 21));
    await tester.pumpAndSettle();
    await tester.ensureVisible(findText('Demander une audience').first);
    await tester.pumpAndSettle();
    await tester.tap(findText('Demander une audience').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).first,
      'Programme du festival des villes anciennes',
    );
    await tester.tap(findText('Urgent'));
    await tester.pump();
    await tester.tap(findText('Envoyer la demande'));
    await tester.pumpAndSettle();

    final mine = container.read(myAudiencesProvider).value!;
    final sent = mine.firstWhere((r) => r.subject.startsWith('Programme'));
    expect(sent.status, AudienceStatus.pending);
    expect(sent.urgent, isTrue);
    expect(sent.fromPersonId, 'p-sb');

    // The minister declines with a note: the director is told at once.
    await container
        .read(audienceRepositoryProvider)
        .update(
          sent.copyWith(
            status: AudienceStatus.declined,
            note: 'Voyez d’abord le Secrétaire général.',
            decidedBy: 'Monsieur le Ministre',
          ),
        );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(findText('Réponse à votre demande'), findsOneWidget);
    expect(announcer.chimes, greaterThan(0));
    await tester.pump(const Duration(seconds: 21));
    await tester.pumpAndSettle();
  });

  testWidgets('a director confirms the time the minister proposed', (
    tester,
  ) async {
    final (container, _) = await _pump(tester, _director);
    await tester.dragUntilVisible(
      findText('Confirmer ce moment'),
      find.byType(PageListView).last,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(findText('Confirmer ce moment'));
    await tester.pumpAndSettle();

    final r = container
        .read(myAudiencesProvider)
        .value!
        .firstWhere((r) => r.id == 'aud-dir');
    expect(r.status, AudienceStatus.accepted);
    expect(r.appointmentId, isNotNull);
    final day = DateTime(_clock.year, _clock.month, _clock.day + 1);
    final agenda = await container
        .read(agendaRepositoryProvider)
        .watchRange('minister', day, day.add(const Duration(days: 1)))
        .first;
    final a = agenda.firstWhere((a) => a.audienceId == 'aud-dir');
    expect(a.start, day.add(const Duration(hours: 11, minutes: 30)));
    expect(a.visitorName, 'Sidi Mohamed Ould Brahim');
  });

  testWidgets('the minister accepts a request: it goes into the agenda', (
    tester,
  ) async {
    showAllPages();
    final (container, _) = await _pump(
      tester,
      (a) => a.signInWithPin(DemoData.ministerProfile, '1234'),
    );
    await tester.tap(findText('Audiences').first);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Préparation du Conseil des ministres de jeudi'),
      findsWidgets, // in the list and in the detail pane
    );
    await tester.tap(findText('Accepter').first);
    await tester.pumpAndSettle();
    await tester.tap(findText('Accepter').last);
    await tester.pumpAndSettle();

    final r = container
        .read(audiencesProvider)
        .value!
        .firstWhere((r) => r.id == 'aud-sg');
    expect(r.status, AudienceStatus.accepted);
    expect(r.decidedBy, 'Monsieur le Ministre');
    final day = DateTime(_clock.year, _clock.month, _clock.day + 1);
    expect(r.scheduledStart, day.add(const Duration(hours: 9)));
    final agenda = await container
        .read(agendaRepositoryProvider)
        .watchRange('minister', day, day.add(const Duration(days: 1)))
        .first;
    expect(agenda.any((a) => a.audienceId == 'aud-sg'), isTrue);
  });

  testWidgets('a new portrait waits for the secretariat before it shows', (
    tester,
  ) async {
    final (container, _) = await _pump(
      tester,
      (a) => a.signInWithEmail('secretariat@demo.mr', 'demo1234'),
    );
    const photo = 'data:image/jpeg;base64,AAAA';
    final me = DemoData.people.firstWhere((p) => p.id == 'p-sb');
    await container
        .read(photoRequestRepositoryProvider)
        .submit(
          PhotoRequest(
            personId: me.id,
            personName: me.fullName,
            photo: photo,
            requestedAt: _clock,
          ),
        );
    var people = await container
        .read(directoryRepositoryProvider)
        .watchPeople()
        .first;
    expect(
      people.firstWhere((p) => p.id == 'p-sb').photoUrl,
      'asset:assets/demo/p-sb.jpg',
    );

    final pending = await container
        .read(photoRequestRepositoryProvider)
        .watchAll()
        .first;
    await container.read(staffServiceProvider).approvePhoto(pending.single);
    people = await container
        .read(directoryRepositoryProvider)
        .watchPeople()
        .first;
    expect(people.firstWhere((p) => p.id == 'p-sb').photoUrl, photo);
    expect(
      await container.read(photoRequestRepositoryProvider).watchAll().first,
      isEmpty,
    );
  });
}
