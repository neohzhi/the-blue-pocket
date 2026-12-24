import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';

class GlassBackdrop extends StatelessWidget {
  final Widget child;

  const GlassBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? UniMapColors.surfaceDark : UniMapColors.surfaceLight,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            left: -80,
            width: 380,
            height: 380,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    UniMapColors.primaryBlue.withValues(
                      alpha: isDark ? 0.28 : 0.14,
                    ),
                    UniMapColors.slateTeal.withValues(
                      alpha: isDark ? 0.12 : 0.05,
                    ),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            top: -60,
            right: -100,
            width: 320,
            height: 320,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    UniMapColors.accentGold.withValues(
                      alpha: isDark ? 0.12 : 0.09,
                    ),
                    UniMapColors.accentGoldMuted.withValues(
                      alpha: isDark ? 0.05 : 0.03,
                    ),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.6, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            right: -60,
            width: 360,
            height: 360,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    UniMapColors.primaryNavy.withValues(
                      alpha: isDark ? 0.20 : 0.08,
                    ),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
