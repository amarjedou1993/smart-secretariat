import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/core/widgets/app_shell.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';

import 'helpers.dart';

Future<ProviderContainer> _pump(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository();
  await auth.signInWithPin(DemoData.ministerProfile, '1234');
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.device),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 10, 47)),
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
  testWidgets('the minister\'s phone: three tabs, the rest one tap away', (
    tester,
  ) async {
    final c = await _pump(tester, const Size(390, 844));
    for (final tab in ['Maintenant', 'À décider', 'Appels', 'Menu']) {
      expect(findText(tab), findsWidgets, reason: tab);
    }
    // The secretariat's pages are not in his way.
    expect(findText('Salle d\'attente'), findsNothing);
    await tester.tap(findText('Menu'));
    await tester.pumpAndSettle();
    expect(findText('Audiences'), findsNothing);
    expect(findText('Courrier à signer'), findsNothing);
    // « Tout afficher » brings every page back.
    await tester.ensureVisible(findText('Tout afficher'));
    await tester.tap(findText('Tout afficher'));
    await tester.pumpAndSettle();
    expect(c.read(principalFullNavProvider), isTrue);
    // The menu closes by itself; opened again, it holds every page.
    expect(findText('Mode simple'), findsNothing);
    await tester.tap(findText('Menu'));
    await tester.pumpAndSettle();
    expect(findText('Audiences'), findsWidgets);
    expect(findText('Mode simple'), findsOneWidget);
    await tester.ensureVisible(findText('Mode simple'));
    await tester.pumpAndSettle();
    await tester.tap(findText('Mode simple'));
    await tester.pumpAndSettle();
    expect(c.read(principalFullNavProvider), isFalse);
  });

  testWidgets('À décider: one inbox; « Confier au secrétariat » tells the '
      'desk', (tester) async {
    final c = await _pump(tester, const Size(1440, 900));
    c.read(routerProvider).go('/decide');
    await tester.pumpAndSettle();
    // Folders, requests and instructions together.
    expect(findText('PARAPHEUR'), findsWidgets);
    final before = await c
        .read(noticeRepositoryProvider)
        .watch(Role.secretariat)
        .first;
    await tester.tap(find.byTooltip('Confier au secrétariat').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Voir avec lui');
    await tester.tap(findText('Envoyer'));
    await tester.pumpAndSettle();
    final after = await c
        .read(noticeRepositoryProvider)
        .watch(Role.secretariat)
        .first;
    expect(after.length, before.length + 1);
    final n = after.firstWhere((n) => n.kind == NoticeKind.delegated);
    expect(n.note, 'Voir avec lui');
    expect(n.link, startsWith('/'));
    expect(findText('Confié au secrétariat'), findsWidgets);
  });
}
