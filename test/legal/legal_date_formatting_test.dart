import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:the_blue_pocket/features/legal/legal_model.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';

void main() {
  test('initializing only kAppDateFormattingLocales formats dates for all app languages', () async {
    expect(kAppDateFormattingLocales, hasLength(5));
    for (final tag in kAppDateFormattingLocales) {
      await initializeDateFormatting(tag);
      expect(DateFormat.localeExists(tag), isTrue, reason: tag);
    }

    final date = DateTime(2026, 12, 10);
    final english = formatLegalLastUpdated(date, locale: AppLanguage.en.locale);
    for (final lang in AppLanguage.values) {
      expect(kAppDateFormattingLocales, contains(intlDateLocaleFor(lang)));
      final formatted = formatLegalLastUpdated(date, locale: lang.locale);
      expect(formatted, isNotEmpty);
      if (lang != AppLanguage.en) {
        expect(
          formatted,
          isNot(english),
          reason: '${lang.name} fell back to English date format',
        );
      }
    }
  });
}
