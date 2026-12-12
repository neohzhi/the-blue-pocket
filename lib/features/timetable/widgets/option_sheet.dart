import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';

class SheetOption<T> {
  final T value;
  final String label;

  const SheetOption({required this.value, required this.label});
}

/// Glass bottom sheet listing [options]; resolves to the chosen value, or null
/// if dismissed. Same look and structure as the language picker, so every
/// "choose one" in the app behaves the same.
Future<T?> showOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<SheetOption<T>> options,
  required T selected,
}) {
  return showGlassModalBottomSheet<T>(
    context: context,
    maxHeightRatio: 0.75,
    builder: (sheetContext) {
      final scheme = Theme.of(sheetContext).colorScheme;
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
          for (final option in options)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: _OptionTile(
                label: option.label,
                isSelected: option.value == selected,
                onTap: () => Navigator.of(sheetContext).pop(option.value),
              ),
            ),
        ],
      );
    },
  );
}

/// One choice, read by screen readers as a radio button.
class _OptionTile extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GlassCard(
        borderRadius: 14,
        enableBlur: false,
        showShadow: false,
        padding: EdgeInsets.zero,
        fillColor: isSelected
            ? scheme.primary.withValues(alpha: 0.15)
            : Colors.transparent,
        onTap: onTap,
        child: ListTile(
          selected: isSelected,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: Text(
            label,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? scheme.primary : scheme.onSurface,
            ),
          ),
          trailing: isSelected
              ? Icon(Icons.check_circle, color: scheme.primary)
              : null,
        ),
      ),
    );
  }
}
