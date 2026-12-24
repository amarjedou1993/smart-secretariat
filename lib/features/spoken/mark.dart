import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';

/// The two colours of the voice, on the button and on the panel.
LinearGradient spokenColors() => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Palette.ink, BoxTone.people.fill],
);

/// « Parler »: sound waves, apart from the microphone of the voice
/// instructions.
class SpeakIcon extends StatelessWidget {
  const SpeakIcon({super.key, this.size = 18, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _Waves(color ?? IconTheme.of(context).color ?? Palette.text),
  );
}

class _Waves extends CustomPainter {
  const _Waves(this.color);
  final Color color;

  static const _bars = [
    (120, 160),
    (260, 400),
    (400, 640),
    (540, 340),
    (680, 500),
    (820, 200),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 960;
    final paint = Paint()..color = color;
    for (final (x, h) in _bars) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x * u, 480 * u),
            width: 72 * u,
            height: h * u,
          ),
          Radius.circular(36 * u),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Waves old) => old.color != color;
}
