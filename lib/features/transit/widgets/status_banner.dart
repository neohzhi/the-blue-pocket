import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

class StatusBanner extends StatelessWidget {
  final String text;

  const StatusBanner({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      borderRadius: 14,
      margin: const EdgeInsets.only(bottom: 16),
      enableBlur: false,
      padding: const EdgeInsets.all(12),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          color: scheme.primaryText,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
