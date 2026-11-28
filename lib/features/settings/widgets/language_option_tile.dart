import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/language_a11y.dart';

/// One selectable language: its own script on top, its name in the UI language
/// beneath. Used by the Settings picker sheet and the first-run language step.
///
/// A single radio-style screen-reader node whose label tags each part with its own
/// language, so the right voice is used.
class LanguageOptionTile extends StatelessWidget {
  final AppLanguage language;
  final bool isSelected;

  /// The language's name in the UI language; null when it would repeat the label.
  final String? subtitle;

  /// The UI language's locale (for the subtitle).
  final Locale uiLocale;
  final VoidCallback onTap;

  const LanguageOptionTile({
    super.key,
    required this.language,
    required this.isSelected,
    required this.subtitle,
    required this.uiLocale,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      attributedLabel: languageSemanticLabel(
        language,
        subtitle: subtitle,
        subtitleLocale: uiLocale,
      ),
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
            language.label,
            // Picks the right Chinese glyph variants and shaping.
            locale: language.locale,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? scheme.primary : scheme.onSurface,
            ),
          ),
          subtitle: subtitle == null ? null : Text(subtitle!, locale: uiLocale),
          trailing: isSelected
              ? Icon(Icons.check_circle, color: scheme.primary)
              : null,
        ),
      ),
    );
  }
}
