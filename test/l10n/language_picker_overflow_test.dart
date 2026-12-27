import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/features/settings/widgets/language_selector.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../support/harness.dart';

/// Regional indicator symbols (U+1F1E6..U+1F1FF) used for flag emojis.
final RegExp _flagEmojiPattern = RegExp(
  r'[\u{1F1E6}-\u{1F1FF}]',
  unicode: true,
);

void main() {
  setUpAll(ensureTranslationsLoaded);

  Finder tileFor(String label) =>
      find.byWidgetPredicate((w) => w is OptionTile && w.label == label);

  group('LanguageSelector & sheet at TextScaler.linear(1.5)', () {
    for (final language in AppLanguage.values) {
      for (final systemDefault in const [true, false]) {
        final mode = systemDefault ? 'systemDefault' : 'explicit';

        testWidgets('${language.name} ($mode) lays out with zero overflow', (
          tester,
        ) async {
          await pumpApp(
            tester,
            const Scaffold(
              body: SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: LanguageSelector(),
                ),
              ),
            ),
            language: language,
            systemDefault: systemDefault,
            textScale: 1.5,
          );

          expect(tester.takeException(), isNull);

          // Open the language picker bottom sheet.
          await tester.tap(find.byType(LanguageSelector));
          await tester.pumpAndSettle();

          final sheetScrollable = find.byType(Scrollable).last;

          // System Default + every native endonym must be present, with no flags.
          final systemLabel = translateKey(
            language,
            'settings_language_system',
          );
          expect(tileFor(systemLabel), findsOneWidget);

          for (final option in AppLanguage.values) {
            expect(_flagEmojiPattern.hasMatch(option.label), isFalse);
            await tester.scrollUntilVisible(
              tileFor(option.label),
              120,
              scrollable: sheetScrollable,
            );
            expect(tileFor(option.label), findsOneWidget);
          }

          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
