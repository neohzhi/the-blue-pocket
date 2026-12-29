import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/features/settings/settings_screen.dart';

import '../support/harness.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await ensureTranslationsLoaded();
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
                child: const SettingsScreen(),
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
