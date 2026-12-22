import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';

import 'package:smart_secretariat/core/widgets/ui.dart';

import 'helpers.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester, Surface surface) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          surfaceProvider.overrideWithValue(surface),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 5, 10, 47)),
        ],
        child: const SmartSecretariatApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tablet: PIN 1234 opens the welcome screen, sign-out returns', (
    tester,
  ) async {
    await pumpApp(tester, Surface.device);
    expect(findText('Entrez votre code personnel'), findsOneWidget);

    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.bySemanticsLabel(d));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.textContaining('Bonjour'), findsOneWidget);

    await tester.tap(find.byTooltip('Se déconnecter'));
    await tester.pumpAndSettle();
    expect(findText('Entrez votre code personnel'), findsOneWidget);
  });

  testWidgets('tablet: a wrong PIN shows the error and clears', (tester) async {
    await pumpApp(tester, Surface.device);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.bySemanticsLabel('9'));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(findText('Code incorrect, réessayez'), findsOneWidget);
  });

  testWidgets('switches to Arabic with right-to-left layout', (tester) async {
    await pumpApp(tester, Surface.device);
    await tester.tap(findText('العربية').first);
    await tester.pumpAndSettle();
    expect(findText('أدخل رمزك الشخصي'), findsOneWidget);
    final dir = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(dir.textDirection, TextDirection.rtl);
  });

  testWidgets('dashboard: e-mail sign-in', (tester) async {
    await pumpApp(tester, Surface.dashboard);
    await tester.enterText(find.byType(TextField).at(0), 'secretariat@demo.mr');
    await tester.enterText(find.byType(TextField).at(1), 'demo1234');
    await tester.tap(findText('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bonjour'), findsOneWidget);
  });

  testWidgets('dashboard: missing e-mail is named, and follows the language', (
    tester,
  ) async {
    await pumpApp(tester, Surface.dashboard);
    await tester.tap(findText('Se connecter'));
    await tester.pumpAndSettle();
    expect(findText("Saisissez l'adresse e-mail."), findsOneWidget);
    await tester.tap(findText('العربية').first);
    await tester.pumpAndSettle();
    expect(findText('أدخل البريد الإلكتروني.'), findsOneWidget);
    expect(findText("Saisissez l'adresse e-mail."), findsNothing);

    await tester.enterText(find.byType(TextField).at(0), 'secretariat');
    await tester.tap(find.byType(PillButton).last);
    await tester.pumpAndSettle();
    expect(find.textContaining('nom@culture.gov.mr'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'secretariat@demo.mr');
    await tester.tap(find.byType(PillButton).last);
    await tester.pumpAndSettle();
    expect(findText('أدخل كلمة المرور.'), findsOneWidget);
  });

  testWidgets('dashboard: from Arabic back to French, the error and the '
      'typed text stay', (tester) async {
    await pumpApp(tester, Surface.dashboard);
    await tester.tap(findText('العربية').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'secretariat');
    await tester.tap(find.byType(PillButton).last);
    await tester.pumpAndSettle();
    expect(find.textContaining('مثال'), findsOneWidget);
    await tester.tap(findText('Français').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Adresse e-mail incomplète'), findsOneWidget);
    expect(find.text('secretariat'), findsOneWidget);
  });

  testWidgets('dashboard: forgot password asks for the e-mail, then sends', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          surfaceProvider.overrideWithValue(Surface.dashboard),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: const SmartSecretariatApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(findText('Mot de passe oublié ?'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Saisissez d\'abord votre e-mail'),
      findsOneWidget,
    );
    expect(auth.resetsSent, isEmpty);

    await tester.enterText(find.byType(TextField).first, 'Amar@Demo.mr');
    await tester.tap(findText('Mot de passe oublié ?'));
    await tester.pumpAndSettle();
    expect(auth.resetsSent, ['amar@demo.mr']);
    expect(find.textContaining('Si un compte existe pour'), findsOneWidget);
  });
}
