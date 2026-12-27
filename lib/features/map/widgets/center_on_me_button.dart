import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/map/locate_mode.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// The "locate me" button. One tap cycles: centre on me -> follow my heading
/// -> back to centred. The label always names what the next tap does, and the
/// icon changes shape (not just colour) with the state.
class CenterOnMeButton extends ConsumerWidget {
  final ValueListenable<bool> isLocating;
  final ValueListenable<LocateMode> mode;
  final VoidCallback onPressed;

  /// Width and height of the button. The map positions its compass above this.
  static const double size = 52;

  const CenterOnMeButton({
    super.key,
    required this.isLocating,
    required this.mode,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;
    final reducedMotion = prefersReducedMotion(context);

    return ValueListenableBuilder<bool>(
      valueListenable: isLocating,
      builder: (context, locating, _) {
        return ValueListenableBuilder<LocateMode>(
          valueListenable: mode,
          builder: (context, currentMode, _) {
            final following = currentMode == LocateMode.following;

            // What the next tap does.
            final String label = switch (currentMode) {
              LocateMode.idle => t('map_center_on_me'),
              LocateMode.centered =>
                reducedMotion
                    ? t('map_follow_location')
                    : t('map_follow_heading'),
              LocateMode.following => t('map_stop_following'),
            };

            final IconData icon = switch (currentMode) {
              LocateMode.idle => Icons.location_searching_rounded,
              LocateMode.centered => Icons.my_location_rounded,
              LocateMode.following => Icons.navigation_rounded,
            };

            return Tooltip(
              message: label,
              excludeFromSemantics: true,
              child: GlassCard(
                borderRadius: 28,
                enableBlur: false,
                padding: EdgeInsets.zero,
                fillColor: following ? scheme.primary : null,
                semanticLabel: label,
                enabled: !locating,
                onTap: onPressed,
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Center(
                    child: locating
                        ? ExcludeSemantics(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: following
                                    ? scheme.onPrimary
                                    : scheme.primary,
                              ),
                            ),
                          )
                        : Icon(
                            icon,
                            color: following
                                ? scheme.onPrimary
                                : scheme.onSurface,
                          ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
