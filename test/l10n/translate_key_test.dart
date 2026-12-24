import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

void main() {
  setUpAll(ensureTranslationsLoaded);

  test('translateKey substitutes placeholders in a single pass', () {
    final result = translateKey(AppLanguage.en, 'timetable_conflict', {
      'subject': 'CS {time}',
      'time': '09:00',
    });

    expect(result, 'Overlaps with CS {time}, 09:00.');
  });
}
