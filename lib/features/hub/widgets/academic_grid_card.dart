import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

class AcademicGridCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const AcademicGridCard({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      onTap: onTap,
      borderRadius: 16,
      enableBlur: false,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
