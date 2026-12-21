import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Small warm scenes for empty lists, drawn in gold and sand on the night
/// green: a dawn over the dunes (free day), Mauritanian tea (no one
/// waiting), a crescent night (all clear).
enum EmptyArt { dawn, tea, night }

class EmptyIllustration extends StatelessWidget {
  const EmptyIllustration(this.art, {super.key, this.width = 220});
  final EmptyArt art;
  final double width;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SizedBox(
      width: width,
      height: width * .56,
      child: CustomPaint(painter: _ScenePainter(art)),
    ),
  );
}

/// Warm sand of the scenes: the scheme's amber.
Color get _sand => Palette.accent;

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.art);
  final EmptyArt art;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final bounds = Offset.zero & size;
    // Everything fades out at the left and right edges.
    canvas.saveLayer(bounds, Paint());
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Palette.gold;

    // Warm halo behind the scene.
    final glowCenter = Offset(w * .5, h * .62);
    canvas.drawCircle(
      glowCenter,
      h * .6,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Palette.gold.withValues(alpha: art == EmptyArt.night ? .10 : .20),
            Palette.gold.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: h * .6)),
    );

    switch (art) {
      case EmptyArt.dawn:
        // The sun sets behind the far dune, not on top of it.
        canvas.save();
        canvas.clipPath(
          _backCrest(w, h)
            ..lineTo(w, 0)
            ..lineTo(0, 0)
            ..close(),
        );
        _sun(canvas, Offset(w * .5, h * .78), w * .16, line);
        canvas.restore();
        _birds(canvas, w, h, line);
      case EmptyArt.night:
        _crescent(canvas, Offset(w * .36, h * .32), w * .085);
        _star(canvas, Offset(w * .47, h * .25), w * .028);
        _stars(canvas, w, h);
      case EmptyArt.tea:
        break;
    }

    _dunes(canvas, w, h, line);

    if (art == EmptyArt.tea) _tea(canvas, w, h, line);

    canvas.drawRect(
      bounds,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = LinearGradient(
          colors: [
            Colors.black.withValues(alpha: 0.0),
            Colors.black,
            Colors.black,
            Colors.black.withValues(alpha: 0.0),
          ],
          stops: [0, .18, .82, 1],
        ).createShader(bounds),
    );
    canvas.restore();
  }

  /// The far dune's crest line, shared by the sand and the sunset clip.
  static Path _backCrest(double w, double h) => Path()
    ..moveTo(0, h * .80)
    ..quadraticBezierTo(w * .28, h * .62, w * .55, h * .78)
    ..quadraticBezierTo(w * .78, h * .90, w, h * .72);

  void _dunes(Canvas canvas, double w, double h, Paint line) {
    final back = Path()
      ..moveTo(0, h * .80)
      ..quadraticBezierTo(w * .28, h * .62, w * .55, h * .78)
      ..quadraticBezierTo(w * .78, h * .90, w, h * .72)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final front = Path()
      ..moveTo(0, h * .92)
      ..quadraticBezierTo(w * .35, h * .78, w * .66, h * .90)
      ..quadraticBezierTo(w * .85, h * .97, w, h * .90)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final rect = Offset.zero & Size(w, h);
    canvas.drawPath(
      back,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_sand.withValues(alpha: .22), _sand.withValues(alpha: 0)],
        ).createShader(rect),
    );
    canvas.drawPath(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_sand.withValues(alpha: .30), _sand.withValues(alpha: .02)],
        ).createShader(rect),
    );
    // Gold crests that fade towards the edges.
    final crest = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          Palette.gold.withValues(alpha: 0),
          Palette.gold.withValues(alpha: .8),
          Palette.gold.withValues(alpha: 0),
        ],
      ).createShader(rect);
    canvas.drawPath(
      Path()
        ..moveTo(0, h * .80)
        ..quadraticBezierTo(w * .28, h * .62, w * .55, h * .78)
        ..quadraticBezierTo(w * .78, h * .90, w, h * .72),
      crest,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, h * .92)
        ..quadraticBezierTo(w * .35, h * .78, w * .66, h * .90)
        ..quadraticBezierTo(w * .85, h * .97, w, h * .90),
      crest,
    );
  }

  void _sun(Canvas canvas, Offset c, double r, Paint line) {
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.goldLight, Palette.gold.withValues(alpha: .55)],
        ).createShader(rect),
    );
    final ray = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = Palette.gold.withValues(alpha: .55);
    for (var i = 1; i < 8; i++) {
      final a = math.pi + i * math.pi / 8;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * (r * 1.3), c + d * (r * 1.62), ray);
    }
  }

  void _birds(Canvas canvas, double w, double h, Paint line) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = Palette.text.withValues(alpha: .55);
    for (final (x, y, s) in [(.70, .22, 1.0), (.78, .30, .75)]) {
      final o = Offset(w * x, h * y);
      final k = w * .03 * s;
      canvas.drawPath(
        Path()
          ..moveTo(o.dx - k, o.dy - k * .2)
          ..quadraticBezierTo(o.dx - k * .45, o.dy - k * .75, o.dx, o.dy)
          ..quadraticBezierTo(
            o.dx + k * .45,
            o.dy - k * .75,
            o.dx + k,
            o.dy - k * .2,
          ),
        p,
      );
    }
  }

  void _crescent(Canvas canvas, Offset c, double r) {
    final moon = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final bite = Path()
      ..addOval(
        Rect.fromCircle(center: c + Offset(r * .45, -r * .2), radius: r * .86),
      );
    canvas.drawPath(
      Path.combine(PathOperation.difference, moon, bite),
      Paint()..color = Palette.goldLight,
    );
  }

  void _star(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final d = i.isEven ? r : r * .45;
      final p = c + Offset(math.cos(a), math.sin(a)) * d;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = Palette.goldLight);
  }

  void _stars(Canvas canvas, double w, double h) {
    final p = Paint()..color = Palette.text.withValues(alpha: .5);
    for (final (x, y, r) in [
      (.62, .18, 1.4),
      (.74, .34, 1.0),
      (.84, .16, 1.6),
      (.22, .50, 1.0),
      (.15, .22, 1.3),
      (.56, .44, .9),
    ]) {
      canvas.drawCircle(Offset(w * x, h * y), r, p);
    }
  }

  /// A Mauritanian teapot and two small glasses on a round tray.
  void _tea(Canvas canvas, double w, double h, Paint line) {
    final s = w / 220;
    canvas.save();
    canvas.translate(w * .5, h * .80);
    canvas.scale(s);

    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Palette.innerHigh, Palette.inner],
      ).createShader(const Rect.fromLTWH(-40, -70, 80, 70));
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = Palette.gold;

    // Tray.
    final tray = Rect.fromCenter(center: Offset.zero, width: 150, height: 16);
    canvas.drawOval(tray, Paint()..color = Palette.innerHigh);
    canvas.drawOval(tray, stroke);

    // Teapot body, spout, lid and handle.
    final body = Path()
      ..moveTo(-22, -4)
      ..cubicTo(-32, -10, -30, -34, -16, -40)
      ..lineTo(16, -40)
      ..cubicTo(30, -34, 32, -10, 22, -4)
      ..close();
    final spout = Path()
      ..moveTo(-24, -22)
      ..quadraticBezierTo(-40, -26, -50, -46)
      ..lineTo(-46, -48)
      ..quadraticBezierTo(-38, -34, -27, -30);
    final lid = Path()
      ..moveTo(-14, -40)
      ..quadraticBezierTo(0, -56, 14, -40);
    canvas.drawPath(body, fill);
    canvas.drawPath(body, stroke);
    canvas.drawPath(spout, stroke);
    canvas.drawPath(lid, stroke);
    canvas.drawCircle(const Offset(0, -52), 3, Paint()..color = Palette.gold);
    canvas.drawPath(
      Path()
        ..moveTo(24, -32)
        ..cubicTo(40, -32, 40, -12, 24, -12),
      stroke,
    );
    // A gold band around the body.
    canvas.drawLine(const Offset(-28, -22), const Offset(28, -22), stroke);

    // Two glasses, half full of amber tea under the foam.
    for (final x in [40.0, 58.0]) {
      final glass = Path()
        ..moveTo(x - 6, -22)
        ..lineTo(x - 4.5, -4)
        ..lineTo(x + 4.5, -4)
        ..lineTo(x + 6, -22);
      canvas.drawPath(
        Path()
          ..moveTo(x - 5.3, -14)
          ..lineTo(x - 4.5, -4)
          ..lineTo(x + 4.5, -4)
          ..lineTo(x + 5.3, -14)
          ..close(),
        Paint()..color = Palette.accent.withValues(alpha: .8),
      );
      canvas.drawRect(
        Rect.fromLTRB(x - 5.6, -18, x + 5.6, -14),
        Paint()..color = _sand.withValues(alpha: .8),
      );
      canvas.drawPath(glass, stroke..strokeWidth = 1.2);
    }

    // Steam from the spout.
    final steam = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = Palette.text.withValues(alpha: .4);
    for (final dx in [-50.0, -42.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(dx, -54)
          ..cubicTo(dx - 6, -62, dx + 6, -68, dx, -78),
        steam,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.art != art;
}
