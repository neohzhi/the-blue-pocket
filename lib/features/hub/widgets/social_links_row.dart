import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/hub/hub_links.dart';

/// Row of round social-network buttons.
class SocialLinksRow extends StatelessWidget {
  final List<SocialLink> links;
  final void Function(SocialLink link) onOpen;

  const SocialLinksRow({super.key, required this.links, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final link in links)
          Tooltip(
            message: link.name,
            excludeFromSemantics: true,
            child: GlassCard(
              borderRadius: 24,
              enableBlur: false,
              padding: EdgeInsets.zero,
              semanticLabel: link.name,
              onTap: () => onOpen(link),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: link.brandColor.withValues(alpha: 0.12),
                ),
                alignment: Alignment.center,
                child: link.customGlyph == SocialGlyph.instagram
                    ? CustomPaint(
                        size: const Size.square(22),
                        painter: _InstagramGlyphPainter(link.displayIconColor),
                      )
                    : Icon(link.icon, color: link.displayIconColor, size: 24),
              ),
            ),
          ),
      ],
    );
  }
}

/// Lightweight monochrome Instagram glyph replacing the 666 KB traced SVG.
class _InstagramGlyphPainter extends CustomPainter {
  final Color color;

  const _InstagramGlyphPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final strokeWidth = s * 0.09;
    final inset = strokeWidth / 2;
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset, inset, s - strokeWidth, s - strokeWidth),
      Radius.circular(s * 0.27),
    );
    canvas.drawRRect(body, strokePaint);
    canvas.drawCircle(Offset(s / 2, s / 2), s * 0.21, strokePaint);
    canvas.drawCircle(
      Offset(s * 0.74, s * 0.26),
      s * 0.06,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_InstagramGlyphPainter oldDelegate) =>
      oldDelegate.color != color;
}
