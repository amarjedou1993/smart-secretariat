import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/core/widgets/ui.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';

/// The title of a box is always larger than the words inside it (Amar,
/// 22 December 2026). Figures and times may be larger: they are the content.
void main() {
  final figure = RegExp(r'^[\d\s:.,%+\-–·/hminj\u2066\u2069]+$');

  /// Largest size and its text for the words painted under [root].
  (double, String) largest(Element root, {Element? skip}) {
    var best = (0.0, '');
    void visit(Element e) {
      if (identical(e, skip)) return;
      final w = e.widget;
      if (w is Offstage && w.offstage) return;
      if (w is RichText) {
        w.text.visitChildren((span) {
          if (span is TextSpan && (span.text ?? '').trim().isNotEmpty) {
            final size = span.style?.fontSize ?? w.text.style?.fontSize ?? 0;
            final icon = const {
              'Phosphor',
              'PhosphorFill',
              'CupertinoIcons',
            }.contains(span.style?.fontFamily);
            if (!icon && !figure.hasMatch(span.text!) && size > best.$1) {
              best = (size, span.text!);
            }
          }
          return true;
        });
      }
      e.visitChildren(visit);
    }

    visit(root);
    return best;
  }

  for (final (who, pages) in const [
    ('minister', ['/', '/decide', '/brief', '/calls', '/speeches']),
    (
      'secretariat@demo.mr',
      [
        '/',
        '/visitors',
        '/summons',
        '/audiences',
        '/calls',
        '/folders',
        '/meetings',
        '/instructions',
        '/speeches',
        '/performance',
        '/directory',
        '/brief',
      ],
    ),
    ('directeur@demo.mr', ['/', '/me', '/directory']),
    ('admin@demo.mr', ['/', '/admin/directory']),
  ]) {
    for (final size in const [Size(360, 1600), Size(1280, 1600)]) {
      testWidgets('$who ${size.width.toInt()}: box titles lead', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final auth = FakeAuthRepository();
        if (who == 'minister') {
          await auth.signInWithPin(DemoData.ministerProfile, '1234');
        } else {
          await auth.signInWithEmail(who, 'demo1234');
        }
        final c = ProviderContainer(
          overrides: [
            surfaceProvider.overrideWithValue(Surface.device),
            authRepositoryProvider.overrideWithValue(auth),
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
        await tester.pumpAndSettle();
        final wrong = <String>[];
        var titles = 0;
        for (final page in pages) {
          c.read(routerProvider).go(page);
          await tester.pumpAndSettle();
          for (final title in find.byType(ToneTitle).evaluate()) {
            Element? box;
            title.visitAncestorElements((a) {
              if (a.widget is BoxSection || a.widget is ToneTile) box = a;
              return box == null;
            });
            if (box == null) continue;
            titles++;
            final (own, label) = largest(title);
            final (inner, words) = largest(box!, skip: title);
            if (inner >= own) {
              wrong.add('$page « $label » $own, inside « $words » $inner');
            }
          }
        }
        expect(wrong, isEmpty, reason: wrong.join('\n'));
        if (pages.length > 3) expect(titles, greaterThan(0));
      });
    }
  }
}
