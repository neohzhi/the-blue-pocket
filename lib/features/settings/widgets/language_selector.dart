import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/core/widgets/selector_row.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/language_a11y.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// A selectable option in [showLanguagePickerSheet].
///
/// Wraps a nullable [AppLanguage] (`null` = System Default) so selecting System
/// Default is distinct from dismissing the sheet (`null` return value).
@immutable
class LanguageChoice {
  /// The explicit language, or `null` for System Default.
  final AppLanguage? language;

  const LanguageChoice.systemDefault() : language = null;
  const LanguageChoice.explicit(AppLanguage this.language);

  bool get isSystemDefault => language == null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LanguageChoice && other.language == language;

  @override
  int get hashCode => language.hashCode;
}

/// Language picker for Settings. Follows the app's one selector pattern, the same
/// as the bus-route picker: a [SelectorRow] in a [GroupedCard] that opens a glass
/// bottom sheet listing System Default plus every supported language.
///
/// Each language appears in its own script (native endonym, no country flags)
/// with its name in the current UI language underneath, so someone who cannot
/// read the current language can still find theirs.
class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final picked = await showLanguagePickerSheet(
      context,
      l10n: ref.read(l10nProvider),
      selectedOverride: ref.read(localeOverrideProvider),
      resolvedLanguage: ref.read(localeProvider),
    );
    if (picked == null || !context.mounted) return;
    final explicit = picked.language;
    if (explicit == null) {
      selectSystemDefaultLanguage(ref);
    } else {
      selectLanguage(ref, explicit);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final resolved = ref.watch(localeProvider);
    final override = ref.watch(localeOverrideProvider);
    final uiLocale = resolved.locale;
    final fieldLabel = l10n.settings_language_header;

    if (override == null) {
      final systemLabel = l10n.settings_language_system;
      return GroupedCard(
        child: SelectorRow(
          icon: Icons.translate_rounded,
          color: UniMapAccents.teal,
          label: resolved.label,
          value: systemLabel,
          valueLocale: uiLocale,
          semanticLabel: systemDefaultFieldSemanticLabel(
            fieldLabel: fieldLabel,
            systemLabel: systemLabel,
            resolvedLanguage: resolved,
            uiLocale: uiLocale,
          ),
          onTap: () => _open(context, ref),
        ),
      );
    }

    final subtitle = languageSubtitle(override, l10n);
    return GroupedCard(
      child: SelectorRow(
        icon: Icons.translate_rounded,
        color: UniMapAccents.teal,
        // The section header already says "Language"; the caption is the language's
        // name in the UI language (hidden when it would repeat the value).
        label: subtitle,
        value: override.label,
        valueLocale: override.locale,
        semanticLabel: languageFieldSemanticLabel(
          override,
          fieldLabel: fieldLabel,
          subtitle: subtitle,
          uiLocale: uiLocale,
        ),
        onTap: () => _open(context, ref),
      ),
    );
  }
}

/// Glass bottom sheet listing System Default plus every supported language.
/// Resolves to the chosen [LanguageChoice], or `null` if dismissed.
Future<LanguageChoice?> showLanguagePickerSheet(
  BuildContext context, {
  required AppLocalizations l10n,
  required AppLanguage? selectedOverride,
  required AppLanguage resolvedLanguage,
}) {
  final systemLabel = l10n.settings_language_system;
  final selectedChoice = selectedOverride == null
      ? const LanguageChoice.systemDefault()
      : LanguageChoice.explicit(selectedOverride);

  return showOptionSheet<LanguageChoice>(
    context,
    title: l10n.settings_language_header,
    selected: selectedChoice,
    options: [
      SheetOption(
        value: const LanguageChoice.systemDefault(),
        label: systemLabel,
        labelLocale: resolvedLanguage.locale,
        subtitle: resolvedLanguage.label,
        subtitleLocale: resolvedLanguage.locale,
        semanticLabel: systemDefaultLanguageSemanticLabel(
          systemLabel: systemLabel,
          resolvedLanguage: resolvedLanguage,
          uiLocale: resolvedLanguage.locale,
        ),
      ),
      for (final language in AppLanguage.values)
        SheetOption(
          value: LanguageChoice.explicit(language),
          label: language.label,
          labelLocale: language.locale,
          subtitle: languageSubtitle(language, l10n),
          subtitleLocale: resolvedLanguage.locale,
          semanticLabel: languageSemanticLabel(
            language,
            subtitle: languageSubtitle(language, l10n),
            subtitleLocale: resolvedLanguage.locale,
          ),
        ),
    ],
  );
}
