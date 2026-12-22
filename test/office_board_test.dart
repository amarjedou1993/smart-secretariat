import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/office_board.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/theme_mode.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/features/office/office_board_screen.dart';

import 'helpers.dart';

Finder _tip(String name) =>
    find.byWidgetPredicate((w) => w is Tooltip && w.message == name);

/// The big screen of the office: boxes one moves, resizes, hides and
/// brings back.
void main() {
  setUp(OfficeBoardPref.forget);

  const wide = BoardGrid.wide;
  final start = boardStart[wide]!;
  BoxSpot at(List<BoxSpot> l, OfficeBox b) => l.firstWhere((s) => s.box == b);
  void tidy(List<BoxSpot> l, int columns, [String why = '']) {
    for (final a in l) {
      expect(a.x >= 0 && a.right <= columns, isTrue, reason: '$why $a');
      expect(a.w >= a.box.min.$1 && a.h >= a.box.min.$2, isTrue, reason: '$a');
      expect(l.where(a.crosses), isEmpty, reason: '$why $a in $l');
    }
  }

  test('the boxes one starts with fit one screen, and are settled', () {
    boardStart.forEach((columns, l) {
      tidy(l, columns);
      expect(BoardGrid.settle(l).toSet(), l.toSet());
    });
    expect(BoardGrid.rows(start), 6);
  });

  test('any move, size, step, removal or addition leaves a tidy screen', () {
    boardStart.forEach((columns, l) {
      for (final b in l.map((s) => s.box)) {
        for (var x = -1; x <= columns; x++) {
          for (var y = -1; y < 9; y++) {
            final m = BoardGrid.move(l, b, x, y, columns);
            expect(m.length, l.length);
            tidy(m, columns, 'move $b $x,$y');
            tidy(BoardGrid.resize(l, b, x + 1, y + 1, columns), columns);
          }
        }
        for (final (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          tidy(BoardGrid.step(l, b, dx, dy, columns), columns);
        }
        final less = BoardGrid.remove(l, b);
        tidy(less, columns);
        tidy(BoardGrid.add(less, b, columns), columns);
      }
    });
  });

  test('two boxes side by side change places', () {
    const l = [
      BoxSpot(OfficeBox.now, 0, 0, 5, 2),
      BoxSpot(OfficeBox.today, 5, 0, 4, 2),
    ];
    final m = BoardGrid.move(l, OfficeBox.today, 1, 0, wide);
    expect(at(m, OfficeBox.today), const BoxSpot(OfficeBox.today, 0, 0, 4, 2));
    expect(at(m, OfficeBox.now), const BoxSpot(OfficeBox.now, 4, 0, 5, 2));
  });

  test('a box pushed off the screen takes the place left free', () {
    final m = BoardGrid.move(start, OfficeBox.today, 0, 0, wide);
    expect(at(m, OfficeBox.today).x, 0);
    expect(
      at(m, OfficeBox.waiting),
      const BoxSpot(OfficeBox.waiting, 0, 4, 4, 2),
    );
    expect(BoardGrid.rows(m), 6);
  });

  test('a box pulled wider takes its room from the neighbour', () {
    const l = [
      BoxSpot(OfficeBox.now, 0, 0, 5, 2),
      BoxSpot(OfficeBox.today, 5, 0, 4, 2),
    ];
    final m = BoardGrid.resize(l, OfficeBox.now, 6, 2, wide);
    expect(at(m, OfficeBox.now).w, 6);
    expect(at(m, OfficeBox.today), const BoxSpot(OfficeBox.today, 6, 0, 3, 2));
  });

  test('every arrow of the menu moves the box that way', () {
    final right = BoardGrid.step(start, OfficeBox.now, 1, 0, wide);
    expect(at(right, OfficeBox.now).x, greaterThan(0));
    final down = BoardGrid.step(start, OfficeBox.now, 0, 1, wide);
    expect(at(down, OfficeBox.now).y, 4);
    expect(at(down, OfficeBox.decide).y, 0);
    final up = BoardGrid.step(start, OfficeBox.waiting, 0, -1, wide);
    expect(at(up, OfficeBox.waiting).y, 0);
  });

  test('what was saved comes back; damaged or unknown entries do not', () {
    final saved = OfficeBoard.encode(start);
    expect(OfficeBoard.decode(saved, wide)!.toSet(), start.toSet());
    expect(OfficeBoard.decode('nonsense', wide), isNull);
    final odd = OfficeBoard.decode(
      '[["fax",0,0,3,2],["now",20,0,40,2]]',
      wide,
    )!;
    expect(odd.single.box, OfficeBox.now);
    tidy(odd, wide);
  });

  test('a wall screen enlarges, a small tablet is not offered it', () {
    expect(isBigScreen(const Size(960, 600)), isFalse);
    expect(isBigScreen(const Size(1280, 800)), isTrue);
    expect(bigScreenScale(const Size(1280, 800)), 1);
    expect(bigScreenScale(const Size(1920, 1080)), greaterThan(1.4));
    expect(bigScreenScale(const Size(3840, 2160)), greaterThan(2.8));
  });

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Size size, {
    String who = 'minister',
    bool on = true,
    double letters = 1,
    bool still = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = letters;
    // The wiggle never ends: without it the screens settle.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: still);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final auth = FakeAuthRepository();
    who == 'minister'
        ? await auth.signInWithPin(DemoData.ministerProfile, '1234')
        : await auth.signInWithEmail(who, 'demo1234');
    final c = ProviderContainer(
      overrides: [
        surfaceProvider.overrideWithValue(Surface.device),
        authRepositoryProvider.overrideWithValue(auth),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 10, 47)),
        announcerProvider.overrideWithValue(SilentAnnouncer()),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const SmartSecretariatApp(),
      ),
    );
    await tester.pumpAndSettle();
    if (on) {
      c.read(officeBoardOnProvider.notifier).set(true);
      await tester.pumpAndSettle();
    }
    return c;
  }

  List<BoxSpot> spots(ProviderContainer c) => c.read(officeBoardProvider(wide));

  testWidgets('chosen from the home, and left again', (tester) async {
    final c = await pump(tester, const Size(1280, 800), on: false);
    expect(find.byType(OfficeBoardScreen), findsNothing);
    await tester.tap(findText('Grand écran'));
    await tester.pumpAndSettle();
    expect(find.byType(OfficeBoardScreen), findsOneWidget);
    await tester.tap(_tip('Toutes les pages'));
    await tester.pumpAndSettle();
    await tester.tap(findText('Accueil habituel'));
    await tester.pumpAndSettle();
    expect(c.read(officeBoardOnProvider), isFalse);
    expect(find.byType(OfficeBoardScreen), findsNothing);
  });

  testWidgets('a small tablet and the secretariat keep their home', (
    tester,
  ) async {
    await pump(tester, const Size(960, 600));
    expect(find.byType(OfficeBoardScreen), findsNothing);
    expect(findText('Grand écran'), findsNothing);
  });

  for (final (size, name) in [
    (const Size(1280, 800), 'tablet'),
    (const Size(1920, 1080), 'wall'),
  ]) {
    testWidgets(
      '$name: a box follows the finger and stays where it is let go',
      (tester) async {
        final c = await pump(tester, size);
        await tester.tap(findText('Modifier'));
        await tester.pumpAndSettle();
        final before = at(spots(c), OfficeBox.clock);
        final from = tester.getCenter(
          find.byKey(const ValueKey(OfficeBox.clock)),
        );
        final people = find.byKey(const ValueKey(OfficeBox.people));
        final to = tester.getCenter(people);
        final finger = await tester.startGesture(from);
        for (var i = 1; i <= 10; i++) {
          await finger.moveTo(Offset.lerp(from, to, i / 10)!);
          await tester.pump();
        }
        // Under the finger, whatever the enlargement.
        expect(
          (tester.getCenter(find.byKey(const ValueKey(OfficeBox.clock))) - to)
              .distance,
          lessThan(2),
        );
        await finger.up();
        await tester.pumpAndSettle();
        expect(at(spots(c), OfficeBox.clock).y, greaterThan(before.y));
        expect(at(spots(c), OfficeBox.people).y, 0);
        tidy(spots(c), wide);
        await tester.tap(_tip('Revenir en arrière'));
        await tester.pumpAndSettle();
        expect(spots(c).toSet(), start.toSet());
      },
    );
  }

  // With the wiggle and the glides, as everyone sees it.
  testWidgets('in motion: the box in hand is not lost, nor kept after', (
    tester,
  ) async {
    final c = await pump(tester, const Size(1280, 800), still: false);
    await tester.tap(findText('Modifier'));
    await tester.pump(const Duration(milliseconds: 400));
    final clock = find.byKey(const ValueKey(OfficeBox.clock));
    final finger = await tester.startGesture(tester.getCenter(clock));
    for (var i = 0; i < 20; i++) {
      await finger.moveBy(const Offset(0, 16));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await tester.pump(const Duration(milliseconds: 500));
    expect(at(spots(c), OfficeBox.clock).y, greaterThan(0));
    await tester.dragFrom(
      tester.getBottomRight(clock) - const Offset(24, 24),
      const Offset(-120, 0),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(at(spots(c), OfficeBox.clock).w, 2);
    await tester.tap(findText('Terminé'));
    await tester.pumpAndSettle();
  });

  testWidgets('pull a corner, remove, add back, start again', (tester) async {
    final c = await pump(tester, const Size(1280, 800));
    await tester.tap(findText('Modifier'));
    await tester.pumpAndSettle();
    final clock = find.byKey(const ValueKey(OfficeBox.clock));
    await tester.dragFrom(
      tester.getBottomRight(clock) - const Offset(24, 24),
      const Offset(0, 120),
      kind: PointerDeviceKind.touch,
    );
    await tester.pumpAndSettle();
    expect(at(spots(c), OfficeBox.clock).h, 3);

    await tester.tap(_tip('Retirer Horloge'));
    await tester.pumpAndSettle();
    expect(spots(c).any((s) => s.box == OfficeBox.clock), isFalse);

    await tester.tap(findText('Ajouter'));
    await tester.pumpAndSettle();
    await tester.tap(findText('Horloge'));
    await tester.pumpAndSettle();
    expect(spots(c).any((s) => s.box == OfficeBox.clock), isTrue);

    await tester.tap(_tip('Autres actions'));
    await tester.pumpAndSettle();
    await tester.tap(findText("Disposition d'origine"));
    await tester.pumpAndSettle();
    expect(spots(c).toSet(), start.toSet());
    await tester.tap(findText('Terminé'));
    await tester.pumpAndSettle();
    expect(findText('Modifier'), findsOneWidget);
  });

  testWidgets('without dragging: size and place from the menu', (tester) async {
    final c = await pump(tester, const Size(1280, 800));
    await tester.tap(findText('Modifier'));
    await tester.pumpAndSettle();
    await tester.tap(_tip('Options de la boîte Horloge'));
    await tester.pumpAndSettle();
    await tester.tap(findText('Descendre'));
    await tester.pumpAndSettle();
    expect(at(spots(c), OfficeBox.clock).y, greaterThan(0));
  });

  testWidgets('the boxes work: one tap admits the first visitor', (
    tester,
  ) async {
    await pump(tester, const Size(1920, 1080));
    final admit = findText('Faire entrer');
    expect(admit, findsWidgets);
    final n = admit.evaluate().length;
    await tester.tap(admit.first);
    await tester.pumpAndSettle();
    expect(findText('Faire entrer').evaluate().length, lessThan(n));
  });

  // Every box at its smallest and largest, on every screen: nothing may
  // overflow (the test fails by itself), names and sizes are legible.
  for (final size in const [
    Size(1024, 768),
    Size(1180, 820),
    Size(1280, 800),
    Size(800, 1280),
    Size(1024, 1366),
    Size(1920, 1080),
    Size(3840, 2160),
  ]) {
    for (final (who, letters) in [
      ('minister', 1.0),
      ('sg@demo.mr', 1.0),
      ('minister', 1.3),
    ]) {
      testWidgets('$who ${size.width}x${size.height} x$letters: all sizes', (
        tester,
      ) async {
        final c = await pump(tester, size, who: who, letters: letters);
        final columns = size.width >= size.height ? wide : BoardGrid.tall;
        final board = c.read(officeBoardProvider(columns).notifier);
        for (final pick in <(int, int) Function(OfficeBox)>[
          (b) => b.min,
          (b) => b.small,
          (b) => b.medium,
          (b) => b.large,
        ]) {
          var y = 0;
          final all = <BoxSpot>[];
          for (final b in OfficeBox.values) {
            final (w, h) = pick(b);
            all.add(BoxSpot(b, 0, y, w.clamp(1, columns), h));
            y += h;
          }
          board.set(all);
          await tester.pumpAndSettle();
        }
        board.set(board.start);
        await tester.pumpAndSettle();
      });
    }
  }

  for (final look in [LookMode.light, LookMode.night]) {
    for (final size in const [Size(1280, 800), Size(1920, 1080)]) {
      testWidgets('legible and within reach, ${look.name} ${size.width}', (
        tester,
      ) async {
        final before = LookModeController.fallback;
        LookModeController.fallback = look;
        addTearDown(() => LookModeController.fallback = before);
        final handle = tester.ensureSemantics();
        await pump(tester, size);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.tap(findText('Modifier'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }

  testWidgets('scrolled boxes go under the top bar, not over it', (
    tester,
  ) async {
    final c = await pump(tester, const Size(1280, 800));
    c.read(officeBoardProvider(wide).notifier).set([
      for (final (i, b) in OfficeBox.values.indexed) BoxSpot(b, 0, i * 3, 6, 3),
    ]);
    await tester.pumpAndSettle();
    final scroll = find
        .descendant(
          of: find.byType(OfficeBoardScreen),
          matching: find.byType(SingleChildScrollView),
        )
        .first;
    final clip = tester.renderObject<RenderClipRect>(
      find.ancestor(of: scroll, matching: find.byType(ClipRect)).first,
    );
    double top() => clip.clipper!.getClip(clip.size).top;
    // At rest the shadows are free to spread.
    expect(top(), lessThan(0));
    await tester.drag(scroll, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(top(), 0);
    await tester.tap(findText('Modifier'));
    await tester.pumpAndSettle();
    expect(findText('Terminé'), findsOneWidget);
  });

  testWidgets('the other pages open from the big screen', (tester) async {
    final c = await pump(tester, const Size(1920, 1080));
    c.read(routerProvider).go('/agenda');
    await tester.pumpAndSettle();
    expect(find.byType(OfficeBoardScreen), findsNothing);
    c.read(routerProvider).go('/');
    await tester.pumpAndSettle();
    expect(find.byType(OfficeBoardScreen), findsOneWidget);
  });
}
