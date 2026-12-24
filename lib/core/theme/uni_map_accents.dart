import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';

/// Semantic icon-badge palette. Nine hues of similar saturation and weight so
/// no single colour dominates and each stays tied to one meaning app-wide
/// (e.g. widgets are always [coral], the Student Hub is always [pink]).
///
/// These are *base* colours. `RowIconBadge` passes them through
/// [accessibleAccent], so they are lightened/darkened as needed for the
/// current theme.
abstract final class UniMapAccents {
  static const Color blue = UniMapColors.primaryBlue;
  static const Color teal = Color(0xFF00897B);
  static const Color green = Color(0xFF2E7D32);
  static const Color gold = UniMapColors.accentGoldMuted;
  static const Color coral = Color(0xFFD9541E);
  static const Color violet = Color(0xFF7B4FA3);
  static const Color red = Color(0xFFC62828);
  static const Color pink = Color(0xFFC2185B);
  static const Color slate = Color(0xFF546E7A);
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// Returns [base], or the nearest lightness-adjusted variant (same hue and
/// saturation) whose contrast against its own 15 % tinted badge background on
/// [surface] is at least [minContrast]. WCAG 1.4.11 requires 3:1 for
/// meaningful graphics; the default 3.2 leaves a small safety margin.
Color accessibleAccent(Color base, Color surface, {double minContrast = 3.2}) {
  final tint = Color.alphaBlend(base.withValues(alpha: 0.15), surface);
  if (_contrast(base, tint) >= minContrast) return base;

  final hsl = HSLColor.fromColor(base);
  final lighten = surface.computeLuminance() < 0.5;
  var lightness = hsl.lightness;
  for (var i = 0; i < 40; i++) {
    lightness = (lighten ? lightness + 0.025 : lightness - 0.025)
        .clamp(0.0, 1.0)
        .toDouble();
    final candidate = hsl.withLightness(lightness).toColor();
    if (_contrast(candidate, tint) >= minContrast) return candidate;
  }
  return base;
}
