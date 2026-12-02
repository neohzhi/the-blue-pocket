import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/features/map/locate_mode.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// The "locate me" button. One tap cycles: centre on me -> follow my heading
/// -> back to centred. The label always names what the next tap does, and the
/// icon changes shape (not just colour) with the state.
class CenterOnMeButton extends ConsumerStatefulWidget {
  final ValueListenable<bool> isLocating;
  final ValueListenable<LocateMode> mode;
  final VoidCallback onPressed;

  const CenterOnMeButton({
    super.key,
    required this.isLocating,
    required this.mode,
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
    // The spin belongs to the "find me" step only, and is skipped when the
    // system asks for less motion.
    if (widget.mode.value == LocateMode.idle &&
        !prefersReducedMotion(context)) {
      _spinOnce();
    }
    widget.onPressed();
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
    final scheme = Theme.of(context).colorScheme;
    final reducedMotion = prefersReducedMotion(context);

    return ValueListenableBuilder<bool>(
      valueListenable: widget.isLocating,
      builder: (context, isLocating, _) {
        return ValueListenableBuilder<LocateMode>(
          valueListenable: widget.mode,
          builder: (context, mode, _) {
            final following = mode == LocateMode.following;

            // What the next tap does.
            final String label = switch (mode) {
              LocateMode.idle => t('map_center_on_me'),
              LocateMode.centered =>
                reducedMotion
                    ? t('map_follow_location')
                    : t('map_follow_heading'),
              LocateMode.following => t('map_stop_following'),
            };

            final IconData icon = switch (mode) {
              LocateMode.idle => Icons.location_searching,
              LocateMode.centered => Icons.my_location,
              LocateMode.following => Icons.navigation_rounded,
            };

            return FloatingActionButton(
              onPressed: isLocating ? null : _handleTap,
              tooltip: label,
              backgroundColor: following ? scheme.primary : null,
              foregroundColor: following ? scheme.onPrimary : null,
              child: isLocating
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        semanticsLabel: t('map_center_on_me'),
                      ),
                    )
                  : RotationTransition(
                      turns: _spinController,
                      child: Icon(icon),
                    ),
            );
          },
        );
      },
    );
  }
}
