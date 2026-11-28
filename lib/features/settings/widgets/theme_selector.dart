import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/theme_provider.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class ThemeSelector extends ConsumerWidget {
  const ThemeSelector({super.key});

  static const TextStyle _labelStyle = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
  );

  // Segment padding (4 + 4), icon (16) and icon-to-label gap (8).
  static const double _segmentChrome = 8 + 16 + 8;

  /// Whether every label still fits beside its icon at the current font size.
  /// When it does not, the icons are dropped so the text stays readable.
  static bool _iconsFit(
    BuildContext context,
    List<String> labels,
    double totalWidth,
  ) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final segmentWidth = totalWidth / labels.length;

    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: _labelStyle),
        maxLines: 1,
        textDirection: direction,
        textScaler: scaler,
      )..layout();
      final needed = painter.width + _segmentChrome;
      painter.dispose();

      if (needed > segmentWidth) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;
    final selectedMode = ref.watch(themeProvider);

    final options = [
      (ThemeMode.system, Icons.brightness_auto_outlined, t('theme_system')),
      (ThemeMode.light, Icons.light_mode_outlined, t('theme_light')),
      (ThemeMode.dark, Icons.dark_mode_outlined, t('theme_dark')),
    ];

    return GlassCard(
      borderRadius: 18,
      enableBlur: false,
      padding: const EdgeInsets.all(4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showIcons = _iconsFit(context, [
            for (final o in options) o.$3,
          ], constraints.maxWidth);

          return SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              segments: [
                for (final (mode, icon, label) in options)
                  ButtonSegment<ThemeMode>(
                    value: mode,
                    icon: showIcons ? Icon(icon, size: 16) : null,
                    label: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _labelStyle,
                    ),
                  ),
              ],
              selected: {selectedMode},
              onSelectionChanged: (selection) => ref
                  .read(themeProvider.notifier)
                  .setThemeMode(selection.first),
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 4,
                ),
                side: BorderSide.none,
                backgroundColor: Colors.transparent,
                selectedBackgroundColor: scheme.primary.withValues(alpha: 0.20),
                selectedForegroundColor: scheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
