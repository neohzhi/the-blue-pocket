import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

class AcademicGridCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const AcademicGridCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      onTap: onTap,
      borderRadius: 18,
      enableBlur: false,
      padding: const EdgeInsets.all(12),
      // Content is top-aligned so the title always starts at the same
      // y-offset (directly below the icon row) regardless of how many lines
      // the sibling card's subtitle wraps to. Extra height from a taller
      // sibling becomes empty space at the bottom instead of pushing the
      // title down.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      UniMapColors.primaryBlue.withValues(alpha: 0.18),
                      UniMapColors.accentGold.withValues(alpha: 0.15),
                    ],
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: scheme.primary, size: 19),
              ),
              Icon(Icons.open_in_new, size: 15, color: scheme.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
