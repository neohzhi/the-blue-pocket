import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/core/config/app_constants.dart';
import 'package:the_blue_pocket/features/about/about_screen.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../support/harness.dart';

Map<String, String> _decodeQuery(String query) => {
  for (final pair in query.split('&'))
    Uri.decodeComponent(pair.split('=').first): Uri.decodeComponent(
      pair.substring(pair.indexOf('=') + 1),
    ),
};

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await ensureTranslationsLoaded();
  });

  group('buildFeedbackEmailUri', () {
    for (final language in AppLanguage.values) {
      test('encodes localized prompt intact for ${language.name}', () {
        final prompt = translateKey(language, 'about_feedback_prompt');
        final uri = buildFeedbackEmailUri(
          prompt: prompt,
          version: '1.2.3+4',
          platformName: 'android',
        );

        expect(uri.scheme, 'mailto');
        expect(uri.path, kSupportEmail);
        expect(uri.query, isNot(contains('+')));

        final params = _decodeQuery(uri.query);
        expect(params['subject'], '$kAppName - Feedback / Issue Report');
        expect(
          params['body'],
          'App Version: 1.2.3+4\n'
          'Device OS: android\n\n'
          '$prompt\n',
        );
      });
    }
  });

  group('lays out without overflow on a small phone', () {
    for (final brightness in Brightness.values) {
      for (final language in AppLanguage.values) {
        for (final scale in kTextScales) {
          testWidgets('${brightness.name} ${language.name} at ${scale}x', (
            tester,
          ) async {
            await pumpApp(
              tester,
              Theme(
                data: ThemeData(brightness: brightness, useMaterial3: true),
                child: const AboutScreen(),
              ),
              language: language,
              textScale: scale,
            );
            await scrollThrough(tester);

            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
}
