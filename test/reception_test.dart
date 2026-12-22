import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/core/theme/phosphor.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/reception.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/staff.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/core/widgets/ui.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/agenda/agenda_screen.dart';
import 'package:smart_secretariat/features/reception/alerts.dart';
import 'package:smart_secretariat/features/reception/visitors_screen.dart';

import 'helpers.dart';

final _clock = DateTime(2026, 12, 7, 10, 47);
late SilentAnnouncer _lastAnnouncer;
DateTime _now() => _clock;

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  required Future<void> Function(FakeAuthRepository) signIn,
  Size size = const Size(1440, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository();
  await signIn(auth);
  final announcer = SilentAnnouncer();
  _lastAnnouncer = announcer;
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.dashboard),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(_now),
      announcerProvider.overrideWithValue(announcer),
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

Future<void> _asAdmin(FakeAuthRepository a) =>
    a.signInWithEmail('secretariat@demo.mr', 'demo1234');
Future<void> _asMinister(FakeAuthRepository a) =>
    a.signInWithPin(DemoData.ministerProfile, '1234');

Visit _visit(String id, String cat, double rank) => Visit(
  id: id,
  hostId: pilotHostId,
  visitorName: id,
  categoryId: cat,
  arrivedAt: _clock,
  rank: rank,
);

void main() {
  final categories = {for (final c in DemoData.visitorCategories) c.id: c};

  test('a diplomat goes ahead of citizens but after other diplomats', () {
    final waiting = [
      _visit('d1', 'diplomat', 1000),
      _visit('c1', 'citizen', 2000),
      _visit('c2', 'citizen', 3000),
    ];
    final rank = rankForNewVisit(waiting, 5, categories);
    expect(rank, greaterThan(1000));
    expect(rank, lessThan(2000));
    expect(rankForNewVisit(waiting, 1, categories), greaterThan(3000));
    expect(rankForNewVisit(const [], 3, categories), 1000);
  });

  testWidgets('agenda shows the day and the details of an appointment', (
    tester,
  ) async {
    await _pumpApp(tester, signIn: _asAdmin);
    await tester.tap(findText('Agenda').first);
    await tester.pumpAndSettle();
    expect(find.byType(AgendaScreen), findsOneWidget);
    final ambassador = findText("S.E. l'Ambassadeur du Japon");
    expect(ambassador, findsOneWidget);
    await tester.tap(ambassador);
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentDetails), findsOneWidget);
    expect(findText('Reporter'), findsOneWidget);
    expect(
      findText('Coopération pour les bibliothèques de Chinguetti'),
      findsOneWidget,
    );
  });

  testWidgets(
    'phone: cancelling closes the window, leaves the list, can undo',
    (tester) async {
      await _pumpApp(tester, signIn: _asAdmin, size: const Size(390, 844));
      await tester.tap(findText('Agenda').first);
      await tester.pumpAndSettle();
      final ambassador = findText("S.E. l'Ambassadeur du Japon");
      await tester.tap(ambassador);
      await tester.pumpAndSettle();
      expect(find.byType(AppointmentDetails), findsOneWidget);
      await tester.ensureVisible(findText('Annuler le rendez-vous'));
      await tester.tap(findText('Annuler le rendez-vous'));
      await tester.pumpAndSettle();
      await tester.tap(findText('Annuler le rendez-vous').last);
      await tester.pumpAndSettle();

      expect(find.byType(AppointmentDetails), findsNothing);
      // Gone from the list: the name now only shows in the confirmation.
      expect(ambassador, findsOneWidget);
      expect(
        find.descendant(of: find.byType(SnackBar), matching: ambassador),
        findsOneWidget,
      );
      expect(findText('Rendez-vous annulé'), findsOneWidget);
      // Cancelled ones are kept at the end of the « Liste » view.
      await tester.tap(find.byIcon(PhosphorIconsBold.rows).first);
      await tester.pumpAndSettle();
      await tester.tap(findText('Liste'));
      await tester.pumpAndSettle();
      // The day list now holds free-time lines too: scroll to its end.
      await tester.scrollUntilVisible(
        findText('Voir les annulés (1)'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(PageListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(findText('Voir les annulés (1)'), findsOneWidget);

      await tester.tap(findText('Rétablir'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        ambassador,
        -200,
        scrollable: find
            .descendant(
              of: find.byType(PageListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(ambassador, findsOneWidget);
    },
  );

  testWidgets('reception registers a visitor from an appointment', (
    tester,
  ) async {
    await _pumpApp(tester, signIn: _asAdmin);
    await tester.tap(findText("Salle d'attente").first);
    await tester.pumpAndSettle();
    expect(find.byType(VisitCard), findsWidgets);
    await tester.tap(findText('Enregistrer un visiteur').first);
    await tester.pumpAndSettle();
    // Today's appointments are offered; the UNESCO delegation is a VIP.
    // The page behind also lists it under « Attendus aujourd'hui »: look
    // in the dialog's list only.
    final unesco = find.descendant(
      of: find.byType(ListView).last,
      matching: findText('Délégation de l’UNESCO'),
    );
    await tester.scrollUntilVisible(
      unesco,
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(unesco);
    await tester.pumpAndSettle();
    await tester.tap(findText('Enregistrer un visiteur').last);
    await tester.pumpAndSettle();
    // VIP priority puts the delegation first in the queue.
    final first = tester.widget<VisitCard>(find.byType(VisitCard).first);
    expect(first.visit.visitorName, 'Délégation de l’UNESCO');
    expect(first.visit.appointmentId, 'a6');
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a diplomat arrival alerts the minister in full screen', (
    tester,
  ) async {
    final container = await _pumpApp(tester, signIn: _asMinister);
    expect(find.byType(SpecialArrival), findsNothing);
    await container
        .read(receptionProvider)
        .registerVisit(visitorName: 'S.E. Ambassadeur', categoryId: 'diplomat');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SpecialArrival), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SpecialArrival),
        matching: findText('S.E. Ambassadeur'),
      ),
      findsOneWidget,
    );
    expect(_lastAnnouncer.spoken, ['fr:visitor_diplomat']);
    await tester.tap(findText('Faire entrer').last);
    await tester.pumpAndSettle();
    expect(find.byType(SpecialArrival), findsNothing);
    final visits = container.read(todayVisitsProvider).value!;
    expect(
      visits.firstWhere((v) => v.visitorName == 'S.E. Ambassadeur').status,
      VisitStatus.withHost,
    );
  });

  testWidgets('a citizen arrival only shows a banner to the minister', (
    tester,
  ) async {
    final container = await _pumpApp(tester, signIn: _asMinister);
    await container
        .read(receptionProvider)
        .registerVisit(visitorName: 'Ahmed', categoryId: 'citizen');
    await tester.pumpAndSettle();
    expect(find.byType(SpecialArrival), findsNothing);
    expect(find.textContaining('Ahmed vient d'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ahmed vient d'), findsNothing);
  });

  testWidgets('unavailable: a citizen waits in silence, a diplomat still '
      'alerts the minister', (tester) async {
    final container = await _pumpApp(tester, signIn: _asMinister);
    container.read(routerProvider).go('/visitors');
    await tester.pumpAndSettle();
    expect(findText('Disponible'), findsOneWidget);
    await tester.tap(findText('Disponible'));
    await tester.pumpAndSettle();
    expect(container.read(ministerAvailableProvider), isFalse);
    expect(findText('Indisponible'), findsOneWidget);
    expect(findText('Le Ministre est indisponible.'), findsOneWidget);

    await container
        .read(receptionProvider)
        .registerVisit(visitorName: 'Ahmed', categoryId: 'citizen');
    await tester.pumpAndSettle();
    expect(find.textContaining('Ahmed vient d'), findsNothing);

    await container
        .read(receptionProvider)
        .registerVisit(visitorName: 'S.E. Ambassadeur', categoryId: 'diplomat');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SpecialArrival), findsOneWidget);
  });

  testWidgets('the minister can receive several visitors at once', (
    tester,
  ) async {
    final container = await _pumpApp(tester, signIn: _asAdmin);
    final reception = container.read(receptionProvider);
    final a = await reception.registerVisit(
      visitorName: 'Premier invité',
      categoryId: 'official',
    );
    final b = await reception.registerVisit(
      visitorName: 'Second invité',
      categoryId: 'official',
    );
    await reception.admit(a);
    await reception.admit(b);
    container.read(routerProvider).go('/visitors');
    // The live dot keeps breathing while someone is inside: pump, not settle.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final inside = container
        .read(todayVisitsProvider)
        .value!
        .where((v) => v.status == VisitStatus.withHost)
        .map((v) => v.visitorName);
    expect(inside, containsAll(['Premier invité', 'Second invité']));
    expect(findText('Avec le Ministre · 2'), findsOneWidget);
    expect(findText("Terminer l'audience"), findsNWidgets(2));
  });

  test(
    'when the minister moves a VIP appointment, the secretariat is told',
    () async {
      final auth = FakeAuthRepository();
      await auth.signInWithPin(DemoData.ministerProfile, '1234');
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          clockProvider.overrideWithValue(_now),
        ],
      );
      addTearDown(container.dispose);
      container.listen(currentUserProvider, (_, _) {});
      container.listen(visitorCategoriesProvider, (_, _) {});
      await container.read(currentUserProvider.future);
      await container.read(visitorCategoriesProvider.future);
      final week = await container
          .read(agendaRepositoryProvider)
          .watchRange(
            pilotHostId,
            mondayOf(_clock),
            mondayOf(_clock).add(const Duration(days: 7)),
          )
          .first;
      final unesco = week.firstWhere((a) => a.categoryId == 'vip');
      final press = week.firstWhere((a) => a.categoryId == 'press');
      final service = container.read(receptionProvider);
      await service.reschedule(
        unesco,
        unesco.start.add(const Duration(days: 1)),
      );
      await service.reschedule(
        press,
        press.start.add(const Duration(hours: 1)),
      );
      final notices = await container
          .read(noticeRepositoryProvider)
          .watch(Role.secretariat)
          .first;
      expect(notices, hasLength(1));
      expect(notices.single.visitorName, unesco.visitorName);
      expect(notices.single.to, unesco.start.add(const Duration(days: 1)));
    },
  );

  testWidgets('on a tablet in portrait, the menu holds language and sign-out', (
    tester,
  ) async {
    final container = await _pumpApp(
      tester,
      signIn: _asMinister,
      size: const Size(800, 1280),
    );
    await tester.tap(findText('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(findText('العربية'));
    await tester.pumpAndSettle();
    expect(container.read(localeProvider).languageCode, 'ar');
    await tester.tap(find.byIcon(PhosphorIconsBold.signOut));
    await tester.pumpAndSettle();
    expect(container.read(authRepositoryProvider).currentUser, isNull);
  });

  testWidgets('the minister hears of appointments others put in his agenda', (
    tester,
  ) async {
    final container = await _pumpApp(tester, signIn: _asAdmin);
    final service = container.read(receptionProvider);
    final a = await service.saveAppointment(
      Appointment(
        id: '',
        hostId: Office.minister.hostId,
        visitorName: 'S.E. l\'Ambassadeur du Chili',
        categoryId: 'vip',
        start: _clock.add(const Duration(hours: 3)),
        minutes: 30,
      ),
    );
    await service.cancel(a);
    final notices = await container
        .read(noticeRepositoryProvider)
        .watch(Role.minister)
        .first;
    expect(notices.map((n) => n.kind).toSet(), {
      NoticeKind.added,
      NoticeKind.cancelled,
    });
    expect(notices.every((n) => n.appointmentId == a.id), isTrue);
  });

  test(
    'a repeated series is cancelled or changed from one of its dates on',
    () async {
      final auth = FakeAuthRepository();
      await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          clockProvider.overrideWithValue(_now),
        ],
      );
      addTearDown(container.dispose);
      container.listen(currentUserProvider, (_, _) {});
      await container.read(currentUserProvider.future);
      final service = container.read(receptionProvider);
      final saved = <Appointment>[];
      for (var i = 0; i < 4; i++) {
        saved.add(
          await service.saveAppointment(
            Appointment(
              id: '',
              hostId: pilotHostId,
              visitorName: 'Comité du festival',
              categoryId: 'official',
              start: DateTime(2026, 12, 8 + 7 * i, 15),
              seriesId: 'series-test',
            ),
          ),
        );
      }
      final series = await service.seriesOf(saved[1]);
      expect(series.length, 3, reason: 'from the second date on');
      await service.updateSeries(
        saved[1].copyWith(subject: 'Budget', minutes: 60),
        series,
      );
      final changed = await service.seriesOf(saved[0]);
      expect(changed.where((a) => a.subject == 'Budget').length, 2);
      expect(changed.first.subject, isNull, reason: 'earlier date untouched');
      final cancelled = await service.cancelSeries(saved[2], changed);
      expect(cancelled.length, 2);
      final after = await service.seriesOf(saved[0]);
      expect(after.where((a) => a.isActive).length, 2);
    },
  );
}
