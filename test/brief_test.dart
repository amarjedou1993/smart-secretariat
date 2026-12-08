import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/brief.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/brief/brief_screen.dart';

import 'helpers.dart';

Future<(ProviderContainer, SilentAnnouncer)> _pump(
  WidgetTester tester,
  DateTime at, {
  Size size = const Size(1280, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository()..profile = DemoData.ministerProfile;
  await auth.signInWithPin(DemoData.ministerProfile, '1234');
  final announcer = SilentAnnouncer();
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.device),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => at),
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
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return (container, announcer);
}

Instruction _instruction(
  String id, {
  DateTime? due,
  InstructionStatus status = InstructionStatus.inProgress,
}) => Instruction(
  id: id,
  groupId: id,
  title: id,
  toPersonId: 'p',
  toName: 'P',
  fromName: 'Monsieur le Ministre',
  createdAt: DateTime(2026, 12, 1),
  dueAt: due,
  status: status,
);

AudienceRequest _request(String id, {bool urgent = false, int day = 6}) =>
    AudienceRequest(
      id: id,
      fromUid: 'u',
      fromPersonId: 'p',
      fromName: 'P',
      fromTitleFr: '',
      fromTitleAr: '',
      subject: id,
      minutes: 30,
      createdAt: DateTime(2026, 12, day),
      urgent: urgent,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    BriefSchedule.enabled = true;
  });
  tearDown(() => BriefSchedule.enabled = false);

  test('the brief sorts what matters', () {
    final now = DateTime(2026, 12, 7, 8);
    final vip = DemoData.visitorCategories.firstWhere((c) => c.id == 'vip');
    final citizen = DemoData.visitorCategories.firstWhere(
      (c) => c.alert != AlertStyle.special,
    );
    Appointment appt(String id, int hour, VisitorCategory c) => Appointment(
      id: id,
      hostId: 'minister',
      visitorName: id,
      categoryId: c.id,
      start: DateTime(2026, 12, 7, hour),
    );
    final b = buildBrief(
      now: now,
      agenda: [
        appt('later', 15, citizen),
        appt('vip', 10, vip),
        Appointment(
          id: 'gone',
          hostId: 'minister',
          visitorName: 'gone',
          categoryId: citizen.id,
          start: DateTime(2026, 12, 7, 11),
          status: AppointmentStatus.cancelled,
        ),
      ],
      categories: {for (final c in DemoData.visitorCategories) c.id: c},
      meetings: const [],
      audiences: [_request('old'), _request('urgent', urgent: true, day: 7)],
      instructions: [
        _instruction('late2', due: DateTime(2026, 12, 6)),
        _instruction('late5', due: DateTime(2026, 12, 2)),
        _instruction('today', due: DateTime(2026, 12, 7, 17)),
        _instruction(
          'closed',
          due: DateTime(2026, 12, 1),
          status: InstructionStatus.validated,
        ),
        _instruction('check', status: InstructionStatus.done),
      ],
    );
    expect(b.appointments.map((a) => a.id), ['vip', 'later']);
    expect(b.vip.map((a) => a.id), ['vip']);
    expect(b.requests.map((r) => r.id), ['urgent', 'old']);
    expect(b.late.map((i) => i.id), ['late5', 'late2']);
    expect(b.dueToday.map((i) => i.id), ['today']);
    expect(b.toValidate.map((i) => i.id), ['check']);
    expect(b.toDecide, 3);
    expect(b.calm, isFalse);
  });

  testWidgets('it opens by itself once a day after 8:00, and reads aloud', (
    tester,
  ) async {
    final (container, announcer) = await _pump(
      tester,
      DateTime(2026, 12, 7, 10, 47),
    );
    expect(find.byType(BriefScreen), findsOneWidget);
    expect(findText('Bonjour, Monsieur le Ministre'), findsOneWidget);
    expect(findText('Programme du jour', skipOffstage: false), findsOneWidget);

    await tester.tap(findText('Écouter le point'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      announcer.spoken.single,
      startsWith('fr:Bonjour, Monsieur le Ministre. Aujourd\'hui'),
    );

    // Seen once today: it no longer comes back.
    container.read(routerProvider).go('/');
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(await container.read(briefScheduleProvider).due(), isFalse);
    expect(find.byType(BriefScreen), findsNothing);
  });

  testWidgets('before 8:00 the home screen stays', (tester) async {
    final (container, _) = await _pump(tester, DateTime(2026, 12, 7, 7, 30));
    expect(find.byType(BriefScreen), findsNothing);
    expect(container.read(routerProvider).state.uri.toString(), '/');
  });

  testWidgets('the brief fits a phone', (tester) async {
    final (container, _) = await _pump(
      tester,
      DateTime(2026, 12, 7, 10, 47),
      size: const Size(390, 844),
    );
    expect(find.byType(BriefScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(container.read(routerProvider).state.uri.toString(), '/brief');
  });
}
