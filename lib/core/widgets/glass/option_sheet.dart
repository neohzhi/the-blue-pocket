import 'package:flutter/semantics.dart' show AttributedString;
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';

/// One choice in [showOptionSheet].
class SheetOption<T> {
  final T value;
  final String label;

  /// A second line under [label]; null for none.
  final String? subtitle;

  /// Section heading. A header is shown whenever this differs from the
  /// previous option's, so keep options of one group next to each other.
  /// Null for an ungrouped list.
  final String? group;

  /// Locales of the two lines, so text in another language than the UI uses
  /// the right glyphs and shaping.
  final Locale? labelLocale;
  final Locale? subtitleLocale;

  /// What screen readers say instead of [label] and [subtitle], for example
  /// with each part tagged with its own language.
  final AttributedString? semanticLabel;

  const SheetOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.group,
    this.labelLocale,
    this.subtitleLocale,
    this.semanticLabel,
  });
}

/// Glass bottom sheet listing [options]; resolves to the chosen value, or null
/// if dismissed. The one "choose one" pattern of the app, together with
/// `SelectorRow`, which opens it. [title] and [description] are optional; give
/// options a [SheetOption.group] for section headers. Leave [selected] null
/// when there is no current value (a list of places to go to, say): no row is
/// marked and screen readers hear buttons instead of radio buttons.
Future<T?> showOptionSheet<T>(
  BuildContext context, {
  String? title,
  String? description,
  required List<SheetOption<T>> options,
  T? selected,
}) {
  return showGlassModalBottomSheet<T>(
    context: context,
    maxHeightRatio: 0.75,
    builder: (sheetContext) {
      final scheme = Theme.of(sheetContext).colorScheme;

      final children = <Widget>[
        if (title != null)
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
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ];

      if (description != null) {
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Text(
              description,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ),
        );
      }

      String? lastGroup;
      for (final option in options) {
        final group = option.group;
        if (group != null && group != lastGroup) {
          children.add(
            Padding(
              padding: EdgeInsets.fromLTRB(8, children.isEmpty ? 6 : 14, 8, 6),
              child: Semantics(
                header: true,
                child: Text(
                  group,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                    color: scheme.primaryText,
                  ),
                ),
              ),
            ),
          );
        }
        lastGroup = group;

        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: OptionTile(
              label: option.label,
              subtitle: option.subtitle,
              labelLocale: option.labelLocale,
              subtitleLocale: option.subtitleLocale,
              semanticLabel: option.semanticLabel,
              isSelected: selected != null && option.value == selected,
              // No current value means this is a list of actions, not a
              // radio group.
              selectable: selected != null,
              onTap: () => Navigator.of(sheetContext).pop(option.value),
            ),
          ),
        );
      }

      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: children,
      );
    },
  );
}

/// One selectable choice, read by screen readers as a single radio button.
/// Used inside [showOptionSheet] and wherever a list of choices is shown
/// inline, such as the first-run language step.
class OptionTile extends StatelessWidget {
  final String label;
  final String? subtitle;
  final Locale? labelLocale;
  final Locale? subtitleLocale;

  /// Replaces the label read by screen readers; see [SheetOption.semanticLabel].
  final AttributedString? semanticLabel;
  final bool isSelected;

  /// False when the tile is an action, not one choice of a radio group.
  final bool selectable;
  final VoidCallback onTap;

  const OptionTile({
    super.key,
    required this.label,
    this.subtitle,
    this.labelLocale,
    this.subtitleLocale,
    this.semanticLabel,
    required this.isSelected,
    this.selectable = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spoken = subtitle == null ? label : '$label, $subtitle';

    return Semantics(
      button: selectable ? null : true,
      inMutuallyExclusiveGroup: selectable ? true : null,
      checked: selectable ? isSelected : null,
      label: semanticLabel == null ? spoken : null,
      attributedLabel: semanticLabel,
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
        // Blue outline marks the selected row; the others keep the default
        // glass border.
        border: isSelected
            ? Border.all(color: scheme.primary, width: 1.5)
            : null,
        onTap: onTap,
        child: ListTile(
          selected: isSelected,
          selectedColor: scheme.primaryText,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: Text(
            label,
            locale: labelLocale,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              // primaryText, not primary: plain primary on its own tint is
              // below 4.5:1 in the dark theme. Bold, the tint, the outline
              // and the check also show selection, so colour is not the cue.
              color: isSelected ? scheme.primaryText : scheme.onSurface,
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(subtitle!, locale: subtitleLocale),
          trailing: isSelected
              ? Icon(Icons.check_circle, color: scheme.primary)
              : null,
        ),
      ),
    );
  }
}
