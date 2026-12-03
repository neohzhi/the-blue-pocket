import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

class ZoneSelector extends StatefulWidget {
  final List<String> zones;
  final String selectedZone;
  final String Function(String zone) labelFor;
  final ValueChanged<String> onSelected;

  const ZoneSelector({
    super.key,
    required this.zones,
    required this.selectedZone,
    required this.labelFor,
    required this.onSelected,
  });

  @override
  State<ZoneSelector> createState() => _ZoneSelectorState();
}

class _ZoneSelectorState extends State<ZoneSelector> {
  static const double _chipHPadding = 14;
  static const double _chipGap = 8;

  final Map<String, GlobalKey> _chipKeys = {};
  final ScrollController _rowController = ScrollController();

  GlobalKey _keyFor(String zone) =>
      _chipKeys.putIfAbsent(zone, () => GlobalKey());

  @override
  void initState() {
    super.initState();
    _revealSelected(animate: false);
  }

  @override
  void dispose() {
    _rowController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ZoneSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedZone != widget.selectedZone) {
      _revealSelected();
    }
  }

  /// Keeps the selected chip visible when the zone changes from outside the
  /// row (deep link, widget tap, swapping route direction).
  ///
  /// Scrolls only this row's own controller. `Scrollable.ensureVisible`
  /// would also scroll every ancestor, including the page's vertical list,
  /// and throw the page back to the top.
  void _revealSelected({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_rowController.hasClients) return;
      final chipBox =
          _chipKeys[widget.selectedZone]?.currentContext?.findRenderObject()
              as RenderBox?;
      final rowBox = context.findRenderObject() as RenderBox?;
      if (chipBox == null ||
          !chipBox.attached ||
          rowBox == null ||
          !rowBox.attached) {
        return;
      }

      final chipLeft = chipBox.localToGlobal(Offset.zero, ancestor: rowBox).dx;
      final pos = _rowController.position;
      final target =
          (pos.pixels +
                  chipLeft +
                  chipBox.size.width / 2 -
                  rowBox.size.width / 2)
              .clamp(pos.minScrollExtent, pos.maxScrollExtent);

      if (animate) {
        _rowController.animateTo(
          target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      } else {
        _rowController.jumpTo(target);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget chip(String zone) {
      final isSelected = widget.selectedZone == zone;

      return Semantics(
        key: _keyFor(zone),
        button: true,
        selected: isSelected,
        child: GlassCard(
          borderRadius: 20,
          enableBlur: false,
          padding: EdgeInsets.zero,
          fillColor: isSelected
              ? scheme.primary.withValues(alpha: isDark ? 0.24 : 0.14)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.white),
          border: Border.all(
            color: isSelected
                ? scheme.primary.withValues(alpha: 0.45)
                : scheme.outlineVariant.withValues(alpha: isDark ? 0.25 : 0.5),
            width: 1.0,
          ),
          showShadow: false,
          onTap: () => widget.onSelected(zone),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: _chipHPadding,
              vertical: 8,
            ),
            child: Text(
              widget.labelFor(zone),
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? scheme.primary : scheme.onSurface,
              ),
            ),
          ),
        ),
      );
    }

    // Always a single, horizontally scrollable row: it keeps a fixed height
    // regardless of text scale or label length instead of wrapping onto
    // extra rows and pushing the schedule down.
    return SingleChildScrollView(
      controller: _rowController,
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < widget.zones.length; i++) ...[
            if (i > 0) const SizedBox(width: _chipGap),
            chip(widget.zones[i]),
          ],
        ],
      ),
    );
  }
}
