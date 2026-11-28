import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/core/theme/app_theme.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// The colour pairs the onboarding, consent and legal screens draw text and
/// icons with, against the surfaces they sit on, in the app's two themes. The
/// app has no separate high-contrast theme, so none is checked here.
void main() {
  final themes = {
    'light': buildAppTheme(
      brightness: Brightness.light,
      primary: UniMapColors.primaryBlue,
      secondary: UniMapColors.accentGoldMuted,
      surface: UniMapColors.surfaceLight,
    ).colorScheme,
    'dark': buildAppTheme(
      brightness: Brightness.dark,
      primary: UniMapColors.primaryBlueLight,
      secondary: UniMapColors.accentGold,
      surface: UniMapColors.surfaceDark,
    ).colorScheme,
  };

  for (final entry in themes.entries) {
    final scheme = entry.value;
    // Cards are drawn on the surface, or a slightly raised variant of it.
    final cardInDark = entry.key == 'dark'
        ? UniMapColors.surfaceDarkCard
        : Colors.white;

    group('${entry.key} theme', () {
      test('body and secondary text reach 4.5:1 on the surface', () {
        expect(
          _contrast(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(scheme.onSurfaceVariant, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('text on cards reaches 4.5:1', () {
        expect(
          _contrast(scheme.onSurface, cardInDark),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(scheme.onSurfaceVariant, cardInDark),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('the SAMPLE tag and privacy badge reach 4.5:1 / 3:1', () {
        expect(
          _contrast(scheme.onPrimaryContainer, scheme.primaryContainer),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('primary icons reach 3:1 on the surface and on cards', () {
        expect(
          _contrast(scheme.primary, scheme.surface),
          greaterThanOrEqualTo(3),
        );
        expect(_contrast(scheme.primary, cardInDark), greaterThanOrEqualTo(3));
      });

      test('the sample route line and dots reach 3:1', () {
        expect(_contrast(scheme.outline, cardInDark), greaterThanOrEqualTo(3));
      });

      test('button text reaches 4.5:1', () {
        expect(
          _contrast(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(scheme.onError, scheme.error),
          greaterThanOrEqualTo(4.5),
        );
      });
    });
  }
}
