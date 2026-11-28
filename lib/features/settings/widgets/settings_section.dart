import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';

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
