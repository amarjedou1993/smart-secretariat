import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/core/theme/app_theme.dart';
import 'package:smart_secretariat/core/theme/tokens.dart';
import 'package:smart_secretariat/core/widgets/ui.dart';

/// Amar, Dec 23: « the text on loading goes black and the background blue ».
/// A button at work keeps its own colours; one that is not ready turns grey,
/// background and letters in the same frame.
void main() {
  (Color, Color) colours(WidgetTester t) {
    final material = t.widget<Material>(
      find.descendant(
        of: find.byType(TextButton),
        matching: find.byType(Material),
      ),
    );
    final letters = t
        .widget<RichText>(
          find
              .descendant(
                of: find.byType(TextButton),
                matching: find.byType(RichText),
              )
              .last,
        )
        .text
        .style!
        .color!;
    return (material.color!, letters);
  }

  Future<void> show(WidgetTester t, {bool busy = false, bool ready = true}) =>
      t.pumpWidget(
        MaterialApp(
          theme: buildTheme(const Locale('fr')),
          home: Center(
            child: PillButton(
              label: 'Enregistrer',
              busy: busy,
              onPressed: ready ? () {} : null,
            ),
          ),
        ),
      );

  testWidgets('a button at work keeps white letters on the blue', (t) async {
    await show(t);
    await show(t, busy: true);
    for (var i = 0; i < 8; i++) {
      expect(colours(t), (Palette.ink, Palette.onInk));
      await t.pump(const Duration(milliseconds: 30));
    }
    expect(find.byType(ButtonWheel), findsOneWidget);
  });

  testWidgets('a button not ready turns grey in one frame', (t) async {
    await show(t);
    await show(t, ready: false);
    for (var i = 0; i < 8; i++) {
      expect(colours(t), (Palette.innerHigh, Palette.muted));
      await t.pump(const Duration(milliseconds: 30));
    }
  });
}
