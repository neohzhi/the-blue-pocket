import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart' show AttributedString;

import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';

/// A settings-style row that shows the current choice and opens a picker when
/// tapped: icon badge, small label, bold value, and an up/down chevron.
///
/// Used inside a [GroupedCard] for "pick one of several" settings (bus route,
/// language). The pickers themselves open as glass bottom sheets
/// (`showOptionSheet`), so every selector in the app looks and
/// behaves the same.
class SelectorRow extends StatelessWidget {
  final IconData icon;
  final Color color;

  /// Small caption above [value]. Omit it when the section header already
  /// names the setting, so the same word isn't shown twice.
  final String? label;
  final String value;
  final VoidCallback onTap;

  /// Locale of [value], for the right glyph variants (Chinese) when it is
  /// written in a language other than the UI's.
  final Locale? valueLocale;

  /// Screen-reader label. Defaults to `label: value`. Pass an
  /// [AttributedString] to tag parts of it with their own language.
  final AttributedString? semanticLabel;

  const SelectorRow({
    super.key,
    required this.icon,
    required this.color,
    this.label,
    required this.value,
    required this.onTap,
    this.valueLocale,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return MergeSemantics(
      child: Semantics(
        button: true,
        label: semanticLabel == null
            ? (label == null ? value : '$label: $value')
            : null,
        attributedLabel: semanticLabel,
        onTap: onTap,
        child: InkWell(
          onTap: onTap,
          excludeFromSemantics: true,
          child: Container(
            constraints: const BoxConstraints(minHeight: kSettingsRowHeight),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                RowIconBadge(icon: icon, color: color),
                const SizedBox(width: 16),
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (label != null) ...[
                          Text(
                            label!,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                        ],
                        Text(
                          value,
                          locale: valueLocale,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15.5,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Icon(
                    Icons.unfold_more_rounded,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
