import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';

/// Every page, for every role, scrolled to the end: the last line of text
/// keeps clear space below it (above the phone tab bar, or above the
/// window's edge on wide screens). Nothing ends hidden or glued to the edge.
void main() {
  const routes = [
    '/',
    '/me',
    '/brief',
    '/folders',
    '/agenda',
    '/speeches',
    '/programme',
    '/visitors',
    '/summons',
    '/audiences',
    '/instructions',
    '/meetings',
    '/performance',
    '/protocol',
    '/notifications',
    '/calls',
    '/directory',
    '/admin/protocol',
    '/admin/directory',
    '/admin/accounts',
    '/admin/visitor-categories',
    '/admin/organs',
    '/admin/audit',
    '/admin/devices',
    '/admin/settings',
  ];
  const sizes = [Size(390, 844), Size(800, 1280), Size(1440, 900)];
  for (final who in [
    'minister',
    'secretariat@demo.mr',
    'admin@demo.mr',
    'directeur@demo.mr',
    'sg@demo.mr',
    'discours@demo.mr',
    'protocole@demo.mr',
  ]) {
    for (final size in sizes) {
      testWidgets('bottom space $who ${size.width.toInt()}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final auth = FakeAuthRepository();
        if (who == 'minister') {
          auth.profile = DemoData.ministerProfile;
          await auth.signInWithPin(DemoData.ministerProfile, '1234');
        } else {
          await auth.signInWithEmail(who, 'demo1234');
        }
        final c = ProviderContainer(
          overrides: [
            surfaceProvider.overrideWithValue(Surface.device),
            authRepositoryProvider.overrideWithValue(auth),
            announcerProvider.overrideWithValue(SilentAnnouncer()),
            clockProvider.overrideWithValue(
              () => DateTime(2026, 12, 7, 10, 47),
            ),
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
        final problems = <String>[];
        final seen = <String>{};
        for (final r in routes) {
          c.read(routerProvider).go(r);
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          final at = c.read(routerProvider).state.uri.path;
          if (at != r || !seen.add(at)) continue; // not this role's page
          problems.addAll(await _scan(tester, size, r));
        }
        expect(problems, isEmpty);
      });
    }
  }
}

Future<List<String>> _scan(WidgetTester tester, Size size, String route) async {
  final out = <String>[];
  // A role with a single page has no bar.
  final phoneBar =
      size.width < 1000 &&
      find
          .byWidgetPredicate((w) => '${w.runtimeType}' == '_BottomNav')
          .evaluate()
          .isNotEmpty;
  final count = find.byType(Scrollable).evaluate().length;
  for (var k = 0; k < count; k++) {
    final all = find.byType(Scrollable).evaluate().toList();
    if (k >= all.length) break;
    final e = all[k] as StatefulElement;
    if (!e.mounted) continue;
    final state = e.state;
    if (state is! ScrollableState) continue;
    final p = state.position;
    if (p.axis != Axis.vertical || !p.hasContentDimensions) continue;
    final box = e.renderObject;
    if (box is! RenderBox || !box.hasSize || !box.attached) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    // Main lists and detail panes only (not the sidebar, not small boxes).
    if (rect.width < size.width * .3 || rect.height < size.height * .4) {
      continue;
    }
    if (p.maxScrollExtent <= 0) continue;
    // Lazy lists learn their length as they build: jump until the end
    // stays put.
    for (var i = 0; i < 20; i++) {
      if (!p.hasPixels) break;
      p.jumpTo(p.maxScrollExtent);
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (!box.attached) continue;
    var lowest = 0.0;
    String? what;
    void visit(RenderObject o) {
      if (o is RenderParagraph && o.hasSize && o.attached) {
        final r = o.localToGlobal(Offset.zero) & o.size;
        if (r.top < rect.bottom && r.bottom > rect.top && r.bottom > lowest) {
          lowest = r.bottom;
          what = o.text.toPlainText();
        }
      }
      o.visitChildren(visit);
    }

    box.visitChildren(visit);
    // Phones and portrait tablets: the floating tab bar (64 + 8) and a
    // 16 px breath. Wide: 16 px above the window's edge.
    final limit = phoneBar ? size.height - 64 - 8 - 16 : rect.bottom - 16;
    if (lowest > limit) {
      final name = (what ?? '').replaceAll('\n', ' ');
      out.add(
        '$route: last text "${name.length > 30 ? name.substring(0, 30) : name}" '
        'ends at ${lowest.round()} > ${limit.round()}',
      );
    }
    if (p.hasPixels) p.jumpTo(p.minScrollExtent);
    await tester.pump();
  }
  return out;
}
