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
            child: Center(
              // Drawn with the disc: the letters follow its size alone.
              child: MediaQuery.withNoTextScaling(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      digit,
                      style: TextStyle(
                        fontFamily: Fonts.sans,
                        fontSize: size * .41,
                        height: 1.1,
                        fontWeight: FontWeight.w500,
                        color: Palette.text,
                        fontFeatures: const [FontFeature.liningFigures()],
                      ),
                    ),
                    // The 1 and the 0 keep the room of the letters, so every
                    // digit sits on the same line.
                    Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Text(
                        keyLetters[digit] ?? '',
                        style: TextStyle(
                          fontFamily: Fonts.sans,
                          fontSize: size * .15,
                          height: 1.1,
                          letterSpacing: size * .0225,
                          fontWeight: FontWeight.w700,
                          color: Palette.text,
                        ),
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
