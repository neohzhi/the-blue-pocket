import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

const double kSettingsRowHeight = 57.0;

class SectionHeaderLabel extends StatelessWidget {
  final String title;

  const SectionHeaderLabel({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 28, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: scheme.primaryText,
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

class SettingsSection extends StatelessWidget {
  final String title;
  final Widget child;

  const SettingsSection({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeaderLabel(title: title),
        child,
      ],
    );
  }
}

class GroupedCard extends StatelessWidget {
  final Widget child;

  const GroupedCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassCard(
        borderRadius: 20,
        enableBlur: false,
        padding: EdgeInsets.zero,
        child: child,
      ),
    );
  }
}
