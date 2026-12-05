import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/daylight.dart';
import '../theme/tokens.dart';

/// Round portrait with a gold ring. Shows [initials] on a deep green
/// gradient until a photo is available.
class GoldAvatar extends StatelessWidget {
  const GoldAvatar({
    super.key,
    required this.initials,
    this.size = 48,
    this.photo,
    this.semanticLabel,
  });

  final String initials;
  final double size;
  final ImageProvider? photo;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ring = (size / 30).clamp(1.5, 4.0);
    final gap = (size / 22).clamp(2.0, 6.0);
    return Semantics(
      label: semanticLabel,
      image: true,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(ring),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const SweepGradient(
            colors: [
              Color(0xFFF3DC95),
              Palette.gold,
              Color(0xFF8C6E2A),
              Palette.gold,
              Color(0xFFF3DC95),
            ],
            stops: [0, .3, .55, .8, 1],
          ),
          boxShadow: [
            if (size >= 72)
              BoxShadow(
                color: Palette.gold.withValues(alpha: .18),
                blurRadius: size / 4,
              ),
          ],
        ),
        child: Container(
          padding: EdgeInsets.all(gap),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Palette.midnight,
          ),
          child: ClipOval(
            child: photo != null
                ? Image(image: photo!, fit: BoxFit.cover)
                : DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(-.35, -.45),
                        radius: 1.1,
                        colors: [Color(0xFF1F5A44), Color(0xFF0C2E22)],
                      ),
                    ),
                    child: Center(
                      child: ShaderMask(
                        shaderCallback: (r) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFF3DC95), Palette.gold],
                        ).createShader(r),
                        child: Text(
                          initials,
                          style: TextStyle(
                            fontFamily: Fonts.serif,
                            fontSize: size * .3,
                            fontWeight: FontWeight.w500,
                            letterSpacing: size * .01,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

enum PillKind { gold, ghost, outline }

/// The rounded button of the design. Gold = primary action.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = PillKind.gold,
    this.height = 52,
    this.expand = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final PillKind kind;
  final double height;
  final bool expand;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (kind) {
      PillKind.gold => (Palette.gold, Palette.night, null),
      PillKind.ghost => (Colors.transparent, Palette.text, Palette.ghost),
      PillKind.outline => (Colors.transparent, Palette.gold, Palette.gold),
    };
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
        Size(expand ? double.infinity : kMinTouch, height),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 24),
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled)
            ? bg.withValues(alpha: .4)
            : (s.contains(WidgetState.pressed) && kind == PillKind.gold
                  ? Palette.goldLight
                  : bg),
      ),
      foregroundColor: WidgetStatePropertyAll(fg),
      overlayColor: WidgetStatePropertyAll(fg.withValues(alpha: .08)),
      shape: WidgetStatePropertyAll(
        StadiumBorder(
          side: border == null ? BorderSide.none : BorderSide(color: border),
        ),
      ),
      textStyle: WidgetStatePropertyAll(Theme.of(context).textTheme.labelLarge),
      elevation: const WidgetStatePropertyAll(0),
    );
    final child = icon == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [icon!, const SizedBox(width: 8), Text(label)],
          );
    return TextButton(onPressed: onPressed, style: style, child: child);
  }
}

/// The card of the design: thin gold border, very light glass effect.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.xl),
    this.highlight = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.card),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(
              color: highlight ? Palette.gold : Palette.cardBorder,
            ),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x0DFFFFFF), Color(0x04FFFFFF)],
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Small uppercase label above a section ("PROGRAMME", "À VALIDER").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final style = Theme.of(context).textTheme.labelSmall!
        .copyWith(color: color);
    return Semantics(
      header: true,
      child: Text(isArabic ? text : text.toUpperCase(), style: style),
    );
  }
}

/// The crescent and star mark of the app (own logo, not the state emblem).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 30, this.color = Palette.gold});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _MarkPainter(color)),
  );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 44;
    canvas.scale(s);
    final paint = Paint()
      ..color = color
      ..isAntiAlias = true;
    // Crescent opening upwards: a disc minus a slightly smaller disc above it.
    final crescent = Path.combine(
      PathOperation.difference,
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(22, 24), radius: 15)),
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(22, 18.5), radius: 13)),
    );
    // Five-pointed star centred above the crescent.
    final star = Path();
    const c = Offset(22, 14);
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? 6.2 : 2.5;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    canvas
      ..drawPath(crescent, paint)
      ..drawPath(star, paint);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color;
}

/// The small arc in the header showing where the sun is in the day.
class SunArc extends StatelessWidget {
  const SunArc({
    super.key,
    required this.time,
    required this.semanticLabel,
    this.width = 96,
  });

  final DateTime time;
  final String semanticLabel;
  final double width;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    child: CustomPaint(
      size: Size(width, width * .3),
      painter: _SunArcPainter(sunProgress(time)),
    ),
  );
}

class _SunArcPainter extends CustomPainter {
  _SunArcPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120, size.height / 36);
    const p0 = Offset(4, 32), c = Offset(60, -12), p2 = Offset(116, 32);
    Offset at(double u) =>
        p0 * ((1 - u) * (1 - u)) + c * (2 * (1 - u) * u) + p2 * (u * u);
    final dash = Paint()
      ..color = Palette.gold.withValues(alpha: .45)
      ..strokeWidth = 1;
    for (var u = 0.0; u < 1; u += .04) {
      canvas.drawLine(at(u), at((u + .015).clamp(0, 1)), dash);
    }
    final sun = at(t);
    canvas
      ..drawCircle(
        sun,
        10,
        Paint()..color = Palette.gold.withValues(alpha: .25),
      )
      ..drawCircle(sun, 5, Paint()..color = Palette.gold);
  }

  @override
  bool shouldRepaint(_SunArcPainter old) => old.t != t;
}
