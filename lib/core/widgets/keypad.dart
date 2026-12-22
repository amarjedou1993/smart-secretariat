import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// The letters under each digit, as on every phone.
const keyLetters = {
  '2': 'ABC',
  '3': 'DEF',
  '4': 'GHI',
  '5': 'JKL',
  '6': 'MNO',
  '7': 'PQRS',
  '8': 'TUV',
  '9': 'WXYZ',
};

/// One round key of a phone keypad: the digit, its letters under it.
class PadKey extends StatelessWidget {
  const PadKey(this.digit, {super.key, required this.onTap, this.size = 72});
  final String digit;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final night = Scheme.current.isDark;
    return Semantics(
      button: true,
      label: digit,
      excludeSemantics: true,
      child: Material(
        color: night ? Palette.inner : Palette.card,
        shape: CircleBorder(side: BorderSide(color: Palette.edge)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox.square(
            dimension: size,
            // Air around the letters, so the disc never cuts them.
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                size * .12,
                size * .08,
                size * .12,
                size * .18,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      digit,
                      style: TextStyle(
                        fontFamily: Fonts.sans,
                        fontSize: 30,
                        height: 1.1,
                        fontWeight: FontWeight.w500,
                        color: Palette.text,
                        fontFeatures: const [FontFeature.liningFigures()],
                      ),
                    ),
                    // The 1 and the 0 keep the room of the letters, so every
                    // digit sits on the same line.
                    Text(
                      keyLetters[digit] ?? '',
                      style: TextStyle(
                        fontFamily: Fonts.sans,
                        fontSize: 11,
                        height: 1.1,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w700,
                        color: Palette.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
