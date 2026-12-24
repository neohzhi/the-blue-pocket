import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';

void main() {
  group('AppLanguage.fromLocales', () {
    test('matches the first supported language in preference order', () {
      expect(
        AppLanguage.fromLocales(const [Locale('fr'), Locale('ta', 'IN')]),
        AppLanguage.ta,
      );
    });

    test(
      'Chinese: Hant script and TW/HK/MO are Traditional, the rest Simplified',
      () {
        AppLanguage pick(Locale l) => AppLanguage.fromLocales([l]);
        expect(pick(const Locale('zh', 'TW')), AppLanguage.zhHant);
        expect(pick(const Locale('zh', 'HK')), AppLanguage.zhHant);
        expect(
          pick(
            const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
          ),
          AppLanguage.zhHant,
        );
        expect(pick(const Locale('zh', 'MY')), AppLanguage.zh);
        expect(pick(const Locale('zh', 'CN')), AppLanguage.zh);
        expect(
          pick(
            const Locale.fromSubtags(
              languageCode: 'zh',
              scriptCode: 'Hans',
              countryCode: 'TW',
            ),
          ),
          AppLanguage.zh,
        );
      },
    );

    test('falls back to English', () {
      expect(AppLanguage.fromLocales(const [Locale('fr')]), AppLanguage.en);
      expect(AppLanguage.fromLocales(const []), AppLanguage.en);
    });
  });

  group('AppLanguage.tryFromLocales', () {
    test('is null when nothing is supported, never English by default', () {
      expect(AppLanguage.tryFromLocales(const [Locale('fr')]), isNull);
      expect(AppLanguage.tryFromLocales(const []), isNull);
    });

    test('agrees with fromLocales when something matches', () {
      const locales = [Locale('fr'), Locale('ms', 'MY')];
      expect(AppLanguage.tryFromLocales(locales), AppLanguage.ms);
      expect(AppLanguage.fromLocales(locales), AppLanguage.ms);
    });
  });
}
