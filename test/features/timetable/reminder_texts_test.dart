import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/services/reminder_service.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';

void main() {
  const afternoonClass = ClassEntry(
    key: 'MAT101|1|810',
    day: 1,
    start: 13 * 60 + 30,
    end: 14 * 60 + 30,
    code: 'MAT101',
    name: 'Calculus',
    kind: ClassKind.lecture,
    room: 'DK3',
  );

  group('ReminderService.buildTexts', () {
    for (final language in AppLanguage.values) {
      test('formats 24h time without AM/PM for ${language.name}', () async {
        final texts = await ReminderService.buildTexts(
          language.locale,
          alwaysUse24HourFormat: true,
        );
        final body = texts.body(afternoonClass);

        expect(body, contains('13:30'));
        expect(body, isNot(contains('AM')));
        expect(body, isNot(contains('PM')));
      });

      test(
        'matches GlobalMaterialLocalizations 12h time for ${language.name}',
        () async {
          final texts = await ReminderService.buildTexts(
            language.locale,
            alwaysUse24HourFormat: false,
          );
          final material = await GlobalMaterialLocalizations.delegate.load(
            language.locale,
          );
          final expectedTime = material.formatTimeOfDay(
            const TimeOfDay(hour: 13, minute: 30),
            alwaysUse24HourFormat: false,
          );

          expect(texts.body(afternoonClass), contains(expectedTime));
        },
      );
    }

    test(
      'fingerprint changes when 12/24h preference or locale changes',
      () async {
        final en12 = await ReminderService.buildTexts(
          AppLanguage.en.locale,
          alwaysUse24HourFormat: false,
        );
        final en24 = await ReminderService.buildTexts(
          AppLanguage.en.locale,
          alwaysUse24HourFormat: true,
        );
        final zh12 = await ReminderService.buildTexts(
          AppLanguage.zh.locale,
          alwaysUse24HourFormat: false,
        );

        expect(en12.fingerprint, isNot(en24.fingerprint));
        expect(en12.fingerprint, isNot(zh12.fingerprint));
        expect(zh12.body(afternoonClass), isNot(contains('PM')));
      },
    );
  });
}
