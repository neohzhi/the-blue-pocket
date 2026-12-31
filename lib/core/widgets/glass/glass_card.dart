import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_shadows.dart';

/// Translucent card with backdrop blur, soft shadow and an inner glow border.
class GlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final VoidCallback? onTap;
  final Color? fillColor;
  final double blur;
  final bool showShadow;
  final Border? border;

  /// Skips the live [BackdropFilter] blur and uses a near-opaque tint instead.
  /// Set to false for cards over a platform view (map, video, camera), where
  /// blur is very expensive.
  final bool enableBlur;

  /// Screen-reader label used when [onTap] is set. Falls back to the text
  /// inside [child].
  final String? semanticLabel;

  /// Whether [onTap] is an on/off toggle rather than a one-shot action.
  final bool semanticIsToggle;

  /// Current state of a toggle or selectable row, announced as selected / not
  /// selected.
  final bool? semanticSelected;

  /// Whether the card is interactive. For a temporarily disabled card (e.g.
  /// mid-async), pass `enabled: false` with a non-null [onTap] so it keeps its
  /// semantics node; `onTap: null` skips the semantics wrapper entirely.
  final bool enabled;

  /// Whether tapping fires a light haptic pulse. Opt-in so routine navigation
  /// cards stay quiet.
  final bool haptic;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 20.0,
    this.onTap,
    this.fillColor,
    this.blur = 16.0,
    this.showShadow = true,
    this.border,
    this.enableBlur = true,
    this.semanticLabel,
    this.semanticIsToggle = false,
    this.semanticSelected,
    this.enabled = true,
    this.haptic = false,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _scaleAnimation;

  /// True while the card shows its keyboard / D-pad focus ring. A notifier
  /// keeps focus changes from rebuilding the blur subtree.
  ValueNotifier<bool>? _focused;

  /// True while the card is actively pressed. Drives a non-motion highlight
  /// that remains visible when Reduce Motion disables scale animation.
  ValueNotifier<bool>? _pressed;

  /// Created once so [FocusableActionDetector] doesn't get a new map per build.
  late final Map<Type, Action<Intent>> _actions = <Type, Action<Intent>>{
    ActivateIntent: CallbackAction<ActivateIntent>(
      onInvoke: (_) {
        unawaited(_activateFromKeyboard());
        return null;
      },
    ),
  };

  void _ensureInteractive() {
    if (_controller != null) return;
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 100),
    );
    _controller = controller;
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: controller, curve: Curves.decelerate));
    _focused = ValueNotifier<bool>(false);
    _pressed = ValueNotifier<bool>(false);
  }

  @override
  void initState() {
    super.initState();
    if (widget.onTap != null) _ensureInteractive();
  }

  @override
  void didUpdateWidget(GlassCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap != null) _ensureInteractive();
  }

  @override
  void dispose() {
    _pressed?.dispose();
    _focused?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  void _handleTap() {
    final onTap = widget.onTap;
    if (onTap == null || !widget.enabled) return;
    if (widget.haptic) HapticFeedback.lightImpact();
    onTap();
  }

  /// Enter / Space / D-pad select. Plays the same press animation as a touch
  /// tap, but skips the haptic since there is nothing to feel on a keyboard.
  Future<void> _activateFromKeyboard() async {
    final onTap = widget.onTap;
    final controller = _controller;
    if (onTap == null || !widget.enabled || controller == null) return;
    onTap();
    if (prefersReducedMotion(context)) {
      _pressed?.value = true;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (mounted) _pressed?.value = false;
      return;
    }
    await controller.forward();
    if (mounted) await controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool doBlur = widget.enableBlur && widget.blur > 0;
    final defaultFill =
        widget.fillColor ??
        (doBlur
            ? (isDark
                  ? UniMapColors.surfaceDarkCard.withValues(alpha: 0.65)
                  : Colors.white.withValues(alpha: 0.78))
            : (isDark ? UniMapColors.surfaceDarkCard : Colors.white));

    final radius = BorderRadius.circular(widget.borderRadius);

    final Widget filledChild = Container(
      padding: widget.padding,
      decoration: BoxDecoration(
        color: defaultFill,
        borderRadius: radius,
        border:
            widget.border ??
            Border.all(
              color: doBlur
                  ? (isDark
                        ? Colors.white.withValues(alpha: 0.14)
                        : scheme.outlineVariant.withValues(alpha: 0.35))
                  : (isDark
                        ? Colors.white.withValues(alpha: 0.12)
                        : scheme.outlineVariant.withValues(alpha: 0.45)),
              width: 1.0,
            ),
      ),
      // Gives descendants (ListTile, InkWell, Switch) a Material ancestor.
      // Without it their ink and selection colours are drawn on the transparent
      // Scaffold and are invisible.
      child: Material(type: MaterialType.transparency, child: widget.child),
    );

    final Widget surface = !doBlur
        ? filledChild
        : BackdropFilter(
            filter: ImageFilter.blur(sigmaX: widget.blur, sigmaY: widget.blur),
            child: filledChild,
          );

    final Widget clipped = ClipRRect(
      borderRadius: radius,
      child: widget.onTap == null
          ? surface
          : Stack(
              // Pass constraints through so the card sizes exactly as it did
              // before the focus ring was added.
              fit: StackFit.passthrough,
              children: [
                surface,
                Positioned.fill(
                  child: _PressedOverlay(
                    pressed: _pressed!,
                    borderRadius: radius,
                    color: (isDark ? Colors.white : scheme.onSurface)
                        .withValues(alpha: isDark ? 0.12 : 0.08),
                  ),
                ),
                Positioned.fill(
                  child: _FocusRing(
                    focused: _focused!,
                    borderRadius: radius,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
    );

    Widget content = RepaintBoundary(
      child: Container(
        margin: widget.margin,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: widget.showShadow ? glassDiffuseShadows(context) : null,
        ),
        child: clipped,
      ),
    );

    if (widget.onTap != null) {
      final controller = _controller!;
      final scaleAnimation = _scaleAnimation!;
      final focusedNotifier = _focused!;
      final reducedMotion = prefersReducedMotion(context);
      // Adds a focus stop, Enter / Space (ActivateIntent) and a click cursor
      // so keyboards, D-pads and desktop / web pointers can use the card.
      // Touch and screen readers are unchanged.
      final gestureContent = FocusableActionDetector(
        enabled: widget.enabled,
        mouseCursor: widget.enabled
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        onShowFocusHighlight: (focused) => focusedNotifier.value = focused,
        actions: _actions,
        child: GestureDetector(
          // Handled by the Semantics wrapper below to avoid a duplicate tap
          // target.
          excludeFromSemantics: true,
          onTapDown: widget.enabled
              ? (_) {
                  _pressed?.value = true;
                  if (!reducedMotion) controller.forward();
                }
              : null,
          onTapUp: widget.enabled
              ? (_) {
                  _pressed?.value = false;
                  if (!reducedMotion) controller.reverse();
                  _handleTap();
                }
              : null,
          onTapCancel: widget.enabled
              ? () {
                  _pressed?.value = false;
                  if (!reducedMotion) controller.reverse();
                }
              : null,
          child: AnimatedBuilder(
            animation: scaleAnimation,
            builder: (context, child) => Transform.scale(
              scale: reducedMotion ? 1.0 : scaleAnimation.value,
              child: child,
            ),
            child: content,
          ),
        ),
      );

      // MergeSemantics gives screen readers a single focus stop. `enabled:
      // false` keeps the node visible but non-actionable.
      content = MergeSemantics(
        child: Semantics(
          enabled: widget.enabled,
          button: !widget.semanticIsToggle,
          toggled: widget.semanticIsToggle ? widget.semanticSelected : null,
          selected: !widget.semanticIsToggle ? widget.semanticSelected : null,
          label: widget.semanticLabel,
          onTap: widget.enabled ? _handleTap : null,
          child: gestureContent,
        ),
      );
    }

    return content;
  }
}

/// Translucent pressed tint drawn inside the card's clip so tactile feedback
/// remains visible even when Reduce Motion disables scale animation.
class _PressedOverlay extends StatelessWidget {
  final ValueNotifier<bool> pressed;
  final BorderRadius borderRadius;
  final Color color;

  const _PressedOverlay({
    required this.pressed,
    required this.borderRadius,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ValueListenableBuilder<bool>(
          valueListenable: pressed,
          builder: (context, isPressed, _) {
            if (!isPressed) return const SizedBox.shrink();
            return DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                color: color,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Inset focus outline drawn inside the card's clip so it is never cut off and
/// never changes layout. Rebuilds alone when [focused] changes.
class _FocusRing extends StatelessWidget {
  final ValueNotifier<bool> focused;
  final BorderRadius borderRadius;
  final Color color;

  const _FocusRing({
    required this.focused,
    required this.borderRadius,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ValueListenableBuilder<bool>(
          valueListenable: focused,
          builder: (context, isFocused, _) {
            if (!isFocused) return const SizedBox.shrink();
            return DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                border: Border.all(color: color, width: 2),
              ),
            );
          },
        ),
      ),
    );
  }
}

class SizeReporter extends StatefulWidget {
  final Widget child;
  final ValueChanged<Size> onSizeChanged;

  const SizeReporter({
    super.key,
    required this.child,
    required this.onSizeChanged,
  });

  @override
  State<SizeReporter> createState() => _SizeReporterState();
}

class _SizeReporterState extends State<SizeReporter> {
  Size? _lastReportedSize;

  void _reportSize(Duration _) {
    if (!mounted) return;
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final size = renderBox.size;
    if (_lastReportedSize == size) return;
    _lastReportedSize = size;
    widget.onSizeChanged(size);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(_reportSize);
  }

  @override
  void didUpdateWidget(covariant SizeReporter oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback(_reportSize);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
