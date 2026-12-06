import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/features/agenda/agenda_screen.dart';
import 'package:smart_secretariat/features/auth/login_screen.dart';

Future<ProviderContainer> _start(
  WidgetTester tester,
  FakeAuthRepository auth, {
  Size size = const Size(1440, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.dashboard),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 10, 47)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const SmartSecretariatApp(),
    ),
  );
  return container;
}

void main() {
  testWidgets('reload on a page: no login flash, the same page comes back', (
    tester,
  ) async {
    // The browser address after a reload.
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/agenda';
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
    auth.restoreLater(const Duration(milliseconds: 900));

    await _start(tester, auth);
    // Frame by frame while the session is restored: never the login page.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(LoginScreen), findsNothing, reason: 'frame $i');
    }
    await tester.pumpAndSettle();
    expect(find.byType(AgendaScreen), findsOneWidget);
  });

  testWidgets('no saved session: the login page, without a detour', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await _start(tester, auth);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('phone menu: switching language relabels every link', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
    await _start(tester, auth, size: const Size(390, 844));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Annuaire'), findsOneWidget);
    // The running build is named at the bottom of the menu.
    expect(find.text('Version dev', skipOffstage: false), findsOneWidget);
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(find.text('Annuaire'), findsNothing);
    expect(find.text('الدليل'), findsOneWidget);
    expect(find.text('القائمة'), findsOneWidget);
  });
}
