import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await ensureTranslationsLoaded();
  });

  String Function(String, [Map<String, String>?]) translator(
    AppLanguage language,
  ) =>
      (key, [params]) => translateKey(language, key, params);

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
        final t = translator(language);
        expect(semesterLabel(t, bachelor), contains('1'));
        expect(semesterLabel(t, diploma), contains('2'));
        expect(semesterLabel(t, future), contains('3'));
        expect(semesterLabel(t, labelOnly), contains('1'));
        if (language != AppLanguage.en && language != AppLanguage.ms) {
          expect(semesterLabel(t, bachelor), isNot(bachelor.label));
        }
        expect(semesterLabel(t, unknown), unknown.label);
      }
      expect(
        semesterLabel(translator(AppLanguage.ms), bachelor),
        'Ijazah Sarjana Muda, Semester 1',
      );
      expect(semesterLabel(translator(AppLanguage.zh), diploma), '文凭，第 2 学期');
      expect(
        semesterLabel(translator(AppLanguage.zhHant), bachelor),
        '學士，第 1 學期',
      );
    });
  });
}
