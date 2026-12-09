import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';

void main() {
  testWidgets('language switch and Android back keep the page', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = FakeAuthRepository();
    await auth.signInWithPin(DemoData.ministerProfile, '1234');
    final c = ProviderContainer(
      overrides: [
        surfaceProvider.overrideWithValue(Surface.device),
        authRepositoryProvider.overrideWithValue(auth),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 7, 30)),
        announcerProvider.overrideWithValue(SilentAnnouncer()),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const SmartSecretariatApp(),
      ),
    );
    await tester.pumpAndSettle();
    c.read(routerProvider).go('/agenda');
    await tester.pumpAndSettle();
    expect(c.read(routerProvider).state.uri.path, '/agenda');
    await tester.tap(find.text('Menu').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('العربية'));
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(c.read(routerProvider).state.uri.path, '/agenda');
    // Back closes the menu sheet and stays on the agenda.
    expect(find.text('العربية'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('العربية'), findsNothing);
    expect(c.read(routerProvider).state.uri.path, '/agenda');
    // With nothing open, back returns to the previous screen.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(c.read(routerProvider).state.uri.path, '/');
  });
}
