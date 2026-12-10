import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/summons.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/summons/summons_screen.dart';

import 'helpers.dart';

final _clock = DateTime(2026, 12, 7, 10, 47);

Future<(ProviderContainer, SilentAnnouncer)> _pump(
  WidgetTester tester,
  Future<void> Function(FakeAuthRepository) signIn,
) async {
  tester.view.physicalSize = const Size(1440, 900);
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

Summon _to(String personId) => Summon(
  id: '',
  toPersonId: personId,
  toName: 'Secrétariat',
  fromName: 'Monsieur le Ministre',
  urgency: SummonUrgency.urgent,
  createdAt: _clock,
);

void main() {
  testWidgets('the minister summons from the directory and follows it', (
    tester,
  ) async {
    showAllPages();
    final (container, announcer) = await _pump(
      tester,
      (a) => a.signInWithPin(DemoData.ministerProfile, '1234'),
    );
    container.read(routerProvider).go('/directory');
    await tester.pumpAndSettle();
    await tester.ensureVisible(findText('Sidi Mohamed Ould Brahim').first);
    await tester.pumpAndSettle();
    await tester.tap(findText('Sidi Mohamed Ould Brahim').first);
    await tester.pumpAndSettle();
    await tester.tap(findText('Convoquer'));
    await tester.pumpAndSettle();
    await tester.tap(findText('Immédiate'));
    await tester.tap(findText('Envoyer la convocation'));
    await tester.pumpAndSettle();
    final sent = container.read(todaySummonsProvider).value!;
    expect(sent.single.toPersonId, 'p-sb');
    expect(sent.single.urgency, SummonUrgency.immediate);

    await tester.tap(findText('Convocations').first);
    await tester.pumpAndSettle();
    expect(find.byType(SummonCard), findsOneWidget);

    // The director answers from their tablet: the minister sees it.
    await container
        .read(summonRepositoryProvider)
        .setStatus(sent.single.id, SummonStatus.coming, at: _clock);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(findText('Réponse à la convocation'.toUpperCase()), findsOneWidget);
    expect(announcer.chimes, greaterThan(0));
    await tester.tap(findText('Marquer arrivé'));
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(
      container.read(todaySummonsProvider).value!.single.status,
      SummonStatus.arrived,
    );
  });

  testWidgets('the person summoned gets a full-screen call and answers', (
    tester,
  ) async {
    final (container, announcer) = await _pump(
      tester,
      (a) => a.signInWithEmail('secretariat@demo.mr', 'demo1234'),
    );
    await container.read(summonRepositoryProvider).send(_to('secretariat'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(SummonAlert), findsOneWidget);
    expect(announcer.spoken, ['fr:summon']);
    await tester.tap(findText("J'arrive"));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SummonAlert), findsNothing);
    expect(
      container.read(todaySummonsProvider).value!.single.status,
      SummonStatus.coming,
    );
  });
}
