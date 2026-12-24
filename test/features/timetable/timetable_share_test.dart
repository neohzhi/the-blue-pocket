import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/features/timetable/timetable_share.dart';

const _selection = (semesterId: 'S1', programme: 'CE', groupId: 'G1');

ClassEntry _class(String key, {int day = 1, int start = 480, int end = 590}) =>
    ClassEntry(
      key: key,
      day: day,
      start: start,
      end: end,
      code: 'EEE',
      name: 'Circuits',
      kind: ClassKind.lecture,
      tag: 'LECTURE',
      room: 'DK 3',
    );

TimetableOverrides _changes() => TimetableOverrides(
  selectionId: selectionId(_selection),
  edits: {
    'A|1|480': ClassPatch.diff(
      _class('A|1|480'),
      _class('A|1|480').withDetails(
        name: 'Circuits II',
        room: 'DK 9',
        day: 1,
        start: 480,
        end: 590,
        kind: ClassKind.lecture,
      ),
    )!,
  },
  hidden: const {'B|2|540'},
  added: [_class('+1', day: 3)],
);

Map<String, dynamic> _file({
  Object? selection,
  Object? changes,
  Object? v = kShareVersion,
  Object? app = kShareApp,
  Object? kind = kShareKind,
}) => {
  'app': app,
  'kind': kind,
  'v': v,
  'selection':
      selection ?? {'semesterId': 'S1', 'programme': 'CE', 'groupId': 'G1'},
  'changes': changes ?? _changes().toJson(),
};

TimetableShareProblem _problem(Object file) {
  try {
    decodeSharedTimetable(file is String ? file : jsonEncode(file));
  } on TimetableShareException catch (e) {
    return e.problem;
  }
  fail('Expected the file to be refused');
}

Map<String, dynamic> _changesJson({
  List<Object?>? added,
  Map<String, Object?>? edits,
  List<Object?>? hidden,
  String selection = 'S1|CE|G1',
  Object? v = kOverridesVersion,
}) => {
  'v': v,
  'selection': selection,
  'edits': edits ?? <String, Object?>{},
  'hidden': hidden ?? <Object?>[],
  'added': added ?? <Object?>[],
};

void main() {
  group('round trip', () {
    test('keeps the group and every kind of change', () {
      final back = decodeSharedTimetable(
        encodeSharedTimetable(_selection, _changes()),
      );

      expect(back.selection, _selection);
      expect(
        jsonEncode(back.changes.toJson()),
        jsonEncode(_changes().toJson()),
      );
    });

    test('a group with no changes is still a valid file', () {
      final back = decodeSharedTimetable(
        encodeSharedTimetable(
          _selection,
          TimetableOverrides(selectionId: selectionId(_selection)),
        ),
      );

      expect(back.selection, _selection);
      expect(back.changes.isEmpty, isTrue);
    });

    test('changes saved for another group share only the added classes', () {
      final other = TimetableOverrides(
        selectionId: 'S9|XX|G9',
        hidden: const {'B|2|540'},
        added: [_class('+1')],
      );
      final back = decodeSharedTimetable(
        encodeSharedTimetable(_selection, other),
      );

      expect(back.changes.hidden, isEmpty);
      expect(back.changes.added.map((c) => c.key), ['+1']);
      expect(back.changes.selectionId, selectionId(_selection));
    });

    test('the file holds nothing but the timetable', () {
      final json = jsonDecode(
        encodeSharedTimetable(_selection, _changes()),
      ) as Map<String, dynamic>;

      expect(json.keys.toSet(), {'app', 'kind', 'v', 'selection', 'changes'});
    });
  });

  group('files that are not ours', () {
    test('text that is not JSON', () {
      for (final text in ['', 'hello', '{', 'null', '[]', '12', '<html>']) {
        expect(
          _problem(text),
          TimetableShareProblem.notATimetable,
          reason: text,
        );
      }
    });

    test('JSON with another app or kind marker', () {
      expect(
        _problem(_file(app: 'other')),
        TimetableShareProblem.notATimetable,
      );
      expect(
        _problem(_file(kind: 'calendar')),
        TimetableShareProblem.notATimetable,
      );
      expect(_problem({'hello': 1}), TimetableShareProblem.notATimetable);
    });

    test('a file over the size limit', () {
      expect(
        _problem('x' * (kShareMaxBytes + 1)),
        TimetableShareProblem.tooLarge,
      );
    });
  });

  group('versions', () {
    test('a newer file is refused as newer, not as broken', () {
      expect(_problem(_file(v: 2)), TimetableShareProblem.newerVersion);
      expect(
        _problem(_file(changes: _changesJson(v: kOverridesVersion + 1))),
        TimetableShareProblem.newerVersion,
      );
    });

    test('a missing or nonsense version is invalid', () {
      for (final v in [null, 0, -1, '1', 1.5]) {
        expect(
          _problem(_file(v: v)),
          TimetableShareProblem.invalid,
          reason: '$v',
        );
      }
    });
  });

  group('malformed content is invalid, never a crash', () {
    test('selection', () {
      for (final selection in [
        null,
        'S1|CE|G1',
        <String, Object?>{},
        {'semesterId': 'S1', 'programme': 'CE'},
        {'semesterId': 'S1', 'programme': 'CE', 'groupId': 7},
        {'semesterId': '', 'programme': 'CE', 'groupId': 'G1'},
        {'semesterId': 'S1', 'programme': 'C|E', 'groupId': 'G1'},
        {'semesterId': 'S' * 101, 'programme': 'CE', 'groupId': 'G1'},
      ]) {
        final file = _file()..['selection'] = selection;
        expect(
          _problem(file),
          TimetableShareProblem.invalid,
          reason: '$selection',
        );
      }
    });

    test('changes of the wrong shape', () {
      for (final changes in [
        null,
        'text',
        <Object?>[],
        {'v': 1},
        _changesJson(edits: {'A|1|480': 'x'}),
        _changesJson(hidden: [1, 2]),
        _changesJson(added: ['x']),
        _changesJson(added: [<String, Object?>{}]),
        _changesJson(
          edits: {
            'A|1|480': {'day': 1.5},
          },
        ),
      ]) {
        final file = _file()..['changes'] = changes;
        expect(
          _problem(file),
          TimetableShareProblem.invalid,
          reason: '$changes',
        );
      }
    });

    test('changes that belong to another group than the file says', () {
      expect(
        _problem(_file(changes: _changesJson(selection: 'S9|XX|G9'))),
        TimetableShareProblem.invalid,
      );
    });

    test('whatever the input, only our exception comes out', () {
      for (final text in [
        '{"app":"the_blue_pocket","kind":"timetable","v":1}',
        '{"app":"the_blue_pocket","kind":"timetable","v":1,"selection":[]}',
        '{"app":"the_blue_pocket","kind":"timetable","v":1,"selection":{},"changes":{}}',
        '{"app":"the_blue_pocket","kind":"timetable","v":"x"}',
        '\u0000\u0001',
      ]) {
        expect(
          () => decodeSharedTimetable(text),
          throwsA(isA<TimetableShareException>()),
          reason: text,
        );
      }
    });
  });

  group('added classes', () {
    Map<String, Object?> added(
      String key, {
      int day = 1,
      int start = 480,
      int end = 590,
      String name = 'Circuits',
      String? room = 'DK 3',
    }) => {
      'key': key,
      'day': day,
      'start': start,
      'end': end,
      'code': '',
      'name': name,
      'kind': 'lecture',
      'tag': null,
      'room': room,
    };

    TimetableShareProblem refused(List<Object?> list) =>
        _problem(_file(changes: _changesJson(added: list)));

    test('one that is fine is accepted', () {
      final back = decodeSharedTimetable(
        jsonEncode(_file(changes: _changesJson(added: [added('+1')]))),
      );

      expect(back.changes.added.single.key, '+1');
    });

    test('a key that could collide with an official class', () {
      expect(refused([added('A|1|480')]), TimetableShareProblem.invalid);
    });

    test('duplicate keys', () {
      expect(
        refused([added('+1'), added('+1')]),
        TimetableShareProblem.invalid,
      );
    });

    test('times and days outside a real day', () {
      for (final a in [
        added('+1', day: 0),
        added('+1', day: 8),
        added('+1', start: -1),
        added('+1', start: 600, end: 600),
        added('+1', start: 700, end: 600),
        added('+1', end: 1441),
      ]) {
        expect(refused([a]), TimetableShareProblem.invalid, reason: '$a');
      }
    });

    test('an empty or oversized name or room', () {
      expect(refused([added('+1', name: '  ')]), TimetableShareProblem.invalid);
      expect(
        refused([added('+1', name: 'x' * 121)]),
        TimetableShareProblem.invalid,
      );
      expect(
        refused([added('+1', room: 'x' * 121)]),
        TimetableShareProblem.invalid,
      );
    });

    test('accepts a 98-character official room name and trims blank rooms', () {
      final longRoom =
          'FKTM - A3 (C) - MAKMAL ERGONOMIK & METROLOGI - MAKMAL PENGUKURAN (CMM, SEM, HARDNESS, S.ROUGHNESS)';
      final decoded = decodeSharedTimetable(
        jsonEncode(
          _file(
            changes: _changesJson(
              added: [
                added('+1', room: longRoom),
                added('+2', room: '   '),
              ],
            ),
          ),
        ),
      );
      expect(decoded.changes.added[0].room, longRoom);
      expect(decoded.changes.added[1].room, isNull);
    });

    test('changesApplySanely rejects insane edits even when hidden', () {
      final official = [
        ClassEntry(
          key: 'A|1|600',
          day: 1,
          start: 600,
          end: 720,
          code: 'A',
          name: 'Signals',
          kind: ClassKind.lecture,
        ),
      ];
      final changes = TimetableOverrides(
        selectionId: 's|p|g',
        edits: {'A|1|600': const ClassPatch(end: 300)},
        hidden: {'A|1|600'},
      );
      expect(changesApplySanely(official, changes), isFalse);
    });

    test('too many', () {
      final many = [for (var i = 0; i < 201; i++) added('+$i')];

      expect(refused(many), TimetableShareProblem.invalid);
    });
  });

  group('edits and removals', () {
    TimetableShareProblem refused({
      Map<String, Object?>? edits,
      List<Object?>? hidden,
    }) => _problem(
      _file(
        changes: _changesJson(edits: edits, hidden: hidden),
      ),
    );

    test('a valid edit is accepted', () {
      final back = decodeSharedTimetable(
        jsonEncode(
          _file(
            changes: _changesJson(
              edits: {
                'A|1|480': {
                  'room': 'DK 9',
                  'base': {'room': 'DK 3'},
                },
              },
            ),
          ),
        ),
      );

      expect(back.changes.edits['A|1|480']?.room, 'DK 9');
    });

    test('keys that look like an added class', () {
      expect(
        refused(
          edits: {
            '+1': {'room': 'x'},
          },
        ),
        TimetableShareProblem.invalid,
      );
      expect(refused(hidden: ['+1']), TimetableShareProblem.invalid);
    });

    test('values outside a real day', () {
      for (final patch in [
        {'day': 9},
        {'start': 2000},
        {'end': 0},
        {'start': 600, 'end': 500},
        {'name': ''},
        {'name': 'x' * 121},
      ]) {
        expect(
          refused(edits: {'A|1|480': patch}),
          TimetableShareProblem.invalid,
          reason: '$patch',
        );
      }
    });

    test('a base that is not plain field values', () {
      for (final base in [
        {'unknown': 'x'},
        {
          'room': {'nested': 1},
        },
        {'room': 'x' * 121},
      ]) {
        expect(
          refused(
            edits: {
              'A|1|480': {'room': 'DK 9', 'base': base},
            },
          ),
          TimetableShareProblem.invalid,
          reason: '$base',
        );
      }
    });

    test('too many', () {
      expect(
        refused(hidden: [for (var i = 0; i < 501; i++) 'K|1|$i']),
        TimetableShareProblem.invalid,
      );
    });
  });

  group('changesApplySanely', () {
    final official = [_class('A|1|480')];

    test('an ordinary edit is fine', () {
      final changes = TimetableOverrides(
        selectionId: selectionId(_selection),
        edits: {'A|1|480': const ClassPatch(room: 'DK 9')},
      );

      expect(changesApplySanely(official, changes), isTrue);
    });

    test('an end time before the official start breaks the class', () {
      final changes = TimetableOverrides(
        selectionId: selectionId(_selection),
        edits: {'A|1|480': const ClassPatch(end: 400)},
      );

      expect(changesApplySanely(official, changes), isFalse);
    });

    test('removals and changes to unknown classes do no harm', () {
      final changes = TimetableOverrides(
        selectionId: selectionId(_selection),
        hidden: const {'A|1|480', 'Z|9|1'},
        edits: {'Q|1|1': const ClassPatch(end: 1)},
      );

      expect(changesApplySanely(official, changes), isTrue);
    });
  });
}
