import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/features/onboarding/onboarding_page.dart';
import 'package:the_blue_pocket/features/settings/widgets/language_option_tile.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/language_a11y.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Step 1: pick a language. No heading, since the reader's language isn't known
/// yet: the illustration says "language" and every option is in its own script.
/// Choosing re-translates the screen immediately.
class LanguageStep extends ConsumerWidget {
  final VoidCallback onContinue;

  const LanguageStep({super.key, required this.onContinue});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selected = ref.watch(localeProvider);

    return OnboardingPage(
      hero: OnboardingHero(
        icon: Icons.translate_rounded,
        glyphs: const ['A', '文', 'அ'],
        semanticLabel: languageHeadingSemanticLabel(),
      ),
      action: OnboardingButton(
        label: l10n.onboarding_continue,
        icon: Icons.arrow_forward_rounded,
        onPressed: onContinue,
      ),
      children: [
        Semantics(
          explicitChildNodes: true,
          child: Column(
            spacing: 6,
            children: [
              for (final language in AppLanguage.values)
                LanguageOptionTile(
                  language: language,
                  isSelected: language == selected,
                  subtitle: languageSubtitle(language, l10n),
                  uiLocale: selected.locale,
                  onTap: () => selectLanguage(ref, language),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
