import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';

class SectionHeaderLabel extends StatelessWidget {
  final String title;

  const SectionHeaderLabel({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 28, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: scheme.primary,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

class RowDivider extends StatelessWidget {
  const RowDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Divider(
      height: 1,
      indent: 68,
      color: scheme.outlineVariant.withValues(alpha: 0.2),
    );
  }
}

class RowIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;

  const RowIconBadge({super.key, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    // Tint stays the brand hue; the glyph is nudged lighter/darker when the
    // current theme would otherwise leave it under 3:1 contrast.
    final surface = Theme.of(context).brightness == Brightness.dark
        ? UniMapColors.surfaceDarkCard
        : Colors.white;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: accessibleAccent(color, surface)),
    );
  }
}
