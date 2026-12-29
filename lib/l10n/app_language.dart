import 'dart:ui' show Locale;

import 'package:the_blue_pocket/l10n/app_localizations.dart';

/// Languages the app can be shown in.
///
/// Adding a language: add a value here, add `lib/l10n/app_<arbCode>.arb`
/// (copy `app_en.arb`), add its `lang_name_<name>` key to every ARB, update
/// [localizedName] below, and run `flutter gen-l10n`. Then list its language
/// tag (`locale.toLanguageTag()`) in
/// `android/app/src/main/res/xml/locales_config.xml` and in `CFBundleLocalizations`
/// in `ios/Runner/Info.plist`, so it also appears in the phone's per-app language
/// settings; `test/l10n/os_language_declarations_test.dart` fails until you do.
/// The pickers, Material localizations and map search all iterate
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

  /// Suffix of this language's file: `lib/l10n/app_<arbCode>.arb`.
  final String arbCode;

  const AppLanguage(this.label, this.shortCode, this.locale, this.arbCode);

  /// This language's name in the current UI language.
  String localizedName(AppLocalizations l10n) => switch (this) {
    AppLanguage.en => l10n.lang_name_en,
    AppLanguage.ms => l10n.lang_name_ms,
    AppLanguage.ta => l10n.lang_name_ta,
    AppLanguage.zh => l10n.lang_name_zh,
    AppLanguage.zhHant => l10n.lang_name_zhHant,
  };

  /// Parses a persisted storage value into an [AppLanguage], or returns `null`
  /// (falling back to System Default) for `null`, non-String, empty, legacy, or
  /// removed values. Never throws.
  ///
  /// Accepts both canonical enum names (`en`, `ms`, `ta`, `zh`, `zhHant`) and
  /// canonical BCP-47 / underscore tags (`zh-Hans`, `zh_Hans`, `zh-Hant`,
  /// `zh_Hant`).
  static AppLanguage? tryParseStorageTag(Object? raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // Exact enum name match first (preserves legacy persisted values).
    for (final language in values) {
      if (language.name == trimmed) return language;
    }

    // Normalized BCP-47 / underscore tag match (e.g. 'zh-Hans', 'zh_Hant').
    final normalized = trimmed.replaceAll('_', '-').toLowerCase();
    for (final language in values) {
      if (language.locale.toLanguageTag().toLowerCase() == normalized) {
        return language;
      }
    }
    return null;
  }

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
    final lang = locale.languageCode.toLowerCase();
    final script = locale.scriptCode?.toLowerCase();
    final country = locale.countryCode?.toUpperCase();

    if (lang == 'zh') {
      const traditionalRegions = {'TW', 'HK', 'MO'};
      final traditional =
          script == 'hant' ||
          (script == null && traditionalRegions.contains(country));
      return traditional ? AppLanguage.zhHant : AppLanguage.zh;
    }
    for (final language in values) {
      if (language.locale.languageCode == lang) return language;
    }
    return null;
  }
}

/// Canonical list of supported Flutter [Locale]s, including explicit Chinese
/// script subtags (`zh_Hans`, `zh_Hant`).
const List<Locale> kSupportedLocales = <Locale>[
  Locale('en'),
  Locale('ms'),
  Locale('ta'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
];

/// Script-aware `MaterialApp.localeListResolutionCallback`.
///
/// Resolves regional OS locales accurately instead of dropping to English
/// (e.g., `zh_MY` / `zh_SG` -> `zh_Hans`, `zh_TW` / `zh_HK` / `zh_MO` ->
/// `zh_Hant`, `ms_SG` -> `ms`, `en_MY` / `en_GB` -> `en`, `ta_SG` -> `ta`).
Locale resolveAppLocaleList(
  List<Locale>? locales,
  Iterable<Locale> supportedLocales,
) {
  final matched = AppLanguage.fromLocales(locales ?? const <Locale>[]);
  return matched.locale;
}

/// Context-free [AppLocalizations] lookup for background services, notifications,
/// and headless isolates. Always resolves safely via [resolveAppLocaleList] so
/// unsupported or regional locales never throw.
AppLocalizations lookupSafeAppLocalizations(Locale? locale) {
  final resolved = resolveAppLocaleList(
    locale == null ? null : <Locale>[locale],
    kSupportedLocales,
  );
  return lookupAppLocalizations(resolved);
}
