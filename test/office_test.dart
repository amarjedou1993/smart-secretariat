import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/folders.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/reception.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/staff.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';

import 'helpers.dart';

/// The Secretary General's office: his own agenda, waiting room, requests
/// and parapheurs, and the « visa » that sends a folder on to the minister.
final _clock = DateTime(2026, 12, 7, 10, 47);

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Future<void> Function(FakeAuthRepository) signIn,
) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository();
  await signIn(auth);
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.dashboard),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => _clock),
      announcerProvider.overrideWithValue(SilentAnnouncer()),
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
  return container;
}

Future<void> _sg(FakeAuthRepository a) =>
    a.signInWithEmail('sg@demo.mr', 'demo1234');
Future<void> _minister(FakeAuthRepository a) =>
    a.signInWithPin(DemoData.ministerProfile, '1234');
Future<void> _admin(FakeAuthRepository a) =>
    a.signInWithEmail('admin@demo.mr', 'demo1234');

void main() {
  testWidgets('the SG sees his own office, not the minister\'s', (
    tester,
  ) async {
    final c = await _pump(tester, _sg);
    expect(c.read(officeProvider), Office.sg);
    final waiting = c.read(waitingFoldersProvider);
    expect(waiting.map((f) => f.id).toSet(), {'fol-sg1', 'fol-sg2', 'fol-sg3'});
    expect(
      c.read(todayVisitsProvider).value!.every((v) => v.hostId == 'sg'),
      isTrue,
    );
    expect(c.read(pendingAudiencesProvider).map((r) => r.id), ['aud-to-sg']);

    c.read(routerProvider).go('/agenda');
    await tester.pumpAndSettle();
    expect(findText('Agenda du Secrétaire général'), findsOneWidget);
  });

  testWidgets('the SG approves a folder: it moves to the minister', (
    tester,
  ) async {
    final c = await _pump(tester, _sg);
    c.read(routerProvider).go('/folders');
    await tester.pumpAndSettle();
    await tester.tap(findText('Viser · au Ministre').first);
    await tester.pumpAndSettle();
    final all = await c.read(folderRepositoryProvider).watchAll().first;
    final moved = all.firstWhere((f) => f.id == 'fol-sg3');
    expect(moved.hostId, 'minister');
    expect(moved.visaed, isTrue);
    expect(moved.isWaiting, isTrue);
    // Still followed by the SG, as « transmis », but off his desk.
    expect(
      c.read(waitingFoldersProvider).map((f) => f.id),
      isNot(contains('fol-sg3')),
    );
    expect(
      c.read(foldersProvider).value!.map((f) => f.id),
      contains('fol-sg3'),
    );
  });

  testWidgets('the minister only sees folders the SG approved', (tester) async {
    final c = await _pump(tester, _minister);
    final waiting = c.read(waitingFoldersProvider);
    expect(waiting, isNotEmpty);
    expect(waiting.every((f) => f.hostId == 'minister' && f.visaed), isTrue);
  });

  testWidgets('the super-admin switches between the two offices', (
    tester,
  ) async {
    final c = await _pump(tester, _admin);
    expect(c.read(officeProvider), Office.minister);
    await tester.tap(findText('Secrétaire général').first);
    await tester.pumpAndSettle();
    expect(c.read(officeProvider), Office.sg);
    expect(c.read(hostIdProvider), 'sg');
  });

  test('a request names the office it is for', () {
    final r = DemoData.audiences(_clock).firstWhere((r) => r.id == 'aud-to-sg');
    expect(Office.fromHost(r.hostId), Office.sg);
    expect(
      AudienceRequest.fromMap(r.id, {...r.toMap(), 'hostId': null}).hostId,
      'minister',
    );
  });
}
