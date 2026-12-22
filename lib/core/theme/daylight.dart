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

/// The light of [time]. Since « Ivoire & encre » (21 December 2026) the page
/// is plain: ivory by day, ink by night (the scheme decides), with no tint
/// or glow. The API stays for the hero cards that still read it.
DaylightKey daylightAt(DateTime time) => DaylightKey(
  time.hour + time.minute / 60,
  Palette.page,
  Palette.page.withValues(alpha: 0),
  Alignment.topCenter,
  1,
);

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
  @override
  Widget build(BuildContext context) => ColoredBox(
    // Phones: a shade deeper, so white boxes stand out without heavy
    // shadows (Apple's grouped background).
    color: MediaQuery.sizeOf(context).width < 600
        ? Palette.pageDeep
        : Palette.page,
    // Screens repaint on their own layer, never the background.
    child: RepaintBoundary(child: widget.child),
  );
}

/// The faint gold diamond lattice of the design (5 % gold, 28 px cells).
class DiamondPatternPainter extends CustomPainter {
  const DiamondPatternPainter({
    this.cell = 28,
    this.color = const Color(0x0D000000),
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
