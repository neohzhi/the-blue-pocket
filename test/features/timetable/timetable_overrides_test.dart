import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';

ClassEntry _class(String key, {int day = 1, int start = 480, int end = 590}) =>
    ClassEntry(
      key: key,
      day: day,
      start: start,
      end: end,
      code: 'A',
      name: 'Circuits',
      kind: ClassKind.lecture,
      tag: 'LECTURE',
      room: 'DK 3',
    );

ClassEntry _edit(
  ClassEntry c, {
  String? name,
  String? room = 'DK 3',
  int? day,
  int? start,
  int? end,
  ClassKind? kind,
}) => c.withDetails(
  name: name ?? c.name,
  room: room,
  day: day ?? c.day,
  start: start ?? c.start,
  end: end ?? c.end,
  kind: kind ?? c.kind,
);

const _id = 'sem|UR1|ur1-y1g1';

void main() {
  final a = _class('A|1|480');
  final b = _class('B|2|540', day: 2, start: 540, end: 650);

  group('ClassPatch', () {
    test('records only what changed', () {
      final patch = ClassPatch.diff(a, _edit(a, start: 540))!;
      expect(patch.toJson(), {'start': 540});
    });

    test('no change is no patch', () {
      expect(ClassPatch.diff(a, _edit(a)), isNull);
    });

    test('a cleared room round-trips as empty', () {
      final patch = ClassPatch.diff(a, _edit(a, room: null))!;
      expect(patch.apply(a).room, isNull);
      expect(patch.toJson(), {'room': ''});
    });

    test('an edited class keeps its identity', () {
      final edited = ClassPatch.diff(
        a,
        _edit(a, day: 3, start: 600, end: 700),
      )!.apply(a);
      expect(
        [edited.key, edited.code, edited.tag],
        ['A|1|480', 'A', 'LECTURE'],
      );
      expect([edited.day, edited.start, edited.end], [3, 600, 700]);
    });
  });

  group('applyOverrides', () {
    test('without changes the official classes come back', () {
      final result = applyOverrides([
        a,
        b,
      ], const TimetableOverrides(selectionId: _id));
      expect(result.map((c) => c.key).toList(), ['A|1|480', 'B|2|540']);
    });

    test('applies edits, hides removed classes and appends added ones', () {
      final added = _class('+1', day: 5);
      final overrides = TimetableOverrides(
        selectionId: _id,
        edits: {'A|1|480': ClassPatch.diff(a, _edit(a, name: 'Mine'))!},
        hidden: {'B|2|540'},
        added: [added],
      );
      final result = applyOverrides([a, b], overrides);
      expect(result.map((c) => c.key).toList(), ['A|1|480', '+1']);
      expect(result.first.name, 'Mine');
    });

    test('changes for a class that is gone are ignored, not lost', () {
      final overrides = TimetableOverrides(
        selectionId: _id,
        edits: {'GONE|1|480': const ClassPatch(name: 'x')},
        hidden: {'ALSO-GONE|1|480'},
      );
      expect(applyOverrides([a], overrides), hasLength(1));
      expect(overrides.isEmpty, isFalse);
    });
  });

  test('overrides survive a JSON round trip', () {
    final overrides = TimetableOverrides(
      selectionId: _id,
      edits: {
        'A|1|480': ClassPatch.diff(
          a,
          _edit(a, start: 600, kind: ClassKind.lab),
        )!,
      },
      hidden: {'B|2|540'},
      added: [_class('+1', day: 4)],
    );
    final copy = TimetableOverrides.fromJson(
      jsonDecode(jsonEncode(overrides.toJson())) as Map<String, dynamic>,
    );
    expect(jsonEncode(copy.toJson()), jsonEncode(overrides.toJson()));
    expect(copy.edits['A|1|480']!.kind, ClassKind.lab);
  });

  group('saved format', () {
    test('a file without a version is read as the current one', () {
      final overrides = TimetableOverrides.fromJson({
        'selection': _id,
        'edits': <String, dynamic>{},
        'hidden': ['B|2|540'],
        'added': <dynamic>[],
      });
      expect(overrides.hidden, {'B|2|540'});
    });

    test('a newer version is refused instead of misread', () {
      expect(
        () => TimetableOverrides.fromJson({
          'v': 2,
          'selection': _id,
          'edits': <String, dynamic>{},
          'hidden': <dynamic>[],
          'added': <dynamic>[],
        }),
        throwsFormatException,
      );
    });
  });

  group('findOverlap', () {
    test('finds a clash on the same day only', () {
      final clash = _class('C|1|540', start: 540, end: 640);
      expect(findOverlap([a, b], clash)?.key, 'A|1|480');
      expect(
        findOverlap([a, b], _class('C|2|480', day: 2, start: 480, end: 530)),
        isNull,
      );
    });

    test('back-to-back classes do not clash, nor does a class with itself', () {
      expect(findOverlap([a], _class('C|1|590', start: 590, end: 700)), isNull);
      expect(findOverlap([a], a), isNull);
    });
  });

  group('orphans', () {
    final overrides = TimetableOverrides(
      selectionId: _id,
      edits: {
        'A|1|480': const ClassPatch(name: 'Mine'),
        'GONE|1|480': const ClassPatch(name: 'Lost'),
      },
      hidden: {'B|2|540', 'ALSO-GONE|3|600'},
      added: [_class('+1', day: 5)],
    );

    test('finds changes whose class is no longer official', () {
      final orphans = findOrphans([a, b], overrides);
      expect(orphans.edits, {'GONE|1|480'});
      expect(orphans.hidden, {'ALSO-GONE|3|600'});
      expect(orphans.count, 2);
    });

    test('nothing is orphaned while every class is still official', () {
      final intact = TimetableOverrides(
        selectionId: _id,
        edits: {'A|1|480': const ClassPatch(name: 'Mine')},
        hidden: {'B|2|540'},
        added: [_class('+1', day: 5)],
      );
      expect(findOrphans([a, b], intact).isEmpty, isTrue);
    });

    test('discarding keeps the matching changes and the added classes', () {
      final cleaned = withoutOrphans([a, b], overrides);
      expect(cleaned.edits.keys.toList(), ['A|1|480']);
      expect(cleaned.hidden, {'B|2|540'});
      expect(cleaned.added.map((c) => c.key).toList(), ['+1']);
      expect(findOrphans([a, b], cleaned).isEmpty, isTrue);
    });
  });

  test('user keys are told apart from official ones', () {
    expect(isUserKey('+123'), isTrue);
    expect(isUserKey('ABC12345|1|480'), isFalse);
  });
}
