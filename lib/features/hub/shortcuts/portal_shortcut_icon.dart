import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/shortcuts/portal_shortcut_service.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Edge length of the rendered icon. 288 px is crisp at 3x for a ~56 dp launcher icon.
const int kPortalShortcutIconSize = 288;

/// Draws the shortcut icon: the app's navy-to-blue gradient with the link's own
/// Material glyph in white.
///
/// The picture is deliberately our own artwork, never a portal's or the university's
/// logo, so a shortcut can't be mistaken for an official UniMAP app. The glyph sits
/// inside the central 42%, comfortably within the 66% safe zone every launcher mask
/// keeps visible.
Future<Uint8List> renderPortalShortcutIcon(
  IconData icon, {
  int size = kPortalShortcutIconSize,
}) async {
  final px = size.toDouble();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final bounds = Rect.fromLTWH(0, 0, px, px);

  canvas.drawRect(
    bounds,
    Paint()
      ..shader = ui.Gradient.linear(bounds.topLeft, bounds.bottomRight, const [
        UniMapColors.primaryNavy,
        UniMapColors.primaryBlueLight,
      ]),
  );

  final glyph = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: px * 0.42,
        height: 1.0,
        leadingDistribution: TextLeadingDistribution.even,
        color: Colors.white,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  glyph.paint(canvas, Offset((px - glyph.width) / 2, (px - glyph.height) / 2));
  glyph.dispose();

  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(size, size);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Icon PNG encoding returned null');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}

/// Icons depend only on the link, not the language, so each is rendered once.
final Map<String, Uint8List> _iconCache = {};

/// Builds everything the native side needs for [link] in the current language.
Future<PortalShortcutSpec> buildPortalShortcutSpec(
  PortalLink link,
  Translate t,
) async {
  final icon = _iconCache[link.id] ??= await renderPortalShortcutIcon(
    link.icon,
  );
  final title = t(link.titleKey);

  return PortalShortcutSpec(
    id: link.id,
    label: title,
    longLabel: title,
    url: link.url,
    iconPng: icon,
  );
}
