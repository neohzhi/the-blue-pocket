import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Draws the navigation-arrow location puck: a translucent heading beam in
/// front of a rounded, notched triangle with a white outline and soft shadow,
/// legible on light, dark and satellite styles.
///
/// Drawn pointing up (north); Mapbox rotates the bearing layer to the device
/// heading.
class LocationPuckImages {
  const LocationPuckImages({required this.arrow, required this.transparent});

  /// Rotating layer: beam + arrow. Goes in `LocationPuck2D.bearingImage`.
  final Uint8List arrow;

  /// 1x1 transparent PNG. Used for `topImage` / `shadowImage` so Mapbox does
  /// not fall back to its default blue dot / shadow.
  final Uint8List transparent;

  static LocationPuckImages? _cache;
  static double? _cachedDpr;

  /// Builds (and caches) the puck images for the given device pixel ratio.
  static Future<LocationPuckImages> build({
    required double devicePixelRatio,
    double logicalSize = 76,
    ui.Color color = const ui.Color(0xFF1A73E8),
  }) async {
    if (_cache != null && _cachedDpr == devicePixelRatio) return _cache!;

    final arrow = await _drawArrow(
      size: (logicalSize * devicePixelRatio).round(),
      color: color,
    );
    final transparent = await _drawTransparentPixel();

    _cachedDpr = devicePixelRatio;
    return _cache = LocationPuckImages(arrow: arrow, transparent: transparent);
  }

  static Future<Uint8List> _drawArrow({
    required int size,
    required ui.Color color,
  }) async {
    final s = size.toDouble();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final c = ui.Offset(s / 2, s / 2);

    const halfAngle = 36 * math.pi / 180;
    final beamRadius = s * 0.49;
    final beamRect = ui.Rect.fromCircle(center: c, radius: beamRadius);
    final beamPath = ui.Path()
      ..moveTo(c.dx, c.dy)
      ..arcTo(beamRect, -math.pi / 2 - halfAngle, halfAngle * 2, false)
      ..close();
    final beamPaint = ui.Paint()
      ..shader = ui.Gradient.radial(
        c,
        beamRadius,
        [color.withAlpha(97), color.withAlpha(0)],
        const [0.15, 1.0],
      );
    canvas.drawPath(beamPath, beamPaint);

    final r = s * 0.19; // arrow "radius"; total height is ~1.8 * r
    final arrowPath = ui.Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.82, c.dy + r * 0.82)
      ..lineTo(c.dx, c.dy + r * 0.36)
      ..lineTo(c.dx - r * 0.82, c.dy + r * 0.82)
      ..close();

    canvas.save();
    canvas.translate(0, s * 0.012);
    canvas.drawPath(
      arrowPath,
      ui.Paint()
        ..color = const ui.Color(0x55000000)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = s * 0.06
        ..strokeJoin = ui.StrokeJoin.round
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, s * 0.02),
    );
    canvas.restore();

    final outline = ui.Paint()
      ..color = const ui.Color(0xFFFFFFFF)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = s * 0.065
      ..strokeJoin = ui.StrokeJoin.round;
    canvas.drawPath(arrowPath, outline);

    final fill = ui.Paint()
      ..color = color
      ..style = ui.PaintingStyle.fill;
    canvas.drawPath(arrowPath, fill);

    // Rounded fill corners (fill + thin same-colour stroke).
    canvas.drawPath(
      arrowPath,
      ui.Paint()
        ..color = color
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = s * 0.02
        ..strokeJoin = ui.StrokeJoin.round,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  static Future<Uint8List> _drawTransparentPixel() async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder);
    final image = await recorder.endRecording().toImage(1, 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }
}
