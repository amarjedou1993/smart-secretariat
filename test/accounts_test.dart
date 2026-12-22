import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/features/auth/login_screen.dart';

import 'helpers.dart';

Future<void> pumpApp(
  WidgetTester tester,
  Surface surface,
  FakeAuthRepository auth,
) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        surfaceProvider.overrideWithValue(surface),
        authRepositoryProvider.overrideWithValue(auth),
        accountRepositoryProvider.overrideWithValue(FakeAccountRepository()),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 5, 10, 47)),
      ],
      child: const SmartSecretariatApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('new tablet: enrolment code, then PIN pad', (tester) async {
    await pumpApp(tester, Surface.device, FakeAuthRepository(profile: null));
    expect(find.byType(EnrolForm), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'nope');
    await tester.tap(findText('Attribuer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Code inconnu'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'demo01');
    await tester.tap(findText('Attribuer'));
    await tester.pumpAndSettle();
    expect(find.byType(PinPad), findsOneWidget);

    await tester.tap(find.textContaining('Changer de personne'));
    await tester.pumpAndSettle();
    expect(find.byType(EnrolForm), findsOneWidget);
  });

  testWidgets('super-admin creates a tablet account and gets its code', (
    tester,
  ) async {
    await pumpApp(tester, Surface.dashboard, FakeAuthRepository());
    await tester.enterText(find.byType(TextField).at(0), 'admin@demo.mr');
    await tester.enterText(find.byType(TextField).at(1), 'demo1234');
    await tester.tap(findText('Se connecter'));
    await tester.pumpAndSettle();

    // The sidebar builds its entries lazily: scroll it to this one.
    final sidebar = find.descendant(
      of: find.byWidgetPredicate((w) => w is ListView && w.controller != null),
      matching: find.byType(Scrollable),
    );
    for (
      var i = 0;
      i < 10 && findText('Comptes et rôles').evaluate().isEmpty;
      i++
    ) {
      final s = tester.state<ScrollableState>(sidebar.first);
      s.position.jumpTo(s.position.pixels + 120);
      await tester.pump();
    }
    await tester.ensureVisible(findText('Comptes et rôles').first);
    await tester.pumpAndSettle();
    await tester.tap(findText('Comptes et rôles').first);
    await tester.pumpAndSettle();
    expect(findText('Secrétariat'), findsWidgets);

    await tester.tap(findText('Créer un compte'));
    await tester.pumpAndSettle();
    await tester.tap(findText("Personne de l'annuaire"));
    await tester.pumpAndSettle();
    await tester.ensureVisible(findText('Sidi Mohamed Ould Brahim').last);
    await tester.pumpAndSettle();
    await tester.tap(findText('Sidi Mohamed Ould Brahim').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '4321');
    await tester.tap(findText('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('saisissez ce code'), findsOneWidget);
  });

  testWidgets('the secretariat cannot open accounts', (tester) async {
    await pumpApp(tester, Surface.dashboard, FakeAuthRepository());
    await tester.enterText(find.byType(TextField).at(0), 'secretariat@demo.mr');
    await tester.enterText(find.byType(TextField).at(1), 'demo1234');
    await tester.tap(findText('Se connecter'));
    await tester.pumpAndSettle();
    expect(findText('Comptes et rôles'), findsNothing);
  });
}
