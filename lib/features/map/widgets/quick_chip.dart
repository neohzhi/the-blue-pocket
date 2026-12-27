import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class QuickChip extends ConsumerWidget {
  final String labelKey;
  final IconData icon;
  final ValueChanged<String> onTap;

  const QuickChip({
    super.key,
    required this.labelKey,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final t = ref.watch(translationProvider);
    final localizedLabel = t(labelKey);

    return GlassCard(
      borderRadius: 20,
      enableBlur: false,
      showShadow: false,
      padding: EdgeInsets.zero,
      semanticLabel: localizedLabel,
      onTap: () => onTap(labelKey),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: scheme.primary),
                const SizedBox(width: 6),
                Text(
                  localizedLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
