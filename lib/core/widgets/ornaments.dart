import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tile_pattern.dart';
import '../theme/tokens.dart';

/// Decorative elements drawn from Mauritanian architecture: the carved
/// lozenge friezes of Chinguetti and Ouadane doors, and the painted
/// triangles and nested diamonds of Oualata walls. Gold hairlines only.

/// Horizontal frieze: nested lozenges linked by small triangles.
class Frieze extends StatelessWidget {
  const Frieze({super.key, this.height = 14, this._color, this.opacity = .55});

  final double height;
  final Color? _color;
  Color get color => _color ?? Palette.brand;
  final double opacity;

  /// Ivoire & encre (21 December 2026) has no ornament: the frieze keeps
  /// its space but draws nothing, unless [lookOrnaments] is on.
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: lookOrnaments
          ? CustomPaint(
              painter: _FriezePainter(color.withValues(alpha: opacity)),
            )
          : null,
    ),
  );
}

class _FriezePainter extends CustomPainter {
  _FriezePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final cell = h * 2.2;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final fill = Paint()..color = color;
    final mid = h / 2;
    canvas.drawLine(Offset(0, 0.5), Offset(size.width, 0.5), stroke);
    canvas.drawLine(Offset(0, h - .5), Offset(size.width, h - .5), stroke);
    for (double x = cell / 2; x < size.width; x += cell) {
      final outer = Path()
        ..moveTo(x, 2)
        ..lineTo(x + mid - 1, mid)
        ..lineTo(x, h - 2)
        ..lineTo(x - mid + 1, mid)
        ..close();
      canvas.drawPath(outer, stroke);
      canvas.drawCircle(Offset(x, mid), 1.4, fill);
      // Small triangles between lozenges, pointing up and down alternately.
      final tx = x + cell / 2;
      final tri = Path()
        ..moveTo(tx - 2.5, h - 1)
        ..lineTo(tx, h - 4.5)
        ..lineTo(tx + 2.5, h - 1)
        ..close()
        ..moveTo(tx - 2.5, 1)
        ..lineTo(tx, 4.5)
        ..lineTo(tx + 2.5, 1)
        ..close();
      canvas.drawPath(tri, fill);
    }
  }

  @override
  bool shouldRepaint(_FriezePainter old) => old.color != color;
}

/// Short centred ornament: hairline, lozenge, hairline.
class OrnamentDivider extends StatelessWidget {
  const OrnamentDivider({super.key, this.width = 120, this._color});

  final double width;
  final Color? _color;
  Color get color => _color ?? Palette.brand;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: width,
      height: 10,
      child: lookOrnaments
          ? CustomPaint(painter: _OrnamentPainter(color))
          : Center(
              child: SizedBox(
                width: width / 3,
                height: 1,
                child: ColoredBox(color: Palette.border),
              ),
            ),
    ),
  );
}

class _OrnamentPainter extends CustomPainter {
  _OrnamentPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final line = Paint()
      ..shader = LinearGradient(
        colors: [color.withValues(alpha: 0), color, color.withValues(alpha: 0)],
      ).createShader(Offset.zero & size)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, c.dy), Offset(c.dx - 9, c.dy), line);
    canvas.drawLine(Offset(c.dx + 9, c.dy), Offset(size.width, c.dy), line);
    final d = Path()
      ..moveTo(c.dx, c.dy - 4.5)
      ..lineTo(c.dx + 4.5, c.dy)
      ..lineTo(c.dx, c.dy + 4.5)
      ..lineTo(c.dx - 4.5, c.dy)
      ..close();
    canvas.drawPath(
      d,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawCircle(c, 1.2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_OrnamentPainter old) => old.color != color;
}

/// Eight-pointed star lattice (khatam), very faint, for card headers.
class StarLattice extends StatelessWidget {
  const StarLattice({super.key, this.cell = 36, this.color});

  final double cell;
  final Color? color;

  @override
  Widget build(BuildContext context) => !lookOrnaments
      ? const SizedBox.shrink()
      : ExcludeSemantics(
          child: RepaintBoundary(
            child: SizedBox.expand(
              child: CustomPaint(
                painter: _StarLatticePainter(
                  cell,
                  color ?? Palette.accent.withValues(alpha: .08),
                ),
              ),
            ),
          ),
        );
}

class _StarLatticePainter extends CustomPainter {
  _StarLatticePainter(this.cell, this.color);
  final double cell;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => TilePattern.paint(
    canvas,
    Offset.zero & size,
    key: ('stars', cell, color),
    cell: cell,
    draw: (c, cell) {
      final p = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      final r = cell * .32;
      // One star per tile corner; the tile clips each to its quarter.
      for (final centre in [
        Offset.zero,
        Offset(cell, 0),
        Offset(0, cell),
        Offset(cell, cell),
      ]) {
        // Two overlapping squares = eight-pointed star.
        for (final rot in [0.0, math.pi / 4]) {
          final path = Path();
          for (var i = 0; i < 4; i++) {
            final a = rot + i * math.pi / 2;
            final pt = centre + Offset(math.cos(a) * r, math.sin(a) * r);
            i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
          }
          path.close();
          c.drawPath(path, p);
        }
      }
    },
  );

  @override
  bool shouldRepaint(_StarLatticePainter old) =>
      old.cell != cell || old.color != color;
}

/// Fades and lifts its child in, after [index] × 50 ms.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  // Only the first items wait their turn, so a long list never feels slow.
  // The stagger lives in one controller (no timers to leak).
  static const _step = 45;
  static const _run = 360;

  late final int _delay = widget.index.clamp(0, 6) * _step;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _delay + _run),
  )..forward();
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(_delay / (_delay + _run), 1, curve: Curves.easeOutCubic),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return FadeTransition(
      opacity: _t,
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 16 * (1 - _t.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// A whole number that counts up to its value when it first shows, and
/// rolls to the new value when it changes. Still under reduced motion.
class CountUp extends StatefulWidget {
  const CountUp(this.value, {super.key, this.style});
  final int value;
  final TextStyle? style;

  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp> {
  int _from = 0;

  @override
  void didUpdateWidget(CountUp old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _from = old.value;
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text('${widget.value}', style: widget.style);
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey(widget.value),
      tween: Tween(begin: _from.toDouble(), end: widget.value.toDouble()),
      duration: Duration(
        milliseconds: (300 + 60 * (widget.value - _from).abs()).clamp(300, 900),
      ),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        '${v.round()}',
        style: widget.style,
        semanticsLabel: '${widget.value}',
      ),
    );
  }
}
