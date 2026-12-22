import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';
import '../theme/tokens.dart';
import 'modal.dart' show Motion;

/// What an empty list means, shown as a small badge on the illustration:
/// a free day ([dawn]), no one waiting ([tea]), all clear ([night]).
enum EmptyArt { dawn, tea, night }

/// Spot illustration for an empty list, in the Ivoire language: two white
/// cards fanned behind an ink tile that carries the page's own icon, on a
/// soft halo, with a few amber sparkles. Built from the scheme, so it reads
/// the same by day and by night.
class EmptySpot extends StatelessWidget {
  const EmptySpot({super.key, required this.icon, this.art, this.scale = 1});

  /// The page's own icon (meetings, calls, bell…).
  final IconData icon;

  /// Adds the meaning badge on the tile.
  final EmptyArt? art;
  final double scale;

  static const _w = 200.0, _h = 136.0;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final scene = ExcludeSemantics(
      child: SizedBox(
        width: _w * scale,
        height: _h * scale,
        child: FittedBox(
          child: SizedBox(width: _w, height: _h, child: _scene()),
        ),
      ),
    );
    if (still) return scene;
    // Settles in once, on the app's soft spring.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 620),
      curve: Motion.spring,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(scale: .9 + .1 * t, child: child),
      ),
      child: scene,
    );
  }

  Widget _scene() {
    final (badgeIcon, badgeColor) = switch (art) {
      EmptyArt.night => (PhosphorIconsBold.check, Palette.ok),
      EmptyArt.dawn => (PhosphorIconsBold.sun, Palette.accent),
      EmptyArt.tea => (PhosphorIconsBold.coffee, Palette.accent),
      null => (null, Palette.accent),
    };
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // Halo: a soft disc and one hairline ring.
        Container(
          width: 168,
          height: 168,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Palette.inner, Palette.inner.withValues(alpha: 0)],
              stops: const [.45, 1],
            ),
          ),
        ),
        Container(
          width: 124,
          height: 124,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Palette.border.withValues(alpha: .7)),
          ),
        ),
        // Two cards fanned out behind the tile.
        const Positioned(
          left: 6,
          top: 44,
          child: _MiniCard(angle: -.18, lines: [38, 24]),
        ),
        const Positioned(
          right: 6,
          top: 30,
          child: _MiniCard(angle: .14, lines: [30, 42]),
        ),
        // The ink tile with the page's icon.
        Container(
          width: 68,
          height: 68,
          decoration: ShapeDecoration(
            color: Palette.ink,
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            shadows: Elevation.card,
          ),
          child: Icon(icon, size: 30, color: Palette.onInk),
        ),
        if (badgeIcon != null)
          Positioned(
            left: _w / 2 + 18,
            top: _h / 2 - 46,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Palette.card,
                border: Border.all(color: Palette.border),
                boxShadow: Elevation.card,
              ),
              child: Icon(badgeIcon, size: 15, color: badgeColor),
            ),
          ),
        // Amber sparkles.
        const Positioned(left: 40, top: 14, child: _Sparkle(11)),
        const Positioned(right: 30, bottom: 16, child: _Sparkle(9)),
        const Positioned(left: 58, bottom: 10, child: _Sparkle(6)),
      ],
    );
  }
}

/// A small white card with a dot and two text lines.
class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.angle, required this.lines});
  final double angle;
  final List<double> lines;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: Container(
      width: 74,
      height: 56,
      padding: const EdgeInsets.all(Space.s),
      decoration: BoxDecoration(
        color: Palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.border),
        boxShadow: Elevation.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Palette.accent.withValues(alpha: .35),
            ),
          ),
          for (final w in lines)
            Container(
              width: w,
              height: 5,
              decoration: BoxDecoration(
                color: Palette.inner,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Four-pointed star.
class _Sparkle extends StatelessWidget {
  const _Sparkle(this.size);
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _SparklePainter(Palette.accent.withValues(alpha: .75)),
  );
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2, k = r * .22;
    final path = Path()..moveTo(c.dx, c.dy - r);
    for (var i = 0; i < 4; i++) {
      final a = -math.pi / 2 + i * math.pi / 2;
      final mid = a + math.pi / 4;
      path
        ..lineTo(c.dx + k * math.cos(mid), c.dy + k * math.sin(mid))
        ..lineTo(
          c.dx + r * math.cos(a + math.pi / 2),
          c.dy + r * math.sin(a + math.pi / 2),
        );
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.color != color;
}
