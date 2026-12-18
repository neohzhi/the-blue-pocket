import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/features/transit/transit_screen.dart';

import '../support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ensureTranslationsLoaded);

  group('lays out without overflow on a small phone', () {
    for (final language in AppLanguage.values) {
      for (final scale in kTextScales) {
        testWidgets('${language.name} at ${scale}x', (tester) async {
          await pumpApp(
            tester,
            const TransitScreen(),
            language: language,
            textScale: scale,
          );
          await scrollThrough(tester);

          expect(tester.takeException(), isNull);
        });

        // The Friday notice has the longest headline.
        testWidgets('${language.name} at ${scale}x on a Friday', (
          tester,
        ) async {
          await pumpApp(
            tester,
            const TransitScreen(),
            language: language,
            textScale: scale,
            at: kFridayNoon,
          );
          await scrollThrough(tester);

          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  testWidgets('shows the screen title', (tester) async {
    await pumpApp(tester, const TransitScreen());

    expect(
      find.text(appTranslations[AppLanguage.en]!['transit_title']!),
      findsOneWidget,
    );
  });

  group('notice bar', () {
    // The Friday headline is long enough to need scrolling on a 320 wide phone.
    testWidgets('scrolls by default', (tester) async {
      await pumpApp(tester, const TransitScreen(), at: kFridayNoon);

      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('does not scroll when reduced motion is on', (tester) async {
      await pumpApp(
        tester,
        const TransitScreen(),
        reduceMotion: true,
        at: kFridayNoon,
      );

      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    });
  });
}
