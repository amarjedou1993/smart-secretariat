import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// Repeating patterns painted from one small cached tile.
///
/// A lattice drawn as thousands of paths is re-tessellated on every frame
/// that touches its layer (Impeller keeps no raster cache), which cost the
/// phone whole milliseconds per frame. Here one tile is rasterised once per
/// (pattern, pixel ratio) and the canvas fills its rect with a repeating
/// image shader: one draw call whatever the screen size.
abstract final class TilePattern {
  static final _cache = <Object, ui.Image>{};

  /// Fills [rect] with the tile drawn by [draw] in a [cell]×[cell] box.
  /// [key] must identify what [draw] paints (pattern, cell, colour).
  static void paint(
    Canvas canvas,
    Rect rect, {
    required Object key,
    required double cell,
    required void Function(Canvas canvas, double cell) draw,
  }) {
    final dpr = _pixelRatio();
    // A whole number of pixels per tile, so repeats never drift or seam.
    final px = (cell * dpr).round().clamp(2, 1024);
    final image = _cache.putIfAbsent((key, px), () {
      final recorder = ui.PictureRecorder();
      final c = Canvas(recorder)
        ..clipRect(Rect.fromLTWH(0, 0, px.toDouble(), px.toDouble()))
        ..scale(px / cell);
      draw(c, cell);
      return recorder.endRecording().toImageSync(px, px);
    });
    final s = cell / px;
    final paint = Paint()
      ..filterQuality = FilterQuality.low
      ..shader = ui.ImageShader(
        image,
        TileMode.repeated,
        TileMode.repeated,
        Float64List.fromList([s, 0, 0, 0, 0, s, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
      );
    canvas.drawRect(rect, paint);
  }

  static double _pixelRatio() {
    final views = ui.PlatformDispatcher.instance.views;
    return views.isEmpty ? 2 : views.first.devicePixelRatio;
  }
}
