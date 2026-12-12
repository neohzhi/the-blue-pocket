import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';

class PillOption<T> {
  final T value;
  final String label;

  /// A longer name for screen readers and long press, when [label] is short.
  final String? tooltip;

  const PillOption({required this.value, required this.label, this.tooltip});
}

/// A single-choice row of pills that scrolls sideways instead of wrapping, and
/// keeps the chosen pill in view.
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
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      } else {
        _controller.jumpTo(target);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      padding: widget.padding,
      child: Row(
        children: [
          for (final option in widget.options)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                key: _keys.putIfAbsent(option.value, GlobalKey.new),
                label: Text(option.label),
                tooltip: option.tooltip,
                selected: option.value == widget.selected,
                showCheckmark: false,
                onSelected: (_) => widget.onSelected(option.value),
              ),
            ),
        ],
      ),
    );
  }
}
