import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

void main() {
  group('semesterLabel', () {
    const bachelor = SemesterEntry(
      id: '2026-27-s1-bachelor',
      label: 'Bachelor, Semester 1',
      programmes: [],
    );
    const diploma = SemesterEntry(
      id: '2026-27-s2-diploma',
      label: 'Diploma, Semester 2',
      programmes: [],
    );
    const future = SemesterEntry(
      id: '2027-28-s3-bachelor',
      label: 'Bachelor, Semester 3',
      programmes: [],
    );
    const labelOnly = SemesterEntry(
      id: 'custom-id',
      label: 'Diploma, Semester 1',
      programmes: [],
    );
    const unknown = SemesterEntry(
      id: 'special-intake',
      label: 'Foundation Track',
      programmes: [],
    );

    test('localizes known semester ids across all languages', () {
      for (final language in AppLanguage.values) {
        final l10n = language.l10n;
        expect(semesterLabel(l10n, bachelor), contains('1'));
        expect(semesterLabel(l10n, diploma), contains('2'));
        expect(semesterLabel(l10n, future), contains('3'));
        expect(semesterLabel(l10n, labelOnly), contains('1'));
        if (language != AppLanguage.en && language != AppLanguage.ms) {
          expect(semesterLabel(l10n, bachelor), isNot(bachelor.label));
        }
        expect(semesterLabel(l10n, unknown), unknown.label);
      }
      expect(
        semesterLabel(AppLanguage.ms.l10n, bachelor),
        'Ijazah Sarjana Muda, Semester 1',
      );
      expect(semesterLabel(AppLanguage.zh.l10n, diploma), '文凭，第 2 学期');
      expect(semesterLabel(AppLanguage.zhHant.l10n, bachelor), '學士，第 1 學期');
    });
  });

  group('dayName & dayShortName', () {
    test(
      'returns non-empty labels for Monday..Sunday and throws out of range',
      () {
        for (final language in AppLanguage.values) {
          final l10n = language.l10n;
          for (var d = DateTime.monday; d <= DateTime.sunday; d++) {
            expect(dayName(l10n, d).trim(), isNotEmpty);
            expect(dayShortName(l10n, d).trim(), isNotEmpty);
          }
        }
        expect(() => dayName(AppLanguage.en.l10n, 0), throwsRangeError);
        expect(() => dayShortName(AppLanguage.en.l10n, 8), throwsRangeError);
      },
    );
  });
}
