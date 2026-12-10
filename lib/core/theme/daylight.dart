import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'tile_pattern.dart';
import 'tokens.dart';

/// One moment of the day: the background colour and the soft light that
/// falls on it.
@immutable
class DaylightKey {
  const DaylightKey(
    this.hour,
    this.base,
    this.glow,
    this.glowCenter,
    this.glowRadius,
  );

  /// Hour of the day, 0 to 24 (fractional).
  final double hour;
  final Color base;
  final Color glow;

  /// Centre of the light, in [Alignment] coordinates (can be off-screen).
  final Alignment glowCenter;

  /// Radius of the light, relative to the shortest side of the screen.
  final double glowRadius;
}

/// Key moments, from the mockups (dawn, late morning, midday, evening, night).
/// The engine interpolates between them, so the light changes slowly and
/// never jumps.
const List<DaylightKey> kDaylightKeys = [
  DaylightKey(0, Color(0xFF03130E), Color(0x4D485CAA), Alignment(-1, -1), 1.4),
  DaylightKey(6, Color(0xFF06201A), Color(0x33EC965A), Alignment(1, -1.1), 1.3),
  DaylightKey(7.5, Color(0xFF08251D), Color(0x52EC965A), Alignment(1, -1), 1.4),
  DaylightKey(
    10.75,
    Color(0xFF072219),
    Color(0x3DF0BE6E),
    Alignment(0.7, -1.3),
    1.6,
  ),
  DaylightKey(
    13,
    Color(0xFF09281F),
    Color(0x33F6E2AA),
    Alignment(0, -1.5),
    1.8,
  ),
  DaylightKey(
    17.5,
    Color(0xFF08241C),
    Color(0x38ECAA5A),
    Alignment(-0.8, -1),
    1.5,
  ),
  DaylightKey(
    19.5,
    Palette.midnight,
    Color(0x4D485CAA),
    Alignment(-1, -1),
    1.4,
  ),
  DaylightKey(24, Color(0xFF03130E), Color(0x4D485CAA), Alignment(-1, -1), 1.4),
];

/// Returns the light for [time], interpolated between the two closest keys.
DaylightKey daylightAt(DateTime time) {
  final h = time.hour + time.minute / 60 + time.second / 3600;
  for (var i = 0; i < kDaylightKeys.length - 1; i++) {
    final a = kDaylightKeys[i];
    final b = kDaylightKeys[i + 1];
    if (h >= a.hour && h <= b.hour) {
      final t = (h - a.hour) / (b.hour - a.hour);
      return DaylightKey(
        h,
        Color.lerp(a.base, b.base, t)!,
        Color.lerp(a.glow, b.glow, t)!,
        Alignment.lerp(a.glowCenter, b.glowCenter, t)!,
        a.glowRadius + (b.glowRadius - a.glowRadius) * t,
      );
    }
  }
  return kDaylightKeys.first;
}

/// Position of the sun on its arc, 0 at 06:00 and 1 at 20:00, clamped.
double sunProgress(DateTime time) {
  final h = time.hour + time.minute / 60;
  return ((h - 6) / 14).clamp(0.0, 1.0);
}

/// Paints the daylight background behind [child] and refreshes it every
/// minute. Pass [clock] to freeze the time (tests, demos, mockup review).
class DaylightBackground extends StatefulWidget {
  const DaylightBackground({super.key, required this.child, this.clock});

  final Widget child;
  final DateTime Function()? clock;

  @override
  State<DaylightBackground> createState() => _DaylightBackgroundState();
}

class _DaylightBackgroundState extends State<DaylightBackground> {
  Timer? _timer;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final light = daylightAt(_now);
    return AnimatedContainer(
      duration: const Duration(seconds: 30),
      color: light.base,
      child: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final side = math.min(box.maxWidth, box.maxHeight);
              final ratio =
                  side /
                  math
                      .max(box.maxWidth, box.maxHeight)
                      .clamp(1, double.infinity);
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: light.glowCenter,
                    radius: light.glowRadius * ratio,
                    colors: [light.glow, light.glow.withValues(alpha: 0)],
                    stops: const [0, 1],
                  ),
                ),
              );
            },
          ),
          if (!lookPlain)
            const RepaintBoundary(
              child: CustomPaint(painter: DiamondPatternPainter()),
            ),
          // Screens repaint on their own layer, never the background.
          RepaintBoundary(child: widget.child),
        ],
      ),
    );
  }
}

/// The faint gold diamond lattice of the design (5 % gold, 28 px cells).
class DiamondPatternPainter extends CustomPainter {
  const DiamondPatternPainter({
    this.cell = 28,
    this.color = const Color(0x0DD4B25A),
  });

  final double cell;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => TilePattern.paint(
    canvas,
    Offset.zero & size,
    key: ('diamond', cell, color),
    cell: cell,
    draw: (c, cell) {
      // Diamonds centred on the tile corners and its middle: rows every
      // half cell, every other row shifted by half a cell.
      final half = cell / 4;
      final path = Path();
      for (final o in [
        Offset.zero,
        Offset(cell, 0),
        Offset(0, cell),
        Offset(cell, cell),
        Offset(cell / 2, cell / 2),
      ]) {
        path
          ..moveTo(o.dx, o.dy - half)
          ..lineTo(o.dx + half, o.dy)
          ..lineTo(o.dx, o.dy + half)
          ..lineTo(o.dx - half, o.dy)
          ..close();
      }
      c.drawPath(path, Paint()..color = color);
    },
  );

  @override
  bool shouldRepaint(DiamondPatternPainter oldDelegate) =>
      oldDelegate.cell != cell || oldDelegate.color != color;
}
