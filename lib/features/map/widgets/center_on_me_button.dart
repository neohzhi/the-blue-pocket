import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/l10n/locale_provider.dart';

class CenterOnMeButton extends ConsumerStatefulWidget {
  final ValueListenable<bool> isLocating;
  final VoidCallback onPressed;

  const CenterOnMeButton({
    super.key,
    required this.isLocating,
    required this.onPressed,
  });

  @override
  ConsumerState<CenterOnMeButton> createState() => _CenterOnMeButtonState();
}

class _CenterOnMeButtonState extends ConsumerState<CenterOnMeButton>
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
    widget.onPressed();
    _spinOnce();
  }

  // Always animate to the next full rotation.
  void _spinOnce() {
    final baseTurn = _spinController.isAnimating
        ? _spinController.value.floorToDouble() + 1.0
        : _spinController.value.floorToDouble();

    final nextTurn = baseTurn + 1.0;

    _spinController.animateTo(nextTurn, curve: Curves.easeInOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);

    return ValueListenableBuilder<bool>(
      valueListenable: widget.isLocating,
      builder: (context, isLocating, _) {
        return FloatingActionButton(
          onPressed: isLocating ? null : _handleTap,
          tooltip: t('map_center_on_me'),
          child: isLocating
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              : RotationTransition(
                  turns: _spinController,
                  child: const Icon(Icons.my_location),
                ),
        );
      },
    );
  }
}
