import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/theme_mode.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';

/// Phones and tablets: every tappable thing is big enough for a thumb (Android: 48 dp)
/// and has a name a screen reader can say, and every text on screen meets
/// the WCAG AA contrast ratio, in the Ivoire look and in the night look.
void main() {
  const routes = [
    '/',
    '/folders',
    '/agenda',
    '/speeches',
    '/programme',
    '/visitors',
    '/audiences',
    '/instructions',
    '/meetings',
    '/performance',
    '/protocol',
    '/admin/protocol',
    '/calls',
    '/directory',
    '/notifications',
    '/brief',
    '/decide',
    '/summons',
    '/me',
  ];
  // 880 high: a heading cut in two by the floating tab bar measures the bar,
  // not the heading.
  for (final size in const [Size(390, 880), Size(1280, 800)])
    for (final look in [LookMode.light, LookMode.night]) {
      for (final who in [
        'minister',
        'secretariat@demo.mr',
        'directeur@demo.mr',
        'discours@demo.mr',
        'protocole@demo.mr',
      ]) {
        // The staff with permissions: the pages they add to « Mon espace ».
        final pages = switch (who) {
          'discours@demo.mr' => const ['/speeches'],
          'protocole@demo.mr' => const ['/programme'],
          _ => routes,
        };
        for (final r in pages) {
          testWidgets('$who $r ${look.name} ${size.width.toInt()}', (
            tester,
          ) async {
            final before = LookModeController.fallback;
            LookModeController.fallback = look;
            addTearDown(() => LookModeController.fallback = before);
            final handle = tester.ensureSemantics();
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            final auth = FakeAuthRepository();
            if (who == 'minister') {
              await auth.signInWithPin(DemoData.ministerProfile, '1234');
            } else {
              await auth.signInWithEmail(who, 'demo1234');
            }
            final c = ProviderContainer(
              overrides: [
                surfaceProvider.overrideWithValue(Surface.device),
                authRepositoryProvider.overrideWithValue(auth),
                clockProvider.overrideWithValue(
                  () => DateTime(2026, 12, 7, 10, 47),
                ),
              ],
            );
            addTearDown(c.dispose);
            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: c,
                child: const SmartSecretariatApp(),
              ),
            );
            for (var i = 0; i < 10; i++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
            c.read(routerProvider).go(r);
            for (var i = 0; i < 10; i++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            // The banner that drops in at the opening leaves first: its shadow
            // lies over the words under it.
            await tester.pump(const Duration(seconds: 21));
            await tester.pump(const Duration(milliseconds: 600));
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            handle.dispose();
          });
        }
      }
    }
}
