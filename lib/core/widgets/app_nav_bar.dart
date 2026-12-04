import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

class AppNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const AppNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

/// Floating glass bottom navigation bar.
///
/// Labels follow the user's font size, up to [maxLabelScale]. If they do not
/// all fit their tab at that size (large font or a long translation) the bar
/// finds the largest scale between normal size and that cap at which they do,
/// so the labels honour the font setting as far as the screen allows. If they
/// do not fit even at normal size it switches to icon-only. Each tab keeps a
/// tooltip and a screen-reader label either way, so nothing is lost and every
/// tab keeps its full-height tap target.
class AppNavBar extends StatelessWidget {
  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  /// Whether to blur what is behind the bar. Turn it off over a live map: the
  /// map is a platform view that repaints every frame while the camera moves,
  /// so the blur would be recomputed every frame. The bar is drawn nearly
  /// opaque instead.
  final bool blurBackdrop;

  const AppNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelected,
    this.blurBackdrop = true,
  });

  /// Largest text scale applied to the labels. Beyond this the bar would
  /// outgrow its tab width long before it helped anyone.
  static const double maxLabelScale = 1.3;

  /// Smallest label scale cap. If labels do not fit even here (normal size),
  /// the bar goes icon-only.
  static const double _minLabelScale = 1.0;

  /// Binary-search steps between [_minLabelScale] and [maxLabelScale]; 6 gives
  /// a resolution finer than 0.005.
  static const int _fitSearchSteps = 6;

  static const double baseHeight = 62;

  static const double _labelFontSize = 11.5;

  /// Total breathing room kept around a label inside its tab (both sides).
  /// Kept small: 12 pushed 360dp phones to icon-only at normal font size.
  static const double _labelSidePadding = 6;

  // Bold is the widest weight the labels use, so it decides the fit.
  static const TextStyle _fitStyle = TextStyle(
    fontSize: _labelFontSize,
    fontWeight: FontWeight.w700,
  );

  /// The largest label scale cap at which every label fits its tab, between
  /// normal size and [maxLabelScale], or null when the labels do not fit even
  /// at normal size (the bar then shows icons only). Exposed for tests.
  static double? labelScaleCap(
    BuildContext context,
    List<String> labels,
    double tabWidth,
  ) {
    final userScaler = MediaQuery.textScalerOf(context);

    bool fitsAt(double cap) {
      final scaler = userScaler.clamp(maxScaleFactor: cap);
      for (final label in labels) {
        final width = measureTextWidth(
          context,
          label,
          _fitStyle,
          scaler: scaler,
        );
        if (width + _labelSidePadding > tabWidth) return false;
      }
      return true;
    }

    if (fitsAt(maxLabelScale)) return maxLabelScale;
    if (!fitsAt(_minLabelScale)) return null;

    // Text width grows monotonically with scale, so binary search is safe
    // (and also correct for Android 14+ non-linear font scaling).
    var low = _minLabelScale; // fits
    var high = maxLabelScale; // does not fit
    for (var i = 0; i < _fitSearchSteps; i++) {
      final mid = (low + high) / 2;
      if (fitsAt(mid)) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return low;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: GlassCard(
          borderRadius: 28,
          padding: const EdgeInsets.all(4),
          enableBlur: blurBackdrop,
          fillColor: isDark
              ? UniMapColors.surfaceDarkCard.withValues(
                  alpha: blurBackdrop ? 0.78 : 0.94,
                )
              : Colors.white.withValues(alpha: blurBackdrop ? 0.82 : 0.94),
          blur: 24,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tabWidth = constraints.maxWidth / items.length;
              final cap = labelScaleCap(context, [
                for (final item in items) item.label,
              ], tabWidth);
              final showLabels = cap != null;

              // Grow the bar by exactly the extra height the scaled label
              // needs, so a larger label never overflows its tab.
              final extraHeight = cap == null
                  ? 0.0
                  : math.max(
                      0.0,
                      measureLineHeight(
                            context,
                            _fitStyle,
                            scaler: MediaQuery.textScalerOf(context)
                                .clamp(maxScaleFactor: cap),
                          ) -
                          measureLineHeight(
                            context,
                            _fitStyle,
                            scaler: TextScaler.noScaling,
                          ),
                    );
              final height = baseHeight + extraHeight;

              return SizedBox(
                height: height,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: cap ?? maxLabelScale,
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      navigationBarTheme: NavigationBarThemeData(
                        backgroundColor: Colors.transparent,
                        indicatorColor: scheme.primary.withValues(
                          alpha: isDark ? 0.22 : 0.12,
                        ),
                        elevation: 0,
                        labelTextStyle: WidgetStateProperty.resolveWith((
                          states,
                        ) {
                          final isSelected = states.contains(
                            WidgetState.selected,
                          );

                          return TextStyle(
                            fontSize: _labelFontSize,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? scheme.primary
                                : scheme.onSurfaceVariant.withValues(
                                    alpha: 0.8,
                                  ),
                          );
                        }),
                      ),
                    ),
                    child: NavigationBar(
                      height: height,
                      selectedIndex: currentIndex,
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      onDestinationSelected: onSelected,
                      labelBehavior: showLabels
                          ? NavigationDestinationLabelBehavior.alwaysShow
                          : NavigationDestinationLabelBehavior.alwaysHide,
                      indicatorShape: const StadiumBorder(),
                      overlayColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.pressed)) {
                          return scheme.primary.withValues(alpha: 0.16);
                        }

                        if (states.contains(WidgetState.hovered)) {
                          return scheme.primary.withValues(alpha: 0.08);
                        }

                        return null;
                      }),
                      destinations: [
                        for (final item in items)
                          NavigationDestination(
                            tooltip: item.label,
                            icon: _icon(item, item.icon, showLabels),
                            selectedIcon: _icon(
                              item,
                              item.selectedIcon,
                              showLabels,
                              color: scheme.primary,
                            ),
                            label: item.label,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// With the visible label gone, the icon carries the screen-reader name.
  Widget _icon(
    AppNavItem item,
    IconData data,
    bool showLabels, {
    Color? color,
  }) {
    final icon = Icon(data, color: color);
    return showLabels ? icon : Semantics(label: item.label, child: icon);
  }
}
