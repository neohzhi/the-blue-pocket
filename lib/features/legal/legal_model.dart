import 'dart:ui' show Locale;

import 'package:intl/intl.dart' show DateFormat;

import 'package:the_blue_pocket/l10n/app_language.dart';

/// `package:intl` locale tags covering every [AppLanguage].
const List<String> kAppDateFormattingLocales = <String>[
  'en',
  'ms',
  'ta',
  'zh',
  'zh_TW',
];

/// Maps an [AppLanguage] to its `package:intl` date formatting locale tag.
String intlDateLocaleFor(AppLanguage language) => switch (language) {
  AppLanguage.en => 'en',
  AppLanguage.ms => 'ms',
  AppLanguage.ta => 'ta',
  AppLanguage.zh => 'zh',
  AppLanguage.zhHant => 'zh_TW',
};

const _englishMonths = <String>[
  '',
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Formats a legal [DateTime] for [locale] using `package:intl`, falling back
/// to canonical English (e.g. "December 10, 2026") if date symbols have not
/// been initialized.
String formatLegalLastUpdated(DateTime date, {Locale? locale}) {
  if (locale != null) {
    final candidates = locale.languageCode == 'zh'
        ? (locale.scriptCode == 'Hant'
              ? const ['zh_Hant', 'zh_TW', 'zh_HK', 'zh']
              : const ['zh_Hans', 'zh_CN', 'zh_SG', 'zh'])
        : <String>[
            locale.toLanguageTag().replaceAll('-', '_'),
            locale.languageCode,
          ];
    try {
      for (final tag in candidates) {
        if (DateFormat.localeExists(tag)) {
          return DateFormat.yMMMMd(tag).format(date);
        }
      }
    } catch (_) {
      // dateTimeSymbols is uninitialized in bare unit tests; fall back below.
    }
  }
  return '${_englishMonths[date.month]} ${date.day}, ${date.year}';
}

/// One numbered section of a legal document.
class LegalSection {
  final String number;
  final String title;

  /// Each entry is one paragraph or bullet line.
  /// Prefix a line with "• " to render it as a bullet. Wrap a phrase in
  /// double asterisks to show it in bold.
  final List<String> lines;

  const LegalSection({
    required this.number,
    required this.title,
    required this.lines,
  });
}

/// A legal document as plain data (no Flutter types), so both the in-app viewer
/// and the document generator can read it.
class LegalDocument {
  final String title;
  final String intro;
  final List<LegalSection> sections;

  const LegalDocument({
    required this.title,
    required this.intro,
    required this.sections,
  });

  /// The whole document as plain text, for copying. `**` bold markers are
  /// removed and bullets keep their "• ".
  String toPlainText({required String lastUpdated, String? lastUpdatedLine}) {
    String clean(String s) => s.replaceAll('**', '');

    final out = StringBuffer()
      ..writeln(title)
      ..writeln(lastUpdatedLine ?? 'Last Updated: $lastUpdated')
      ..writeln()
      ..writeln(clean(intro));

    for (final section in sections) {
      out
        ..writeln()
        ..writeln('${section.number}. ${section.title}');
      for (final line in section.lines) {
        out.writeln(clean(line));
      }
    }
    return out.toString().trimRight();
  }
}
