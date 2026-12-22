import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';

import 'dart:async';

import 'package:smart_secretariat/data/fake/demo_reception.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/features/agenda/agenda_screen.dart';
import 'package:smart_secretariat/features/agenda/appointment_editor.dart';
import 'package:smart_secretariat/features/directory/directory_screen.dart';
import 'package:smart_secretariat/features/reception/register_visitor.dart';
import 'package:smart_secretariat/features/staff/instructions_screen.dart';
import 'package:smart_secretariat/features/staff/staff_ui.dart';
import 'package:smart_secretariat/features/summons/summon_ui.dart';

/// Every page, for every role, on phones and portrait tablets: nothing may
/// overflow (an overflow is a part that cannot be scrolled to).
void main() {
  _dialogScan();
  _loginScan();
  _rotationScan();
  const sizes = [
    Size(360, 740),
    Size(412, 915),
    Size(800, 1280),
    Size(1024, 768),
  ];
  const routes = [
    '/',
    '/brief',
    '/folders',
    '/agenda',
    '/speeches',
    '/programme',
    '/visitors',
    '/summons',
    '/calls',
    '/audiences',
    '/instructions',
    '/meetings',
    '/performance',
    '/protocol',
    '/admin/protocol',
    '/directory',
    '/admin/directory',
    '/admin/accounts',
    '/admin/visitor-categories',
    '/admin/organs',
    '/admin/audit',
    '/admin/devices',
    '/admin/settings',
  ];
  for (final who in [
    'minister',
    'secretariat@demo.mr',
    'admin@demo.mr',
    'directeur@demo.mr',
    'sg@demo.mr',
    'discours@demo.mr',
    'protocole@demo.mr',
  ]) {
    // The phone sizes again with large system text (130 %), as people who
    // enlarge it in Android settings will see the app.
    for (final (size, scale) in [
      for (final size in sizes) (size, 1.0),
      (const Size(412, 915), 1.3),
    ]) {
      testWidgets('$who ${size.width.toInt()}x${size.height.toInt()}'
          '${scale == 1 ? '' : ' text ${(scale * 100).round()} %'}', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final auth = FakeAuthRepository();
        if (who == 'minister') {
          auth.profile = DemoData.ministerProfile;
          await auth.signInWithPin(DemoData.ministerProfile, '1234');
        } else {
          await auth.signInWithEmail(who, 'demo1234');
        }
        final container = ProviderContainer(
          overrides: [
            surfaceProvider.overrideWithValue(Surface.device),
            authRepositoryProvider.overrideWithValue(auth),
            clockProvider.overrideWithValue(
              () => DateTime(2026, 12, 7, 10, 47),
            ),
          ],
        );
        addTearDown(container.dispose);
        final problems = <String>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) {
          final m = d.exceptionAsString().split('\n').first;
          final where =
              d.informationCollector
                  ?.call()
                  .map((e) => e.toString())
                  .firstWhere((s) => s.contains('lib/'), orElse: () => '') ??
              '';
          problems.add(
            '$m ${where.replaceAll(RegExp(r'.*?file:///[^ ]*?/lib/'), 'lib/')}',
          );
        };
        addTearDown(() => FlutterError.onError = old);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const SmartSecretariatApp(),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        for (final r in routes) {
          final before = problems.length;
          container.read(routerProvider).go(r);
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          _clipped(tester, (m) => problems.add(m));
          await _dragScan(tester, size, (m) => problems.add(m));
          await _sideScan(tester, (m) => problems.add(m));
          for (var i = before; i < problems.length; i++) {
            problems[i] = '$r: ${problems[i]}';
          }
        }
        FlutterError.onError = old;
        expect(problems.toSet().toList(), isEmpty);
      });
    }
  }
}

/// Flex boxes whose children need more room than they have, even when the
/// overflow is clipped and therefore silent.
void _clipped(WidgetTester tester, void Function(String) report) {
  void visit(RenderObject o) {
    if (o is RenderFlex && o.hasSize) {
      var used = 0.0;
      var child = o.firstChild;
      while (child != null) {
        if (child.hasSize) {
          used += o.direction == Axis.vertical
              ? child.size.height
              : child.size.width;
        }
        child = o.childAfter(child);
      }
      final room = o.direction == Axis.vertical ? o.size.height : o.size.width;
      if (used > room + 1) {
        final creator = o.debugCreator?.toString() ?? '';
        final loc = RegExp(r'lib/[^:]+:\d+').firstMatch(
          o.debugCreator is DebugCreator
              ? (o.debugCreator as DebugCreator).element.debugGetCreatorChain(6)
              : creator,
        );
        report(
          'clipped ${o.direction.name} ${(used - room).round()}px ${o.debugCreator is DebugCreator ? (o.debugCreator as DebugCreator).element.debugGetCreatorChain(4) : ''} ${loc?[0] ?? ''}',
        );
      }
    }
    o.visitChildren(visit);
  }

  for (final v in tester.binding.renderViews) {
    visit(v);
  }
}

List<(ScrollPosition, Rect, RenderObject)> _vertical(WidgetTester tester) => [
  for (final e in find.byType(Scrollable).evaluate())
    if ((e as StatefulElement).state is ScrollableState &&
        (e.state as ScrollableState).position.axis == Axis.vertical &&
        (e.state as ScrollableState).position.hasContentDimensions &&
        e.renderObject is RenderBox &&
        (e.renderObject! as RenderBox).hasSize)
      (
        (e.state as ScrollableState).position,
        (e.renderObject! as RenderBox).localToGlobal(Offset.zero) &
            (e.renderObject! as RenderBox).size,
        e.renderObject!,
      ),
];

/// Drags up from a grid of points. Where the scroll view under the finger
/// still has content below but the drag moved nothing, that part of the
/// screen does not scroll.
Future<void> _dragScan(
  WidgetTester tester,
  Size size,
  void Function(String) report,
) async {
  for (final fy in [.3, .5, .7]) {
    for (final fx in [.2, .5, .8]) {
      final at = Offset(size.width * fx, size.height * fy);
      final hit = HitTestResult();
      tester.binding.hitTestInView(hit, at, tester.view.viewId);
      final targets = {for (final h in hit.path) h.target};
      final under = [
        for (final (p, r, o) in _vertical(tester))
          if (r.contains(at) &&
              targets.contains(o) &&
              p.maxScrollExtent - p.pixels > 40)
            p,
      ];
      if (under.isEmpty) continue;

      final before = {for (final p in under) p: p.pixels};
      await tester.dragFrom(at, const Offset(0, -120));
      await tester.pump(const Duration(milliseconds: 300));
      final moved =
          [for (final (p, _, _) in _vertical(tester)) p].any(
            (p) => before.containsKey(p) && (p.pixels - before[p]!).abs() > 1,
          ) ||
          before.keys.any((p) => !p.hasPixels);
      if (!moved) {
        final hits = HitTestResult();
        tester.binding.hitTestInView(hits, at, tester.view.viewId);
        final chain =
            [
                  for (final h in hits.path.take(60))
                    if (h.target is RenderObject &&
                        (h.target as RenderObject).debugCreator is DebugCreator)
                      ((h.target as RenderObject).debugCreator as DebugCreator)
                          .element
                          .widget
                          .runtimeType
                          .toString(),
                ]
                .where(
                  (t) =>
                      !t.startsWith('_') &&
                      !const {
                        'RichText',
                        'Padding',
                        'DecoratedBox',
                        'ConstrainedBox',
                        'Semantics',
                        'Listener',
                        'MouseRegion',
                        'Align',
                        'Row',
                        'Column',
                        'SizedBox',
                        'Stack',
                        'CustomPaint',
                        'RepaintBoundary',
                        'ClipRect',
                        'Container',
                        'Center',
                        'Text',
                        'Icon',
                        'Expanded',
                        'Flexible',
                        'Positioned',
                        'ColoredBox',
                        'Opacity',
                        'IgnorePointer',
                        'LimitedBox',
                        'Transform',
                        'DefaultTextStyle',
                      }.contains(t),
                )
                .take(8)
                .join(' < ');
        report('no scroll at ($fx, $fy): $chain');
      }
      for (final (p, _, _) in _vertical(tester)) {
        if (p.hasPixels) p.jumpTo(p.minScrollExtent);
      }
      await tester.pump();
    }
  }
}

/// Every window (forms and details), on a short phone and a portrait
/// tablet, with and without the keyboard: all of it reachable.
void _dialogScan() {
  final person = DemoData.people.firstWhere((p) => p.id != 'minister');
  final appt = DemoReception.appointments(DateTime(2026, 12, 7, 10, 47)).first;
  final windows = <String, Future<void> Function(BuildContext)>{
    'appointment editor': (c) => showAppointmentEditor(c),
    'appointment details': (c) =>
        showAppointmentDetails(c, appt, canEdit: true),
    'register visitor': (c) => showRegisterVisitor(c),
    'new instruction': (c) => showNewInstruction(c),
    'audience request': (c) => showAudienceRequestForm(c, person),
    'summon': (c) => showSummonDialog(c, person),
    'person details': (c) => showPersonDetails(c, person, null),
  };
  for (final size in const [Size(360, 640), Size(412, 915), Size(800, 1280)]) {
    for (final keyboard in [false, true]) {
      testWidgets(
        'windows ${size.width.toInt()}x${size.height.toInt()}${keyboard ? ' keyboard' : ''}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final auth = FakeAuthRepository();
          await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
          final container = ProviderContainer(
            overrides: [
              surfaceProvider.overrideWithValue(Surface.device),
              authRepositoryProvider.overrideWithValue(auth),
              clockProvider.overrideWithValue(
                () => DateTime(2026, 12, 7, 10, 47),
              ),
            ],
          );
          addTearDown(container.dispose);
          final problems = <String>[];
          final old = FlutterError.onError;
          FlutterError.onError = (d) =>
              problems.add(d.exceptionAsString().split('\n').first);
          addTearDown(() => FlutterError.onError = old);
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: const SmartSecretariatApp(),
            ),
          );
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          if (keyboard) {
            tester.view.viewInsets = FakeViewPadding(bottom: size.height * .4);
          }
          for (final MapEntry(key: name, value: open) in windows.entries) {
            final before = problems.length;
            final ctx = tester.element(find.byType(Scaffold).last);
            unawaited(open(ctx));
            for (var i = 0; i < 8; i++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
            _clipped(tester, problems.add);
            await _dragScan(tester, size, problems.add);
            for (var i = before; i < problems.length; i++) {
              problems[i] = '$name: ${problems[i]}';
            }
            // Hero sheets open in the page frame's navigator, dialogs in
            // the app's: close whichever holds the window.
            final pageNav = Navigator.of(ctx);
            if (pageNav.canPop()) {
              pageNav.pop();
            } else {
              Navigator.of(ctx, rootNavigator: true).pop();
            }
            for (var i = 0; i < 6; i++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
          }
          FlutterError.onError = old;
          expect(problems.toSet().toList(), isEmpty);
        },
      );
    }
  }
}

/// Horizontal strips (chips, days, cards): a swipe from their middle moves
/// them when they have more to show.
Future<void> _sideScan(
  WidgetTester tester,
  void Function(String) report,
) async {
  final strips = [
    for (final e in find.byType(Scrollable).evaluate())
      if ((e as StatefulElement).state is ScrollableState &&
          (e.state as ScrollableState).position.axis == Axis.horizontal &&
          (e.state as ScrollableState).position.hasContentDimensions &&
          (e.state as ScrollableState).position.maxScrollExtent > 40 &&
          e.renderObject is RenderBox &&
          (e.renderObject! as RenderBox).hasSize)
        (e.state as ScrollableState, e.renderObject! as RenderBox),
  ];
  final screen = Offset.zero & tester.view.physicalSize;
  for (final (state, box) in strips) {
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final at = rect.center;
    if (!screen.contains(at)) continue;
    final hit = HitTestResult();
    tester.binding.hitTestInView(hit, at, tester.view.viewId);
    if (!hit.path.any((h) => h.target == box)) continue;
    final p = state.position;
    final before = p.pixels;
    final rtl = Directionality.of(state.context) == TextDirection.rtl;
    await tester.dragFrom(at, Offset(rtl ? 150 : -150, 0));
    await tester.pump(const Duration(milliseconds: 300));
    if ((p.pixels - before).abs() < 1) {
      report(
        'strip does not swipe: ${state.widget.runtimeType} at $rect ${state.context.widget.key}',
      );
    }
    p.jumpTo(p.minScrollExtent);
    await tester.pump();
  }
}

/// Turning a tablet or phone from landscape to portrait while a page is
/// open: every page must still scroll afterwards.
void _rotationScan() {
  for (final who in ['minister', 'secretariat@demo.mr', 'directeur@demo.mr']) {
    for (final (land, port) in const [
      (Size(1280, 800), Size(800, 1280)),
      (Size(915, 412), Size(412, 915)),
    ]) {
      testWidgets('rotate $who ${port.width.toInt()}', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = land;
        addTearDown(tester.view.reset);
        final auth = FakeAuthRepository();
        if (who == 'minister') {
          auth.profile = DemoData.ministerProfile;
          await auth.signInWithPin(DemoData.ministerProfile, '1234');
        } else {
          await auth.signInWithEmail(who, 'demo1234');
        }
        final container = ProviderContainer(
          overrides: [
            surfaceProvider.overrideWithValue(Surface.device),
            authRepositoryProvider.overrideWithValue(auth),
            clockProvider.overrideWithValue(
              () => DateTime(2026, 12, 7, 10, 47),
            ),
          ],
        );
        addTearDown(container.dispose);
        final problems = <String>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) =>
            problems.add(d.exceptionAsString().split('\n').first);
        addTearDown(() => FlutterError.onError = old);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const SmartSecretariatApp(),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        for (final r in const [
          '/',
          '/agenda',
          '/visitors',
          '/summons',
          '/audiences',
          '/instructions',
          '/meetings',
          '/folders',
          '/directory',
          '/notifications',
        ]) {
          tester.view.physicalSize = land;
          container.read(routerProvider).go(r);
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          final before = problems.length;
          tester.view.physicalSize = port;
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          _clipped(tester, problems.add);
          await _dragScan(tester, port, problems.add);
          for (var i = before; i < problems.length; i++) {
            problems[i] = '$r: ${problems[i]}';
          }
        }
        FlutterError.onError = old;
        expect(problems.toSet().toList(), isEmpty);
      });
    }
  }
}

/// The sign-in screens (PIN pad, tablet enrolment, e-mail), in portrait,
/// with and without the keyboard.
void _loginScan() {
  for (final mode in ['pin', 'enrol', 'email']) {
    for (final size in const [
      Size(360, 640),
      Size(412, 915),
      Size(800, 1280),
    ]) {
      for (final keyboard in [false, true]) {
        testWidgets(
          'login $mode ${size.width.toInt()}${keyboard ? ' keyboard' : ''}',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            addTearDown(tester.view.reset);
            final auth = FakeAuthRepository();
            if (mode == 'enrol') auth.profile = null;
            final container = ProviderContainer(
              overrides: [
                surfaceProvider.overrideWithValue(
                  mode == 'email' ? Surface.dashboard : Surface.device,
                ),
                authRepositoryProvider.overrideWithValue(auth),
                clockProvider.overrideWithValue(
                  () => DateTime(2026, 12, 7, 10, 47),
                ),
              ],
            );
            addTearDown(container.dispose);
            final problems = <String>[];
            final old = FlutterError.onError;
            FlutterError.onError = (d) =>
                problems.add(d.exceptionAsString().split('\n').first);
            addTearDown(() => FlutterError.onError = old);
            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: container,
                child: const SmartSecretariatApp(),
              ),
            );
            for (var i = 0; i < 10; i++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
            if (keyboard) {
              tester.view.viewInsets = FakeViewPadding(
                bottom: size.height * .4,
              );
              for (var i = 0; i < 4; i++) {
                await tester.pump(const Duration(milliseconds: 100));
              }
            }
            _clipped(tester, problems.add);
            await _dragScan(tester, size, problems.add);
            FlutterError.onError = old;
            expect(problems.toSet().toList(), isEmpty);
          },
        );
      }
    }
  }
}
