import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class SwapDirectionButton extends ConsumerStatefulWidget {
  final RouteDefinition route;
  final VoidCallback onTap;

  const SwapDirectionButton({
    super.key,
    required this.route,
    required this.onTap,
  });

  @override
  ConsumerState<SwapDirectionButton> createState() =>
      _SwapDirectionButtonState();
}

class _SwapDirectionButtonState extends ConsumerState<SwapDirectionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;

  @override
  void initState() {
    super.initState();

    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
      upperBound: double.infinity,
    );
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  void _handleTap() {
    widget.onTap();
    _spinOnce();
  }

  void _spinOnce() {
    final baseTurn = _spinController.isAnimating
        ? _spinController.value.floorToDouble() + 1.0
        : _spinController.value.floorToDouble();

    final nextTurn = baseTurn + 1.0;

    _spinController.animateTo(nextTurn, curve: Curves.easeInOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = ref.watch(translationProvider);

    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      enableBlur: false,
      onTap: _handleTap,
      semanticLabel: t('transit_swap_direction'),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          RotationTransition(
            turns: _spinController,
            child: Icon(
              Icons.swap_horiz_rounded,
              color: scheme.onSurfaceVariant,
              size: 18,
            ),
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
