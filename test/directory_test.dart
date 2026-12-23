import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/core/widgets/select.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/structure.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/core/photo.dart';
import 'package:smart_secretariat/features/admin/directory_admin_screen.dart';
import 'package:smart_secretariat/features/directory/directory_screen.dart';
import 'package:image/image.dart' as img;

import 'dart:typed_data';

import 'helpers.dart';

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

  testWidgets(
    'directory shows cards, filters by category and search, opens details',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            surfaceProvider.overrideWithValue(Surface.dashboard),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            clockProvider.overrideWithValue(
              () => DateTime(2026, 12, 5, 10, 47),
            ),
          ],
          child: const SmartSecretariatApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'admin@demo.mr');
      await tester.enterText(find.byType(TextField).at(1), 'demo1234');
      await tester.tap(findText('Se connecter'));
      await tester.pumpAndSettle();

      // The sidebar builds its entries lazily: scroll it to this one.
      final sidebar = find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is ListView && w.controller != null,
        ),
        matching: find.byType(Scrollable),
      );
      for (var i = 0; i < 10 && findText('Annuaire').evaluate().isEmpty; i++) {
        final s = tester.state<ScrollableState>(sidebar.first);
        s.position.jumpTo(s.position.pixels + 120);
        await tester.pump();
      }
      await tester.ensureVisible(findText('Annuaire').first);
      await tester.pumpAndSettle();
      await tester.tap(findText('Annuaire').first);
      await tester.pumpAndSettle();
      expect(find.byType(DirectoryScreen), findsOneWidget);
      expect(find.byType(PersonCard), findsWidgets);

      await tester.ensureVisible(findFilter('Conseillers'));
      await tester.pumpAndSettle();
      await tester.tap(findFilter('Conseillers'));
      await tester.pumpAndSettle();
      expect(find.byType(PersonCard), findsNWidgets(3));

      await tester.ensureVisible(findFilter('Tous'));
      await tester.pumpAndSettle();
      await tester.tap(findFilter('Tous'));
      await tester.enterText(find.byType(TextField), 'mint ahmed');
      await tester.pumpAndSettle();
      expect(find.byType(PersonCard), findsOneWidget);

      await tester.tap(find.byType(PersonCard));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Fermer'), findsOneWidget);
    },
  );

  test('portrait is cropped square, resized and stored as JPEG', () {
    final src = img.Image(width: 800, height: 400);
    final uri = portraitDataUri(
      Uint8List.fromList(img.encodePng(src)),
      size: 320,
    )!;
    expect(uri, startsWith('data:image/jpeg;base64,'));
    expect(photoProvider(uri), isA<MemoryImage>());
    expect(portraitDataUri(Uint8List.fromList([1, 2, 3])), isNull);
  });

  testWidgets('admin adds a person who then appears in the directory', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          surfaceProvider.overrideWithValue(Surface.dashboard),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 5, 10, 47)),
        ],
        child: const SmartSecretariatApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'secretariat@demo.mr');
    await tester.enterText(find.byType(TextField).at(1), 'demo1234');
    await tester.tap(findText('Se connecter'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(findText("Gérer l'annuaire").first);
    await tester.pumpAndSettle();
    await tester.tap(findText("Gérer l'annuaire").first);
    await tester.pumpAndSettle();
    expect(find.byType(DirectoryAdminScreen), findsOneWidget);

    await tester.tap(findText('Ajouter une personne'));
    await tester.pumpAndSettle();
    await tester.tap(findText('Enregistrer'));
    await tester.pumpAndSettle();
    // Each field says what it misses.
    expect(findText('Saisissez le prénom et le nom.'), findsOneWidget);
    expect(findText('Saisissez la fonction en français.'), findsOneWidget);
    expect(findText('Saisissez la fonction en arabe.'), findsOneWidget);
    expect(findText('Choisissez une catégorie.'), findsOneWidget);

    // Switching language re-translates the errors, nothing stays behind.
    final locale = ProviderScope.containerOf(
      tester.element(find.byType(DirectoryAdminScreen)),
    ).read(localeProvider.notifier);
    locale.set(const Locale('ar'));
    await tester.pumpAndSettle();
    expect(findText('أدخل الاسم الكامل.'), findsOneWidget);
    expect(findText('اختر فئة.'), findsOneWidget);
    expect(findText('Saisissez le prénom et le nom.'), findsNothing);
    locale.set(const Locale('fr'));
    await tester.pumpAndSettle();
    expect(findText('Saisissez le prénom et le nom.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Zeinebou Mint Test');
    await tester.enterText(fields.at(1), 'Conseillère culturelle');
    await tester.enterText(fields.at(2), 'مستشارة ثقافية');
    await tester.tap(find.byType(AppSelect<String?>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(findText('Conseillers').last);
    await tester.pumpAndSettle();
    await tester.tap(findText('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'zeinebou');
    await tester.pumpAndSettle();
    expect(findText('Zeinebou Mint Test'), findsOneWidget);
  });

  testWidgets(
    'naming someone in an official post fills the form and closes the post',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            surfaceProvider.overrideWithValue(Surface.dashboard),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            clockProvider.overrideWithValue(
              () => DateTime(2026, 12, 5, 10, 47),
            ),
          ],
          child: const SmartSecretariatApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).at(0),
        'secretariat@demo.mr',
      );
      await tester.enterText(find.byType(TextField).at(1), 'demo1234');
      await tester.tap(findText('Se connecter'));
      await tester.pumpAndSettle();

      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
          .read(routerProvider)
          .go('/admin/directory');
      await tester.pumpAndSettle();
      expect(find.byType(DirectoryAdminScreen), findsOneWidget);

      await tester.tap(findText('Ajouter une personne'));
      await tester.pumpAndSettle();
      final ref = ProviderScope.containerOf(
        tester.element(find.byType(DirectoryAdminScreen)),
      );
      final sub = ref.listen(openPostsProvider, (_, _) {});
      addTearDown(sub.close);
      bool open() => sub.read().any((o) => o.post.id == 'culture-head');

      await tester.tap(find.byType(AppSelect<String?>).first);
      await tester.pumpAndSettle();
      // The list opens with its search field ready.
      tester.testTextInput.enterText('Directeur de la Cu');
      await tester.pumpAndSettle();
      await tester.tap(findText('Directeur de la Culture').last);
      await tester.pumpAndSettle();
      expect(open(), isTrue);
      expect(findText('Directeurs'), findsWidgets);
      expect(findText('Direction de la Culture'), findsWidgets);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Zeinebou Mint Test',
      );
      await tester.tap(findText('Enregistrer'));
      await tester.pumpAndSettle();
      expect(find.byType(AppSelect<String?>), findsNothing);
      expect(open(), isFalse);
    },
  );
}
