import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';

Map<String, dynamic> _read(String file) =>
    jsonDecode(File('assets/timetable/$file').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test('every bundled file parses and agrees with the index', () {
    final index = TimetableIndex.fromJson(_read('index.json'));
    expect(index.semesters, isNotEmpty);
    for (final semester in index.semesters) {
      for (final programme in semester.programmes) {
        final groups = GroupTimetable.listFromJson(_read(programme.file));
        expect(
          groups.map((g) => g.id).toList(),
          programme.groups.map((g) => g.id).toList(),
          reason: programme.file,
        );
        for (final group in groups) {
          final keys = <String>{};
          for (final c in group.classes) {
            expect(keys.add(c.key), isTrue, reason: '${group.id} ${c.key}');
            expect(c.day >= 1 && c.day <= 7, isTrue, reason: c.key);
            expect(c.start >= 0 && c.start < c.end && c.end <= 1440, isTrue);
          }
        }
      }
    }
  });

  test('a file with another schema is rejected', () {
    expect(
      () => TimetableIndex.fromJson({'schema': 99, 'semesters': <Object?>[]}),
      throwsFormatException,
    );
    expect(
      () => GroupTimetable.listFromJson({'schema': 0, 'groups': <Object?>[]}),
      throwsFormatException,
    );
  });

  test('unknown fields and kinds are tolerated', () {
    final entry = ClassEntry.fromJson({
      'key': 'A|1|480',
      'day': 1,
      'start': 480,
      'end': 590,
      'code': 'A',
      'name': 'Circuits',
      'kind': 'seminar',
      'tag': null,
      'room': null,
      'future': true,
    });
    expect(entry.kind, ClassKind.other);
    expect(entry.room, isNull);
  });

  test('the source fingerprint is optional', () {
    SemesterEntry only(Map<String, dynamic> extra) => TimetableIndex.fromJson({
      'schema': 1,
      'semesters': [
        {'id': 's', 'label': 'S', 'programmes': <dynamic>[], ...extra},
      ],
    }).semesters.single;

    expect(only({'sourceSha256': 'abc'}).sourceSha256, 'abc');
    expect(only({}).sourceSha256, isNull);
  });
}
