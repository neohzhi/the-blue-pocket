import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class SwapDirectionButton extends ConsumerWidget {
  final RouteDefinition route;
  final VoidCallback onTap;

  const SwapDirectionButton({
    super.key,
    required this.route,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final t = ref.watch(translationProvider);

    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      enableBlur: false,
      onTap: onTap,
      semanticLabel: t('transit_swap_direction'),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.swap_horiz_rounded,
            color: scheme.onSurfaceVariant,
            size: 18,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              t('transit_swap_direction'),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
