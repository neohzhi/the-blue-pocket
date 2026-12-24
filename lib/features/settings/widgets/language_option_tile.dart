import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/language_a11y.dart';

/// One selectable language: its own script on top, its name in the UI language
/// beneath. Used by the Settings picker sheet and the first-run language step.
///
/// A thin wrapper over [OptionTile]: it adds the language-specific parts, a screen
/// reader label that tags each part with its own language so the right voice is
/// used, and the locales that pick the right glyphs.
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
    return OptionTile(
      label: language.label,
      // Picks the right Chinese glyph variants and shaping.
      labelLocale: language.locale,
      subtitle: subtitle,
      subtitleLocale: uiLocale,
      semanticLabel: languageSemanticLabel(
        language,
        subtitle: subtitle,
        subtitleLocale: uiLocale,
      ),
      isSelected: isSelected,
      onTap: onTap,
    );
  }
}
