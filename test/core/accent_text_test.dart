import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/theme/app_theme.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  // WCAG 1.4.3: 4.5:1 for normal-size text.
  test('dark primary text reads on the dark page and card surfaces', () {
    final scheme = buildAppTheme(
      brightness: Brightness.dark,
      primary: UniMapColors.primaryBlueLight,
      secondary: UniMapColors.accentGold,
      surface: UniMapColors.surfaceDark,
    ).colorScheme;
    for (final surface in [
      UniMapColors.surfaceDark,
      UniMapColors.surfaceDarkCard,
      // A selected option row: primary at 15% over the sheet.
      Color.alphaBlend(
        scheme.primary.withValues(alpha: 0.15),
        UniMapColors.surfaceDarkCard,
      ),
    ]) {
      expect(_contrast(scheme.primaryText, surface), greaterThanOrEqualTo(4.5));
    }
  });

  test('light primary text reads on the light surfaces', () {
    final scheme = buildAppTheme(
      brightness: Brightness.light,
      primary: UniMapColors.primaryBlue,
      secondary: UniMapColors.accentGoldMuted,
      surface: UniMapColors.surfaceLight,
    ).colorScheme;
    for (final surface in [
      UniMapColors.surfaceLight,
      Colors.white,
      Color.alphaBlend(
        scheme.primary.withValues(alpha: 0.15),
        UniMapColors.surfaceLight,
      ),
    ]) {
      expect(_contrast(scheme.primaryText, surface), greaterThanOrEqualTo(4.5));
    }
  });
}
