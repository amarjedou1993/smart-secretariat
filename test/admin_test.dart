import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/admin.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/meetings.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/core/widgets/app_shell.dart' show FormDialog;
import 'package:smart_secretariat/core/widgets/select.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/admin/audit_screen.dart';
import 'package:smart_secretariat/features/admin/devices_screen.dart';
import 'package:smart_secretariat/features/admin/settings_screen.dart';

import 'helpers.dart';

final _clock = DateTime(2026, 12, 7, 10, 47);

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Future<void> Function(FakeAuthRepository) signIn, {
  Surface surface = Surface.dashboard,
}) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository();
  await signIn(auth);
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(surface),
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

Future<void> _admin(FakeAuthRepository a) =>
    a.signInWithEmail('admin@demo.mr', 'demo1234');

Future<void> _minister(FakeAuthRepository a) =>
    a.signInWithPin(DemoData.ministerProfile, '1234');

void main() {
  testWidgets('actions are written to the audit log the admin reads', (
    tester,
  ) async {
    // The minister convenes a meeting: one line in the log, in his name.
    final c = await _pump(tester, _minister);
    await c
        .read(meetingServiceProvider)
        .save(
          title: 'Comité du patrimoine',
          start: _clock.add(const Duration(days: 2)),
          minutes: 60,
          invitees: [DemoData.people.first],
        );
    await tester.pumpAndSettle();
    final log = await c.read(auditRepositoryProvider).watchRecent().first;
    final line = log.firstWhere((e) => e.target == 'Comité du patrimoine');
    expect(line.action, AuditAction.meetingConvened);
    expect(line.actorName, 'Monsieur le Ministre');
    // Only the super-admin reads it.
    final sub = c.listen(auditLogProvider, (_, _) {});
    await tester.pump();
    expect(sub.read().value, isEmpty);
  });

  testWidgets('the admin filters the audit timeline by area', (tester) async {
    final c = await _pump(tester, _admin);
    c.read(routerProvider).go('/admin/audit');
    await tester.pumpAndSettle();
    expect(find.byType(AuditScreen), findsOneWidget);
    expect(
      find.textContaining(
        'a enregistré un visiteur',
        findRichText: true,
        skipOffstage: false,
      ),
      findsWidgets,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('area-meetings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('area-meetings')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('a enregistré un visiteur', findRichText: true),
      findsNothing,
    );
    expect(
      find.textContaining('a convoqué une réunion', findRichText: true),
      findsWidgets,
    );
  });

  testWidgets('devices show who is live and who went quiet', (tester) async {
    final c = await _pump(tester, _admin);
    c.read(routerProvider).go('/admin/devices');
    await tester.pumpAndSettle();
    expect(find.byType(DevicesScreen), findsOneWidget);
    expect(findText('2 en ligne sur 3'), findsOneWidget);
    expect(findText('Conservation du patrimoine'), findsOneWidget);
  });

  testWidgets('a tablet reports itself when signed in', (tester) async {
    final c = await _pump(tester, _minister, surface: Surface.device);
    final all = await c.read(deviceRepositoryProvider).watchAll().first;
    final me = all.firstWhere((d) => d.uid == 'u-minister');
    expect(me.lastSeen, _clock);
    expect(me.role, Role.minister);
  });

  testWidgets('settings change the ministry name and meeting places', (
    tester,
  ) async {
    final c = await _pump(tester, _admin);
    c.read(routerProvider).go('/admin/settings');
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    // One section at a time: Ministère, then Réunions.
    await tester.tap(
      find.descendant(
        of: find.byType(ChoiceChip),
        matching: findText('Ministère'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).first,
      'Ministère de la Culture et des Arts',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(ChoiceChip),
        matching: findText('Réunions'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Salle Chinguetti');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.tap(findText('Enregistrer'));
    await tester.pumpAndSettle();
    final s = c.read(settingsProvider);
    expect(s.ministryFr, 'Ministère de la Culture et des Arts');
    expect(s.rooms, contains('Salle Chinguetti'));
    expect(findText('Ministère de la Culture et des Arts'), findsWidgets);
  });

  testWidgets('a wall-screen tablet account needs no person', (tester) async {
    final c = await _pump(tester, _admin);
    c.read(routerProvider).go('/admin/accounts');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer un compte').first);
    await tester.pumpAndSettle();
    // Pick the role « Écran d'accueil »: the person field goes away.
    await tester.tap(
      find.descendant(
        of: find.byType(FormDialog),
        matching: find.byType(AppSelect<Role>),
      ),
    );
    await tester.pumpAndSettle();
    // More than 7 roles: the open list has its own search field.
    await tester.enterText(
      find.byWidgetPredicate((w) => w is TextField && w.autofocus),
      'Écran',
    );
    await tester.pumpAndSettle();
    final option = find.descendant(
      of: find.byType(ListView).last,
      matching: find.textContaining("Écran d'accueil"),
    );
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(find.text("Personne de l'annuaire"), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, '4321');
    await tester.tap(find.text('Enregistrer').last);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.textContaining('CODE'),
      ),
      findsOneWidget,
    );
    final accounts = await c.read(accountRepositoryProvider).watchAll().first;
    expect(accounts.where((a) => a.role == Role.wallScreen), hasLength(2));
  });
}
