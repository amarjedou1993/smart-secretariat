import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/folders.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/features/home/principal_home.dart';

import 'helpers.dart';

final _clock = DateTime(2026, 12, 7, 10, 47);

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Future<void> Function(FakeAuthRepository) signIn,
  Size size,
) async {
  tester.view.physicalSize = size;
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

void main() {
  testWidgets('the minister signs a folder from the home in one tap', (
    tester,
  ) async {
    final c = await _pump(
      tester,
      (a) => a.signInWithPin(DemoData.ministerProfile, '1234'),
      const Size(1440, 900),
    );
    expect(find.byType(PrincipalHome), findsOneWidget);
    // The home heading, and the « À décider » entry of the simple mode.
    expect(findText('À décider'), findsWidgets);
    expect(find.textContaining("Aujourd'hui"), findsWidgets);
    final before = c.read(waitingFoldersProvider).length;
    expect(before, greaterThan(0));
    await tester.ensureVisible(findText('Marquer signé').first);
    await tester.pumpAndSettle();
    await tester.tap(findText('Marquer signé').first);
    await tester.pumpAndSettle();
    expect(c.read(waitingFoldersProvider).length, before - 1);
  });

  testWidgets('on a phone the SG sees the visa action on the home', (
    tester,
  ) async {
    await _pump(
      tester,
      (a) => a.signInWithEmail('sg@demo.mr', 'demo1234'),
      const Size(390, 844),
    );
    expect(find.byType(PrincipalHome), findsOneWidget);
    // Just below « Faire venir ».
    await tester.drag(find.byType(PrincipalHome), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(findText('Viser · au Ministre'), findsWidgets);
  });
}
