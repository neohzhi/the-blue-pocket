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
        expect(pick(const Locale('zh', 'MO')), AppLanguage.zhHant);
        expect(
          pick(
            const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
          ),
          AppLanguage.zhHant,
        );
        expect(
          pick(
            const Locale.fromSubtags(
              languageCode: 'zh',
              scriptCode: 'Hant',
              countryCode: 'CN',
            ),
          ),
          AppLanguage.zhHant,
        );
        expect(pick(const Locale('zh', 'MY')), AppLanguage.zh);
        expect(pick(const Locale('zh', 'SG')), AppLanguage.zh);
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

    test('resolves regional Malay, Tamil, and English locales accurately', () {
      expect(
        AppLanguage.fromLocales(const [Locale('ms', 'SG')]),
        AppLanguage.ms,
      );
      expect(
        AppLanguage.fromLocales(const [Locale('ms', 'MY')]),
        AppLanguage.ms,
      );
      expect(
        AppLanguage.fromLocales(const [Locale('en', 'MY')]),
        AppLanguage.en,
      );
      expect(
        AppLanguage.fromLocales(const [Locale('en', 'GB')]),
        AppLanguage.en,
      );
      expect(
        AppLanguage.fromLocales(const [Locale('ta', 'SG')]),
        AppLanguage.ta,
      );
      expect(
        AppLanguage.fromLocales(const [Locale('ta', 'MY')]),
        AppLanguage.ta,
      );
    });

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

  group('resolveAppLocaleList', () {
    test('maps regional and script subtags to canonical supported Locales', () {
      expect(
        resolveAppLocaleList(const [Locale('zh', 'MY')], kSupportedLocales),
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      );
      expect(
        resolveAppLocaleList(const [Locale('zh', 'SG')], kSupportedLocales),
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      );
      expect(
        resolveAppLocaleList(const [Locale('zh', 'TW')], kSupportedLocales),
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      );
      expect(
        resolveAppLocaleList(const [Locale('zh', 'HK')], kSupportedLocales),
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      );
      expect(
        resolveAppLocaleList(const [Locale('ms', 'SG')], kSupportedLocales),
        const Locale('ms'),
      );
      expect(
        resolveAppLocaleList(const [Locale('en', 'MY')], kSupportedLocales),
        const Locale('en'),
      );
      expect(
        resolveAppLocaleList(const [Locale('en', 'GB')], kSupportedLocales),
        const Locale('en'),
      );
      expect(
        resolveAppLocaleList(const [Locale('ta', 'SG')], kSupportedLocales),
        const Locale('ta'),
      );
      expect(
        resolveAppLocaleList(const [Locale('fr', 'FR')], kSupportedLocales),
        const Locale('en'),
      );
      expect(resolveAppLocaleList(null, kSupportedLocales), const Locale('en'));
    });
  });

  group('AppLanguage.tryParseStorageTag', () {
    test('parses valid enum names and canonical BCP-47/underscore tags', () {
      expect(AppLanguage.tryParseStorageTag('en'), AppLanguage.en);
      expect(AppLanguage.tryParseStorageTag('ms'), AppLanguage.ms);
      expect(AppLanguage.tryParseStorageTag('ta'), AppLanguage.ta);
      expect(AppLanguage.tryParseStorageTag('zh'), AppLanguage.zh);
      expect(AppLanguage.tryParseStorageTag('zhHant'), AppLanguage.zhHant);
      expect(AppLanguage.tryParseStorageTag('zh-Hans'), AppLanguage.zh);
      expect(AppLanguage.tryParseStorageTag('zh_Hans'), AppLanguage.zh);
      expect(AppLanguage.tryParseStorageTag('zh-Hant'), AppLanguage.zhHant);
      expect(AppLanguage.tryParseStorageTag('zh_Hant'), AppLanguage.zhHant);
    });

    test('returns null silently for corrupt, legacy, or removed values', () {
      expect(AppLanguage.tryParseStorageTag(null), isNull);
      expect(AppLanguage.tryParseStorageTag(''), isNull);
      expect(AppLanguage.tryParseStorageTag('   '), isNull);
      expect(AppLanguage.tryParseStorageTag('xx_INVALID'), isNull);
      expect(AppLanguage.tryParseStorageTag('fr'), isNull);
      expect(AppLanguage.tryParseStorageTag('zh-XYZ'), isNull);
      expect(AppLanguage.tryParseStorageTag(42), isNull);
      expect(AppLanguage.tryParseStorageTag(true), isNull);
    });
  });

  group('lookupSafeAppLocalizations', () {
    test(
      'resolves context-free strings for every supported and regional locale',
      () {
        expect(
          lookupSafeAppLocalizations(const Locale('en'))
              .settings_language_header,
          'Language',
        );
        expect(
          lookupSafeAppLocalizations(const Locale('ms', 'SG'))
              .settings_language_header,
          'Bahasa',
        );
        expect(
          lookupSafeAppLocalizations(const Locale('ta', 'MY'))
              .settings_language_header,
          'மொழி',
        );
        expect(
          lookupSafeAppLocalizations(const Locale('zh', 'MY'))
              .settings_language_header,
          '语言',
        );
        expect(
          lookupSafeAppLocalizations(
            const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
          ).settings_language_header,
          '语言',
        );
        expect(
          lookupSafeAppLocalizations(const Locale('zh', 'TW'))
              .settings_language_header,
          '語言',
        );
        expect(
          lookupSafeAppLocalizations(const Locale('fr'))
              .settings_language_header,
          'Language',
        );
        expect(
          lookupSafeAppLocalizations(null).settings_language_header,
          'Language',
        );
      },
    );
  });
}
