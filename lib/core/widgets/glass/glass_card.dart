import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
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

  /// Shares one blur pass with sibling cards via [BackdropFilter.grouped]. Use
  /// for cards repeated in a list, with a [BackdropGroup] ancestor.
  final bool useGroupedFilter;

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
    this.useGroupedFilter = false,
    this.semanticLabel,
    this.semanticIsToggle = false,
    this.semanticSelected,
    this.enabled = true,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.decelerate));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.onTap != null && widget.enabled) {
      HapticFeedback.lightImpact();
      widget.onTap!();
    }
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

    final Widget clipped = ClipRRect(
      borderRadius: radius,
      child: !doBlur
          ? filledChild
          : (widget.useGroupedFilter
                ? BackdropFilter.grouped(
                    filter: ImageFilter.blur(
                      sigmaX: widget.blur,
                      sigmaY: widget.blur,
                    ),
                    child: filledChild,
                  )
                : BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: widget.blur,
                      sigmaY: widget.blur,
                    ),
                    child: filledChild,
                  )),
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
      final gestureContent = GestureDetector(
        // Handled by the Semantics wrapper below to avoid a duplicate tap
        // target.
        excludeFromSemantics: true,
        onTapDown: widget.enabled ? (_) => _controller.forward() : null,
        onTapUp: widget.enabled
            ? (_) {
                _controller.reverse();
                _handleTap();
              }
            : null,
        onTapCancel: widget.enabled ? () => _controller.reverse() : null,
        child: AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) =>
              Transform.scale(scale: _scaleAnimation.value, child: child),
          child: content,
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
