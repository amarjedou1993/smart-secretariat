import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/directory/directory_screen.dart';

void main() {
  final dirs = {for (final d in DemoData.directorates) d.id: d};
  Person byId(String id) => DemoData.people.firstWhere((p) => p.id == id);

  test('search ignores accents, case and word order', () {
    expect(matchesPerson(byId('p-ac'), 'aichetou', dirs), isTrue);
    expect(matchesPerson(byId('p-ac'), 'CHEIKH aïchetou', dirs), isTrue);
    expect(matchesPerson(byId('p-ac'), 'mariem', dirs), isFalse);
  });

  test('search matches directorate and Arabic title', () {
    expect(matchesPerson(byId('p-sb'), 'patrimoine', dirs), isTrue);
    expect(matchesPerson(byId('p-fs'), 'القانونية', dirs), isTrue);
  });

  testWidgets('directory shows cards, filters by category and search, opens details', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        surfaceProvider.overrideWithValue(Surface.dashboard),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 5, 10, 47)),
      ],
      child: const SmartSecretariatApp(),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'admin@demo.mr');
    await tester.enterText(find.byType(TextField).at(1), 'demo1234');
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Ouvrir l'annuaire"));
    await tester.pumpAndSettle();
    expect(find.text('Annuaire'), findsOneWidget);
    expect(find.byType(PersonCard), findsWidgets);

    await tester.tap(find.text('Conseillers').first);
    await tester.pumpAndSettle();
    expect(find.byType(PersonCard), findsNWidgets(2));

    await tester.tap(find.text('Tous'));
    await tester.enterText(find.byType(TextField), 'mint ahmed');
    await tester.pumpAndSettle();
    expect(find.byType(PersonCard), findsOneWidget);

    await tester.tap(find.byType(PersonCard));
    await tester.pumpAndSettle();
    expect(find.text('Fermer'), findsOneWidget);
  });
}
