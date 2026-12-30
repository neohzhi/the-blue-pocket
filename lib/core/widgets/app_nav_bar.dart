import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

class AppNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String? tooltip;

  const AppNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.tooltip,
  });
}

/// Floating glass bottom navigation bar built on Material 3 [NavigationBar].
///
/// Labels always remain visible on a single ellipsized line across narrow
/// widths, long translations (such as Tamil), bold text, RTL layouts, and large
/// system text scales. Rather than disabling text scaling app-wide, label
/// scaling is locally bounded between [minLabelScale] and [maxLabelScale] using
/// real text measurement, and the bar height expands dynamically to fit the
/// tallest rendered label line box (including CJK/Tamil glyph metrics). Each
/// destination retains its full-label tooltip and non-duplicated screen-reader
/// semantics.
class AppNavBar extends StatefulWidget {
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
  }) : assert(items.length >= 2),
       assert(0 <= currentIndex && currentIndex < items.length);

  /// Floor for adaptive label scale stepping so labels never shrink below
  /// normal readable size (unless the user's own system scale is below 1.0x).
  static const double minLabelScale = 1.0;

  /// Largest text scale applied to nav-bar labels, matching Material 3's
  /// NavigationBar hierarchy cap.
  static const double maxLabelScale = 1.3;

  static const double baseHeight = 62;

  /// Default padding kept around each label so adjacent tabs maintain a
  /// horizontal gutter on narrow 320dp screens.
  static const EdgeInsets defaultLabelPadding = EdgeInsets.fromLTRB(3, 4, 3, 0);

  static const double _labelFontSize = 11.5;
  static const double _indicatorHeight = 32.0;
  static const double _verticalClearance = 12.0;

  /// Binary-search steps between [minLabelScale] and [maxLabelScale]; 6 gives
  /// a resolution finer than 0.005.
  static const int _fitSearchSteps = 6;

  /// Computes the largest label scale cap in `[minLabelScale, maxLabelScale]`
  /// at which every string in [labels] fits on one line within [maxLabelWidth].
  ///
  /// Returns [minLabelScale] when even normal size exceeds [maxLabelWidth] so
  /// labels stay visible and ellipsize cleanly on one line rather than hiding.
  static double computeLabelScaleCap({
    required BuildContext context,
    required List<String> labels,
    required double maxLabelWidth,
    required TextStyle style,
  }) {
    if (labels.isEmpty || !maxLabelWidth.isFinite) return maxLabelScale;
    if (maxLabelWidth <= 0) return minLabelScale;

    final userScaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);

    bool fitsAt(double cap) {
      final scaler = userScaler.clamp(maxScaleFactor: cap);
      for (final label in labels) {
        final painter = TextPainter(
          text: TextSpan(text: label, style: style),
          maxLines: 1,
          textDirection: direction,
          textScaler: scaler,
          locale: locale,
        )..layout(maxWidth: double.infinity);
        final width = painter.width.ceilToDouble();
        painter.dispose();
        if (width > maxLabelWidth) return false;
      }
      return true;
    }

    if (fitsAt(maxLabelScale)) return maxLabelScale;
    if (!fitsAt(minLabelScale)) return minLabelScale;

    // Text width grows monotonically with scale, so binary search is safe
    // (and also correct for Android 14+ non-linear font scaling).
    var low = minLabelScale;
    var high = maxLabelScale;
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
  State<AppNavBar> createState() => _AppNavBarState();
}

class _AppNavBarState extends State<AppNavBar> {
  double? _cachedMaxLabelWidth;
  List<String>? _cachedLabels;
  TextScaler? _cachedScaler;
  bool? _cachedBoldText;
  TextDirection? _cachedDirection;
  Locale? _cachedLocale;
  TextStyle? _cachedStyle;
  EdgeInsets? _cachedLabelPadding;
  double? _cachedBaseHeight;

  double _cachedCap = AppNavBar.maxLabelScale;
  double _cachedHeight = AppNavBar.baseHeight;

  TextStyle _resolveFitStyle(BuildContext context) {
    final theme = Theme.of(context);
    final navTheme = NavigationBarTheme.of(context);
    final selectedStyle =
        navTheme.labelTextStyle?.resolve(const {WidgetState.selected}) ??
        const TextStyle(
          fontSize: AppNavBar._labelFontSize,
          fontWeight: FontWeight.w700,
        );
    final baseStyle =
        theme.textTheme.bodyMedium ?? DefaultTextStyle.of(context).style;
    var resolved = baseStyle.merge(selectedStyle);
    if (MediaQuery.boldTextOf(context)) {
      resolved = resolved.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    return resolved;
  }

  double _measureMaxLineHeight({
    required List<String> labels,
    required TextStyle style,
    required TextScaler scaler,
    required TextDirection direction,
    required Locale? locale,
  }) {
    var maxHeight = 0.0;
    for (final sample in <String>[...labels, 'Ag\u6C49']) {
      final painter = TextPainter(
        text: TextSpan(text: sample, style: style),
        maxLines: 1,
        textDirection: direction,
        textScaler: scaler,
        locale: locale,
      )..layout(maxWidth: double.infinity);
      if (painter.height > maxHeight) {
        maxHeight = painter.height;
      }
      painter.dispose();
    }
    return maxHeight;
  }

  (double cap, double height, EdgeInsets labelPadding) _measureLayout(
    BuildContext context,
    double tabWidth,
  ) {
    final navTheme = NavigationBarTheme.of(context);
    final direction = Directionality.of(context);
    final labelPadding =
        (navTheme.labelPadding ?? AppNavBar.defaultLabelPadding).resolve(
          direction,
        );
    final maxLabelWidth = math.max(0.0, tabWidth - labelPadding.horizontal);
    final labels = <String>[for (final item in widget.items) item.label];
    final scaler = MediaQuery.textScalerOf(context);
    final boldText = MediaQuery.boldTextOf(context);
    final locale = Localizations.maybeLocaleOf(context);
    final fitStyle = _resolveFitStyle(context);
    final baseHeight = math.max(
      kMinInteractiveDimension,
      navTheme.height ?? AppNavBar.baseHeight,
    );

    if (_cachedMaxLabelWidth == maxLabelWidth &&
        listEquals(_cachedLabels, labels) &&
        _cachedScaler == scaler &&
        _cachedBoldText == boldText &&
        _cachedDirection == direction &&
        _cachedLocale == locale &&
        _cachedStyle == fitStyle &&
        _cachedLabelPadding == labelPadding &&
        _cachedBaseHeight == baseHeight) {
      return (_cachedCap, _cachedHeight, labelPadding);
    }

    final cap = AppNavBar.computeLabelScaleCap(
      context: context,
      labels: labels,
      maxLabelWidth: maxLabelWidth,
      style: fitStyle,
    );
    final effectiveScaler = scaler.clamp(maxScaleFactor: cap);
    final lineHeight = _measureMaxLineHeight(
      labels: labels,
      style: fitStyle,
      scaler: effectiveScaler,
      direction: direction,
      locale: locale,
    );
    final requiredHeight =
        AppNavBar._indicatorHeight +
        labelPadding.vertical +
        lineHeight +
        AppNavBar._verticalClearance;
    final height = math.max(baseHeight, requiredHeight.ceilToDouble());

    _cachedMaxLabelWidth = maxLabelWidth;
    _cachedLabels = labels;
    _cachedScaler = scaler;
    _cachedBoldText = boldText;
    _cachedDirection = direction;
    _cachedLocale = locale;
    _cachedStyle = fitStyle;
    _cachedLabelPadding = labelPadding;
    _cachedBaseHeight = baseHeight;
    _cachedCap = cap;
    _cachedHeight = height;

    return (cap, height, labelPadding);
  }

  NavigationBarThemeData _effectiveNavBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final navTheme = NavigationBarTheme.of(context);

    return navTheme.copyWith(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor:
          navTheme.indicatorColor ??
          scheme.primary.withValues(alpha: isDark ? 0.22 : 0.12),
      indicatorShape: navTheme.indicatorShape ?? const StadiumBorder(),
      iconTheme:
          navTheme.iconTheme ??
          WidgetStateProperty.resolveWith((states) {
            final isSelected = states.contains(WidgetState.selected);
            return IconThemeData(
              size: 24,
              color: isSelected ? scheme.primaryText : scheme.onSurfaceVariant,
            );
          }),
      labelTextStyle:
          navTheme.labelTextStyle ??
          WidgetStateProperty.resolveWith((states) {
            final isSelected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: AppNavBar._labelFontSize,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? scheme.primaryText : scheme.onSurfaceVariant,
            );
          }),
      overlayColor:
          navTheme.overlayColor ??
          WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return scheme.primary.withValues(alpha: 0.16);
            }
            if (states.contains(WidgetState.hovered)) {
              return scheme.primary.withValues(alpha: 0.08);
            }
            return null;
          }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final media = MediaQuery.of(context);
    // Keep the floating bar clear of the bottom gesture bar when a soft
    // keyboard consumes MediaQuery.padding.bottom (e.g. under RootShell's
    // resizeToAvoidBottomInset: false).
    final maintainBottomViewPadding =
        media.viewInsets.bottom > 0 &&
        media.viewPadding.bottom > media.padding.bottom;

    return SafeArea(
      top: false,
      maintainBottomViewPadding: maintainBottomViewPadding,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: GlassCard(
          borderRadius: 28,
          padding: const EdgeInsets.all(4),
          enableBlur: widget.blurBackdrop,
          fillColor: isDark
              ? UniMapColors.surfaceDarkCard.withValues(
                  alpha: widget.blurBackdrop ? 0.78 : 0.94,
                )
              : Colors.white.withValues(
                  alpha: widget.blurBackdrop ? 0.82 : 0.94,
                ),
          blur: 12,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tabWidth = constraints.maxWidth / widget.items.length;
              final (cap, height, labelPadding) = _measureLayout(
                context,
                tabWidth,
              );
              final effectiveTheme = _effectiveNavBarTheme(context);

              return SizedBox(
                height: height,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: cap,
                  child: NavigationBarTheme(
                    data: effectiveTheme,
                    child: NavigationBar(
                      height: height,
                      labelPadding: labelPadding,
                      selectedIndex: widget.currentIndex,
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      elevation: 0,
                      onDestinationSelected: widget.onSelected,
                      labelBehavior:
                          NavigationDestinationLabelBehavior.alwaysShow,
                      indicatorColor: effectiveTheme.indicatorColor,
                      indicatorShape: effectiveTheme.indicatorShape,
                      overlayColor: effectiveTheme.overlayColor,
                      destinations: [
                        for (final item in widget.items)
                          DefaultTextStyle.merge(
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            child: NavigationDestination(
                              tooltip: item.tooltip ?? item.label,
                              icon: Icon(item.icon),
                              selectedIcon: Icon(item.selectedIcon),
                              label: item.label,
                            ),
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
}
