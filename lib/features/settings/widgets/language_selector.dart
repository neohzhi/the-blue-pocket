import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/features/settings/widgets/language_option_tile.dart';
import 'package:the_blue_pocket/features/settings/widgets/selector_row.dart';
import 'package:the_blue_pocket/features/settings/widgets/settings_section.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/language_a11y.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Language picker for Settings. Follows the app's one selector pattern, the same
/// as the bus-route picker: a [SelectorRow] in a [GroupedCard] that opens a glass
/// bottom sheet listing every option.
///
/// Each language appears in its own script with its name in the current UI language
/// underneath, so someone who cannot read the current language can still find theirs.
/// One row plus a sheet scales to any number of languages.
class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final picked = await showLanguagePickerSheet(
      context,
      t: ref.read(localeProvider.notifier).t,
      selected: ref.read(localeProvider),
    );
    if (picked != null && context.mounted) selectLanguage(ref, picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final selected = ref.watch(localeProvider);
    final uiLocale = selected.locale;
    final subtitle = languageSubtitle(selected, t);
    final fieldLabel = t('settings_language_header');

    return GroupedCard(
      child: SelectorRow(
        icon: Icons.translate_rounded,
        color: UniMapAccents.teal,
        // The section header already says "Language"; the caption is the language's
        // name in the UI language (hidden when it would repeat the value).
        label: subtitle,
        value: selected.label,
        valueLocale: selected.locale,
        semanticLabel: languageFieldSemanticLabel(
          selected,
          fieldLabel: fieldLabel,
          subtitle: subtitle,
          uiLocale: uiLocale,
        ),
        onTap: () => _open(context, ref),
      ),
    );
  }
}

/// Glass bottom sheet listing every language. Resolves to the chosen language,
/// or null if dismissed. Same structure as `showRoutePickerSheet`.
Future<AppLanguage?> showLanguagePickerSheet(
  BuildContext context, {
  required Translate t,
  required AppLanguage selected,
}) {
  return showGlassModalBottomSheet<AppLanguage>(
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
                t('settings_language_header'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
          for (final language in AppLanguage.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: LanguageOptionTile(
                language: language,
                isSelected: language == selected,
                subtitle: languageSubtitle(language, t),
                uiLocale: selected.locale,
                onTap: () => Navigator.of(sheetContext).pop(language),
              ),
            ),
        ],
      );
    },
  );
}
