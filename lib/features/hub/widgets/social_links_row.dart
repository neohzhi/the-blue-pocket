import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
                child: link.svgAsset != null
                    ? SvgPicture.asset(
                        link.svgAsset!,
                        width: 22,
                        height: 22,
                        colorFilter: ColorFilter.mode(
                          link.displayIconColor,
                          BlendMode.srcIn,
                        ),
                      )
                    : Icon(link.icon, color: link.displayIconColor, size: 24),
              ),
            ),
          ),
      ],
    );
  }
}
