import 'dart:ui' show Locale;

/// Languages the app can be shown in.
///
/// Adding a language: add a value here, add `assets/l10n/app_<arbCode>.arb`
/// (copy `app_en.arb`), and add its `lang_name_<name>` key to every ARB. Then
/// list its language tag (`locale.toLanguageTag()`) in
/// `android/app/src/main/res/xml/locales_config.xml` and in `CFBundleLocalizations`
/// in `ios/Runner/Info.plist`, so it also appears in the phone's per-app language
/// settings; `test/l10n/os_language_declarations_test.dart` fails until you do.
/// The loader, the pickers, Material localizations and map search all iterate
/// [AppLanguage.values].
///
/// Values are persisted by [name], so never rename an existing one.
enum AppLanguage {
  en('English', 'EN', Locale('en'), 'en'),
  ms('Bahasa Melayu', 'MS', Locale('ms'), 'ms'),
  ta('தமிழ்', 'TA', Locale('ta'), 'ta'),
  zh(
    '简体中文',
    '简',
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    'zh',
  ),
  zhHant(
    '繁體中文',
    '繁',
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    'zh_Hant',
  );

  /// The language's own name, written in its own script. Never translated.
  final String label;

  /// One or two characters for tight spaces.
  final String shortCode;

  /// Drives Material strings, text direction and, for Chinese, which glyph
  /// variants are drawn. Chinese needs the script subtag.
  final Locale locale;

  /// Suffix of this language's file: `assets/l10n/app_<arbCode>.arb`.
  final String arbCode;

  const AppLanguage(this.label, this.shortCode, this.locale, this.arbCode);

  /// Translation key for this language's name in the current UI language.
  String get nameKey => 'lang_name_$name';

  /// The first of [locales] (the device's preference order) that the app supports,
  /// or English. Chinese maps to Traditional for the Hant script and for the
  /// Taiwan, Hong Kong and Macau regions, otherwise Simplified.
  static AppLanguage fromLocales(Iterable<Locale> locales) =>
      tryFromLocales(locales) ?? AppLanguage.en;

  /// Like [fromLocales], but null when none of [locales] is supported. Used to
  /// tell "the phone switched to a language the app has" from "the phone switched
  /// to one it does not", where the person's choice should be left alone.
  static AppLanguage? tryFromLocales(Iterable<Locale> locales) {
    for (final locale in locales) {
      final match = _match(locale);
      if (match != null) return match;
    }
    return null;
  }

  static AppLanguage? _match(Locale locale) {
    if (locale.languageCode == 'zh') {
      const traditionalRegions = {'TW', 'HK', 'MO'};
      final traditional =
          locale.scriptCode == 'Hant' ||
          (locale.scriptCode == null &&
              traditionalRegions.contains(locale.countryCode));
      return traditional ? AppLanguage.zhHant : AppLanguage.zh;
    }
    for (final language in values) {
      if (language.locale.languageCode == locale.languageCode) return language;
    }
    return null;
  }
}
