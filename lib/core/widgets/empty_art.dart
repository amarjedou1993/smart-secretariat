import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/tokens.dart';

/// Spot illustration for an empty list, in the Ivoire language: two white
/// cards fanned behind an ink tile that carries the page's own icon, on a
/// soft halo, with a few amber sparkles. Built from the scheme, so it reads
/// the same by day and by night.
class EmptySpot extends StatelessWidget {
  const EmptySpot({super.key, required this.icon, this.scale = 1});

  /// The page's own icon (meetings, calls, bell…).
  final IconData icon;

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
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // Halo: a soft disc and one hairline ring.
        Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Palette.inner, Palette.inner.withValues(alpha: 0)],
              stops: const [.42, 1],
            ),
          ),
        ),
        Container(
          width: 124,
          height: 124,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Palette.border),
          ),
        ),
        // Two cards fanned out behind the tile.
        const Positioned(
          left: 6,
          top: 44,
          child: _MiniCard(angle: -.1745, dot: true),
        ),
        const Positioned(right: 6, top: 30, child: _MiniCard(angle: .1396)),
        // The ink tile with the page's icon.
        Container(
          width: 68,
          height: 68,
          decoration: ShapeDecoration(
            color: Palette.ink,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            shadows: Elevation.card,
          ),
          child: Icon(icon, size: 30, color: Palette.onInk),
        ),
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
            child: Icon(AppIcons.check, size: 15, color: Palette.ok),
          ),
        ),
        // Amber sparkles.
        Positioned(
          left: 40,
          top: 14,
          child: Icon(
            AppIcons.sparkle,
            size: 11,
            color: BoxTone.instructions.fill,
          ),
        ),
        Positioned(
          right: 30,
          bottom: 16,
          child: Icon(
            AppIcons.sparkle,
            size: 9,
            color: BoxTone.instructions.fill,
          ),
        ),
      ],
    );
  }
}

/// A small white card with two text lines, the front one with a dot.
class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.angle, this.dot = false});
  final double angle;
  final bool dot;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: Container(
      width: 74,
      height: 56,
      decoration: BoxDecoration(
        color: Palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.border),
      ),
      child: Stack(
        children: [
          if (dot)
            Positioned(
              left: 9,
              top: 9,
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Palette.accent.withValues(alpha: .35),
                ),
              ),
            ),
          for (final top in const [26.0, 38.0])
            Positioned(
              left: 9,
              top: top,
              child: Container(
                width: 38,
                height: 5,
                decoration: BoxDecoration(
                  color: Palette.innerHigh,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
