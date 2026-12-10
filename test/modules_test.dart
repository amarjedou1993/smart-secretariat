import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/admin.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/folders.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/staff.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/core/widgets/app_shell.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/admin/settings_screen.dart';
import 'package:smart_secretariat/l10n/app_localizations.dart';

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
  final c = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.dashboard),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => _clock),
      announcerProvider.overrideWithValue(announcer),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const SmartSecretariatApp()),
  );
  await tester.pumpAndSettle();
  return (c, announcer);
}

void main() {
  test('packs and the stored switches', () {
    expect(ModulePack.of({...AppModule.values}), ModulePack.full);
    expect(ModulePack.of({}), ModulePack.essential);
    expect(ModulePack.of(ModulePack.cabinet.on), ModulePack.cabinet);
    expect(ModulePack.of({AppModule.brief}), isNull);
    const s = AppSettings(modulesOff: {AppModule.folders, AppModule.organs});
    final back = AppSettings.fromMap(s.toMap());
    expect(back.modulesOff, {AppModule.folders, AppModule.organs});
    expect(back.has(AppModule.meetings), isTrue);
    expect(AppSettings.fromMap(const {}).modulesOff, isEmpty);
    expect(AppModule.ofPath('/folders'), AppModule.folders);
    expect(AppModule.ofPath('/agenda'), isNull);
  });

  testWidgets('a module switched off disappears, then comes back quietly', (
    tester,
  ) async {
    showAllPages();
    final (c, announcer) = await _pump(
      tester,
      (a) => a.signInWithPin(DemoData.ministerProfile, '1234'),
    );
    expect(c.read(waitingFoldersProvider), isNotEmpty);
    expect(findText('Courrier à signer'), findsWidgets);

    final settings = c.read(settingsProvider);
    await c
        .read(settingsServiceProvider)
        .save(
          settings.copyWith(
            modulesOff: {AppModule.folders, AppModule.audiences},
          ),
        );
    await tester.pumpAndSettle();
    expect(c.read(waitingFoldersProvider), isEmpty);
    expect(c.read(pendingAudiencesProvider), isEmpty);
    expect(findText('Courrier à signer'), findsNothing);
    final l = lookupAppLocalizations(const Locale('fr'));
    expect(
      navFor(
        l,
        Role.minister,
        off: c.read(modulesOffProvider),
      ).map((d) => d.path),
      isNot(contains('/folders')),
    );
    // Its page is gone too: the address leads home.
    c.read(routerProvider).go('/folders');
    await tester.pumpAndSettle();
    expect(c.read(routerProvider).state.uri.path, '/');

    // Back on: the folders return, with no burst of alerts.
    final chimes = announcer.chimes;
    await c.read(settingsServiceProvider).save(settings);
    await tester.pumpAndSettle();
    expect(c.read(waitingFoldersProvider), isNotEmpty);
    expect(c.read(pendingAudiencesProvider), isNotEmpty);
    expect(announcer.chimes, chimes);
    expect(announcer.spoken, isEmpty);
  });

  testWidgets('the super-admin picks a pack in the settings', (tester) async {
    final (c, _) = await _pump(
      tester,
      (a) => a.signInWithEmail('admin@demo.mr', 'demo1234'),
    );
    c.read(routerProvider).go('/admin/settings');
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(findText('Essentiel'));
    await tester.pumpAndSettle();
    await tester.tap(findText('Enregistrer'));
    await tester.pumpAndSettle();
    expect(c.read(settingsProvider).modulesOff, {...AppModule.values});
  });
}
