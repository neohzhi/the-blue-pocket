import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';

/// Fade+scale swap for small state changes (icons, badges, short labels).
/// Cross-fades instead of snapping when [stateKey] changes, without reflowing
/// layout.
///
/// [stateKey] should capture everything that should trigger a transition, e.g.
/// `ValueKey((isCompleted, label))`.
class AnimatedStateSwitcher extends StatelessWidget {
  final Object stateKey;
  final Widget child;
  final Duration duration;

  const AnimatedStateSwitcher({
    super.key,
    required this.stateKey,
    required this.child,
    this.duration = const Duration(milliseconds: 320),
  });

  @override
  Widget build(BuildContext context) {
    final effectiveDuration = prefersReducedMotion(context)
        ? Duration.zero
        : duration;
    return AnimatedSwitcher(
      duration: effectiveDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final scale = Tween<double>(begin: 0.88, end: 1.0).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: scale, child: child),
        );
      },
      // Center-aligned so a badge that changes width doesn't jump sideways
      // mid-crossfade.
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: Alignment.center,
          children: [...previousChildren, ?currentChild],
        );
      },
      child: KeyedSubtree(key: ValueKey(stateKey), child: child),
    );
  }
}
