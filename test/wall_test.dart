import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/reception.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/wall/wall_screen.dart';

Visit _v(
  String id,
  int min, {
  VisitStatus s = VisitStatus.waiting,
  int? admitted,
  double rank = 1,
}) {
  final now = DateTime(2026, 12, 9, 11);
  return Visit(
    id: id,
    hostId: 'minister',
    visitorName: 'Nom privé $id',
    categoryId: 'citizen',
    arrivedAt: now.subtract(Duration(minutes: min)),
    admittedAt: admitted == null
        ? null
        : now.subtract(Duration(minutes: admitted)),
    status: s,
    rank: rank,
  );
}

void main() {
  final now = DateTime(2026, 12, 9, 11);

  test('tickets follow the order of arrival', () {
    final day = [_v('b', 10), _v('a', 30), _v('c', 5)];
    expect([for (final v in day) ticketOf(v, day)], [2, 1, 3]);
  });

  test('the wall calls the latest admitted number, then forgets it', () {
    final day = [
      _v('a', 40, s: VisitStatus.withHost, admitted: 2),
      _v('b', 30, rank: 2),
      _v('c', 20, rank: 1),
    ];
    final b = wallBoard(now: now, visits: {Office.minister: day}, agenda: {});
    expect(b.current?.ticket, 1);
    // Next numbers in queue order (rank), not arrival.
    expect(b.next[Office.minister], [3, 2]);
    final later = wallBoard(
      now: now.add(wallCallFor),
      visits: {Office.minister: day},
      agenda: {},
    );
    expect(later.current, isNull);
  });

  test('only appointments marked for the wall are public', () {
    Appointment a(String id, bool wall, int h) => Appointment(
      id: id,
      hostId: 'minister',
      visitorName: id,
      categoryId: 'vip',
      start: DateTime(2026, 12, 9, h),
      onWall: wall,
    );
    final b = wallBoard(
      now: now,
      visits: {},
      agenda: {
        Office.minister: [
          a('private', false, 14),
          a('public', true, 15),
          a('past', true, 9),
        ],
      },
    );
    expect([for (final x in b.programme) x.id], ['public']);
    expect(Appointment.fromMap('x', a('p', true, 9).toMap()).onWall, isTrue);
  });

  testWidgets('reception opens the wall: no visitor name on screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
    final c = ProviderContainer(
      overrides: [
        surfaceProvider.overrideWithValue(Surface.device),
        authRepositoryProvider.overrideWithValue(auth),
        announcerProvider.overrideWithValue(SilentAnnouncer()),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 10, 47)),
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
    c.read(routerProvider).go('/wall');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(c.read(routerProvider).state.uri.path, '/wall');
    expect(find.byType(WallScreen), findsOneWidget);
    expect(find.text('Programme du jour'.toUpperCase()), findsOneWidget);
    expect(find.textContaining('Brahim'), findsNothing);
    // Back leaves the wall.
    await tester.binding.handlePopRoute();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(c.read(routerProvider).state.uri.path, isNot('/wall'));
  });

  testWidgets('a hall device pinned to the wall opens it after sign-in', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    WallStart.enabled = true;
    addTearDown(() => WallStart.enabled = false);
    final auth = FakeAuthRepository();
    final c = ProviderContainer(
      overrides: [
        surfaceProvider.overrideWithValue(Surface.device),
        authRepositoryProvider.overrideWithValue(auth),
        announcerProvider.overrideWithValue(SilentAnnouncer()),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 10, 47)),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const SmartSecretariatApp(),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await auth.signInWithEmail('accueil@demo.mr', 'demo1234');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(c.read(routerProvider).state.uri.path, '/wall');
    // The heads of both offices are on the board, never a visitor's name.
    expect(find.text('Ahmed Salem Ould Mohamed'), findsWidgets);
    expect(find.textContaining('Brahim'), findsNothing);
  });

  testWidgets('the wall account sees the wall and nothing else', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('ecran@demo.mr', 'demo1234');
    final c = ProviderContainer(
      overrides: [
        surfaceProvider.overrideWithValue(Surface.device),
        authRepositoryProvider.overrideWithValue(auth),
        announcerProvider.overrideWithValue(SilentAnnouncer()),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 10, 47)),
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
    expect(c.read(routerProvider).state.uri.path, '/wall');
    for (final path in ['/', '/agenda', '/visitors', '/admin/settings']) {
      c.read(routerProvider).go(path);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(c.read(routerProvider).state.uri.path, '/wall', reason: path);
    }
    // Back keeps the TV on the wall.
    await tester.binding.handlePopRoute();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(c.read(routerProvider).state.uri.path, '/wall');
    expect(
      find.byTooltip("Se déconnecter de l'écran d'accueil"),
      findsOneWidget,
    );
  });
}
