import 'package:flutter/animation.dart';

/// Every movement of the app, on the curves of the web app (`--spring`,
/// `--glide` and the keyframes of webapp/src/styles): both must feel the same.
abstract final class Motion {
  /// `--spring`: leaves at once, lands long and soft. Presses, hovers,
  /// menus, everything small.
  static const Curve out = Cubic(.22, 1, .36, 1);

  /// A window growing out of what was tapped: a hair past its size, then
  /// settles.
  static const Curve spring = Cubic(.2, .9, .25, 1.04);

  /// The grey capsule under the chosen tab and the knob of a switch: they
  /// slide a little too far and come back.
  static const Curve glide = Cubic(.3, 1.25, .5, 1);

  /// `--glide`, iPhone's sheet: quick start, long soft landing, never past
  /// the end.
  static const Curve sheet = Cubic(.32, .72, 0, 1);

  /// The sheet going down, a window going away (played forwards: use
  /// `.flipped` as a reverseCurve).
  static const Curve sheetAway = Cubic(.5, 0, .75, .4);
  static const Curve away = Cubic(.32, 0, .67, 0);
}
