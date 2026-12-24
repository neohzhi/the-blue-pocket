import 'package:material_ui/material_ui.dart';

List<BoxShadow> glassDiffuseShadows(
  BuildContext context, {
  double opacityMultiplier = 1.0,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final baseColor = isDark ? Colors.black : const Color(0xFF1A2B4C);

  return [
    BoxShadow(
      color: baseColor.withValues(
        alpha: (isDark ? 0.35 : 0.07) * opacityMultiplier,
      ),
      blurRadius: 24,
      spreadRadius: -2,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: baseColor.withValues(
        alpha: (isDark ? 0.20 : 0.04) * opacityMultiplier,
      ),
      blurRadius: 8,
      spreadRadius: 0,
      offset: const Offset(0, 2),
    ),
  ];
}
