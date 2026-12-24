import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

class PillOption<T> {
  final T value;
  final String label;

  /// A longer name for screen readers and long press, when [label] is short.
  final String? tooltip;

  const PillOption({required this.value, required this.label, this.tooltip});
}

/// A single-choice row of glass pills that scrolls sideways instead of
/// wrapping, and keeps the chosen pill in view.
class PillBar<T> extends StatefulWidget {
  final List<PillOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  const PillBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
  });

  @override
  State<PillBar<T>> createState() => _PillBarState<T>();
}

class _PillBarState<T> extends State<PillBar<T>> {
  static const double _chipHPadding = 14;
  static const double _chipVPadding = 8;
  static const double _chipGap = 8;

  final ScrollController _controller = ScrollController();
  final Map<T, GlobalKey> _keys = {};

  @override
  void initState() {
    super.initState();
    _revealSelected(animate: false);
  }

  @override
  void didUpdateWidget(PillBar<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final validValues = {for (final o in widget.options) o.value};
    _keys.removeWhere((k, _) => !validValues.contains(k));
    if (oldWidget.selected != widget.selected) _revealSelected(animate: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Centres the chosen pill. Only this row moves: an enclosing vertical list
  /// stays where it is, which `Scrollable.ensureVisible` would not guarantee.
  void _revealSelected({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final pill = _keys[widget.selected]?.currentContext?.findRenderObject();
      final viewport = pill == null
          ? null
          : RenderAbstractViewport.maybeOf(pill);
      if (pill == null || viewport == null) return;

      final position = _controller.position;
      final target = viewport
          .getOffsetToReveal(pill, 0.5)
          .offset
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      if (animate && !MediaQuery.disableAnimationsOf(context)) {
        _controller.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      } else {
        _controller.jumpTo(target);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Always a single, horizontally scrollable row: it keeps a fixed height
    // regardless of text scale or label length instead of wrapping onto
    // extra rows and pushing the content down.
    return SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      padding: widget.padding,
      child: Row(
        children: [
          for (var i = 0; i < widget.options.length; i++) ...[
            if (i > 0) const SizedBox(width: _chipGap),
            _PillChip<T>(
              key: _keys.putIfAbsent(widget.options[i].value, GlobalKey.new),
              option: widget.options[i],
              isSelected: widget.options[i].value == widget.selected,
              onTap: () => widget.onSelected(widget.options[i].value),
            ),
          ],
        ],
      ),
    );
  }
}

class _PillChip<T> extends StatelessWidget {
  final PillOption<T> option;
  final bool isSelected;
  final VoidCallback onTap;

  const _PillChip({
    super.key,
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semanticLabel = option.tooltip ?? option.label;

    Widget pill = GlassCard(
      borderRadius: 20,
      enableBlur: false,
      showShadow: false,
      padding: EdgeInsets.zero,
      fillColor: isSelected
          ? scheme.primary.withValues(alpha: isDark ? 0.28 : 0.14)
          : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white),
      border: Border.all(
        color: isSelected
            ? scheme.primary.withValues(alpha: isDark ? 0.65 : 0.45)
            : scheme.outlineVariant.withValues(alpha: isDark ? 0.25 : 0.5),
        width: 1.0,
      ),
      semanticLabel: semanticLabel,
      semanticSelected: isSelected,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _PillBarState._chipHPadding,
            vertical: _PillBarState._chipVPadding,
          ),
          child: Center(
            child: ExcludeSemantics(
              child: Text(
                option.label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? (isDark ? scheme.onPrimaryContainer : scheme.primary)
                      : scheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (option.tooltip case final tip?) {
      pill = Tooltip(message: tip, excludeFromSemantics: true, child: pill);
    }
    return pill;
  }
}
