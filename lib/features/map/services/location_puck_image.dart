import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Draws the navigation-arrow location puck: a translucent heading beam in
/// front of a rounded, notched triangle with a white outline and soft shadow,
/// legible on light, dark and satellite styles.
///
/// Drawn pointing up (north); Mapbox rotates the bearing layer to the device
/// heading.
///
/// The puck lies flat on the ground, so a tilted camera foreshortens it. The
/// [tilted] variant, used by the 3D map view, compensates:
///
/// * the image is larger, so the arrow and beam stay readable at an angle;
/// * the arrow is drawn as two shaded facets (a folded-paper look), which
///   rotates with the arrow and reads as a solid object under tilt;
/// * a soft ground shadow sits under it, which does not rotate, so it always
///   falls toward the bottom of the screen like the other 3D objects.
class LocationPuckImages {
  const LocationPuckImages({
    required this.arrow,
    required this.transparent,
    required this.shadow,
  });

  /// Rotating layer: beam + arrow. Goes in `LocationPuck2D.bearingImage`.
  final Uint8List arrow;

  /// 1x1 transparent PNG. Used for `topImage` so Mapbox does not fall back to
  /// its default blue dot.
  final Uint8List transparent;

  /// Goes in `LocationPuck2D.shadowImage`. Transparent in the flat variant.
  final Uint8List shadow;

  static final Map<String, Future<LocationPuckImages>> _cache = {};
  static Future<Uint8List>? _transparentPixelFuture;

  /// Builds (and caches) the puck images for a device pixel ratio and view.
  static Future<LocationPuckImages> build({
    required double devicePixelRatio,
    bool tilted = false,
    ui.Color color = const ui.Color(0xFF1A73E8),
  }) {
    final key =
        '${devicePixelRatio.toStringAsFixed(2)}_${tilted}_${color.toARGB32()}';
    final existing = _cache[key];
    if (existing != null) return existing;

    final future = _buildUncached(
      devicePixelRatio: devicePixelRatio,
      tilted: tilted,
      color: color,
    );
    _cache[key] = future;
    future.catchError((Object _) {
      _cache.remove(key);
      return LocationPuckImages(
        arrow: Uint8List(0),
        transparent: Uint8List(0),
        shadow: Uint8List(0),
      );
    });
    return future;
  }

  static Future<LocationPuckImages> _buildUncached({
    required double devicePixelRatio,
    required bool tilted,
    required ui.Color color,
  }) async {
    final logicalSize = tilted ? 92.0 : 76.0;
    final size = (logicalSize * devicePixelRatio).round();

    final arrow = await _drawArrow(size: size, color: color, tilted: tilted);
    final transparent = await (_transparentPixelFuture ??=
        _drawTransparentPixel());
    final shadow = tilted ? await _drawShadow(size: size) : transparent;

    return LocationPuckImages(
      arrow: arrow,
      transparent: transparent,
      shadow: shadow,
    );
  }

  static Future<Uint8List> _drawArrow({
    required int size,
    required ui.Color color,
    required bool tilted,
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
    final tip = ui.Offset(c.dx, c.dy - r);
    final right = ui.Offset(c.dx + r * 0.82, c.dy + r * 0.82);
    final notch = ui.Offset(c.dx, c.dy + r * 0.36);
    final left = ui.Offset(c.dx - r * 0.82, c.dy + r * 0.82);

    final arrowPath = ui.Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(notch.dx, notch.dy)
      ..lineTo(left.dx, left.dy)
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

    if (tilted) {
      // Two facets split along the centre line, lit from the upper left.
      final leftFacet = ui.Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(notch.dx, notch.dy)
        ..close();
      final rightFacet = ui.Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(notch.dx, notch.dy)
        ..close();

      canvas.drawPath(
        leftFacet,
        ui.Paint()
          ..color = ui.Color.lerp(color, const ui.Color(0xFFFFFFFF), 0.30)!,
      );
      canvas.drawPath(
        rightFacet,
        ui.Paint()
          ..color = ui.Color.lerp(color, const ui.Color(0xFF000000), 0.22)!,
      );
    }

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
    ui.Image? image;
    try {
      image = await picture.toImage(size, size);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) {
        throw StateError('Failed to encode location puck arrow PNG');
      }
      return bytes.buffer.asUint8List();
    } finally {
      image?.dispose();
      picture.dispose();
    }
  }

  /// Soft ground shadow, nudged toward the bottom of the screen.
  static Future<Uint8List> _drawShadow({required int size}) async {
    final s = size.toDouble();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);

    final centre = ui.Offset(s / 2, s / 2 + s * 0.06);
    canvas.drawOval(
      ui.Rect.fromCenter(center: centre, width: s * 0.36, height: s * 0.26),
      ui.Paint()
        ..color = const ui.Color(0x59000000)
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, s * 0.05),
    );

    final picture = recorder.endRecording();
    ui.Image? image;
    try {
      image = await picture.toImage(size, size);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) {
        throw StateError('Failed to encode location puck shadow PNG');
      }
      return bytes.buffer.asUint8List();
    } finally {
      image?.dispose();
      picture.dispose();
    }
  }

  static Future<Uint8List> _drawTransparentPixel() async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder);
    final picture = recorder.endRecording();
    ui.Image? image;
    try {
      image = await picture.toImage(1, 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) {
        throw StateError('Failed to encode location puck transparent PNG');
      }
      return bytes.buffer.asUint8List();
    } finally {
      image?.dispose();
      picture.dispose();
    }
  }
}
