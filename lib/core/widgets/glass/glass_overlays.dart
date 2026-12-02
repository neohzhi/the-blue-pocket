import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_shadows.dart';

/// Shows a glass modal bottom sheet. The card extends to the bottom of the
/// screen, so content is wrapped in `SafeArea(top: false)` here; callers must
/// not add their own.
/// [onHeightChanged] reports the whole card's rendered height (e.g. to keep a
/// map pin clear of the sheet).
Future<T?> showGlassModalBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  double maxHeightRatio = 0.85,
  ValueChanged<double>? onHeightChanged,
  Color? barrierColor,
  AnimationStyle? sheetAnimationStyle,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final screenHeight = MediaQuery.of(context).size.height;

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: barrierColor ?? Colors.black.withValues(alpha: 0.45),
    sheetAnimationStyle: sheetAnimationStyle,
    constraints: BoxConstraints(maxHeight: screenHeight * maxHeightRatio),
    builder: (ctx) {
      final card = Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(28),
            bottom: Radius.circular(28),
          ),
          boxShadow: glassDiffuseShadows(ctx, opacityMultiplier: 1.5),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(28),
            bottom: Radius.circular(28),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: isDark
                  ? UniMapColors.surfaceDarkCard.withValues(alpha: 0.94)
                  : Colors.white.withValues(alpha: 0.94),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
                bottom: Radius.circular(28),
              ),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.15)
                    : Colors.white.withValues(alpha: 0.60),
                width: 1.2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.25)
                        : Colors.black.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 6),
                Flexible(child: SafeArea(top: false, child: builder(ctx))),
              ],
            ),
          ),
        ),
      );

      if (onHeightChanged == null) return card;

      return SizeReporter(
        onSizeChanged: (size) => onHeightChanged(size.height),
        child: card,
      );
    },
  );
}

Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: GlassCard(
          borderRadius: 24,
          enableBlur: false,
          padding: EdgeInsets.zero,
          child: builder(ctx),
        ),
      );
    },
  );
}