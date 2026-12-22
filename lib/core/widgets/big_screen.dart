import 'package:flutter/widgets.dart';

/// A wall screen: the whole app is laid out as on a big tablet, then drawn
/// [scale] times larger, windows and menus included. Letters stay sharp
/// (they are drawn at their final size) and nothing changes place.
class BigScreen extends StatelessWidget {
  const BigScreen({super.key, required this.scale, required this.child});

  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size / scale;
    // The same widgets at every scale, so that turning the big screen on or
    // off keeps the page and what is typed in it.
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.fromSize(
        size: size,
        child: MediaQuery(
          data: media.copyWith(
            size: size,
            devicePixelRatio: media.devicePixelRatio * scale,
            padding: media.padding / scale,
            viewPadding: media.viewPadding / scale,
            viewInsets: media.viewInsets / scale,
            systemGestureInsets: media.systemGestureInsets / scale,
          ),
          child: child,
        ),
      ),
    );
  }
}
