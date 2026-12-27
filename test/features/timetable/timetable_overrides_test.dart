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

  group('choosing another group', () {
    final edited = _edit(a, room: 'DK 9');
    final mine = _class('+1');
    final overrides = TimetableOverrides(
      selectionId: _id,
      edits: {a.key: ClassPatch.diff(a, edited)!},
      hidden: {'B|2|540', 'C|3|600'},
      added: [mine],
    );

    test('only edits and removals are bound to the group', () {
      expect(overrides.groupBoundCount, 3);
      expect(const TimetableOverrides(selectionId: _id).groupBoundCount, 0);
    });

    test('the same group keeps everything', () {
      expect(identical(overrides.forSelection(_id), overrides), isTrue);
    });

    test('another group drops edits and removals but keeps added classes', () {
      final other = overrides.forSelection('other');
      expect(other.selectionId, 'other');
      expect(other.edits, isEmpty);
      expect(other.hidden, isEmpty);
      expect(other.added, [mine]);
    });

    test('added classes still show in the other group', () {
      final other = overrides.forSelection('other');
      expect(applyOverrides([a], other).map((c) => c.key), [a.key, mine.key]);
    });
  });

  group('changedFields', () {
    test('lists only the fields that differ', () {
      final mine = _edit(a, room: 'DK 9', start: 540, end: 650);
      expect(changedFields(a, mine), [ClassField.room, ClassField.time]);
    });

    test('a cleared room differs, an unset one does not', () {
      expect(changedFields(a, _edit(a, room: null)), [ClassField.room]);
      final noRoom = ClassEntry(
        key: 'N|1|480',
        day: 1,
        start: 480,
        end: 590,
        code: 'N',
        name: 'Circuits',
        kind: ClassKind.lecture,
      );
      expect(changedFields(noRoom, noRoom), isEmpty);
    });

    test('reports the name, day and kind', () {
      final mine = _edit(a, name: 'Maths', day: 2, kind: ClassKind.lab);
      expect(changedFields(a, mine), [
        ClassField.name,
        ClassField.day,
        ClassField.kind,
      ]);
    });
  });

  group('summarizeChanges', () {
    final b = _class('B|2|540', day: 2, start: 540, end: 650);
    final official = [a, b];

    test('is empty when nothing was changed', () {
      expect(
        summarizeChanges(
          official,
          const TimetableOverrides(selectionId: _id),
        ).isEmpty,
        isTrue,
      );
    });

    test('lists edited, removed and added classes in week order', () {
      final late = _class('C|1|900', day: 1, start: 900, end: 1000);
      final early = _class('D|1|420', day: 1, start: 420, end: 470);
      final both = [a, b, late, early];
      final overrides = TimetableOverrides(
        selectionId: _id,
        edits: {
          late.key: ClassPatch.diff(late, _edit(late, room: 'DK 9'))!,
          a.key: ClassPatch.diff(a, _edit(a, room: 'DK 1'))!,
        },
        hidden: {b.key, early.key},
        added: [
          _class('+2', day: 3, start: 480, end: 540),
          _class('+1', day: 1, start: 480, end: 540),
        ],
      );
      final summary = summarizeChanges(both, overrides);
      expect(summary.edited.map((e) => e.official.key), [a.key, late.key]);
      expect(summary.removed.map((c) => c.key), [early.key, b.key]);
      expect(summary.added.map((c) => c.key), ['+1', '+2']);
      expect(summary.count, 6);
    });

    test('pairs each edit with its official class and changed fields', () {
      final overrides = TimetableOverrides(
        selectionId: _id,
        edits: {a.key: ClassPatch.diff(a, _edit(a, room: 'DK 9'))!},
      );
      final change = summarizeChanges(official, overrides).edited.single;
      expect(change.official.room, 'DK 3');
      expect(change.mine.room, 'DK 9');
      expect(change.fields, [ClassField.room]);
      expect(change.officialChanged, isFalse);
    });

    test('ignores changes to classes the official data no longer has', () {
      final gone = _class('X|4|600', day: 4, start: 600, end: 700);
      final overrides = TimetableOverrides(
        selectionId: _id,
        edits: {gone.key: ClassPatch.diff(gone, _edit(gone, room: 'DK 9'))!},
        hidden: {'Y|5|600'},
      );
      expect(summarizeChanges(official, overrides).isEmpty, isTrue);
    });

    test('flags an edit whose official class changed since', () {
      final patch = ClassPatch.diff(a, _edit(a, room: 'DK 9'))!;
      final moved = _edit(a, room: 'DK 5');
      final overrides = TimetableOverrides(
        selectionId: _id,
        edits: {a.key: patch},
      );
      final change = summarizeChanges([moved, b], overrides).edited.single;
      expect(change.officialChanged, isTrue);
      expect(change.official.room, 'DK 5');
      expect(change.mine.room, 'DK 9');
    });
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

  group('official changes under an edit', () {
    test('an edit remembers the official value of what it changed', () {
      final patch = ClassPatch.diff(a, _edit(a, room: 'LAB 1'))!;
      expect(patch.base, {'room': 'DK 3'});
      expect(patch.toJson(), {'room': 'LAB 1'});
    });

    test('a cleared room is remembered as the official room', () {
      final patch = ClassPatch.diff(a, _edit(a, room: null))!;
      expect(patch.base, {'room': 'DK 3'});
    });

    test('it is stale only when a field the person changed moved', () {
      final patch = ClassPatch.diff(a, _edit(a, room: 'LAB 1'))!;
      expect(patch.isStale(a), isFalse);
      expect(patch.isStale(_edit(a, room: 'DK 9')), isTrue);
      // An official update that matches the person's edit is not drift.
      expect(patch.isStale(_edit(a, room: 'LAB 1')), isFalse);
      // A field the person left alone already follows the official update.
      expect(patch.isStale(_edit(a, name: 'Renamed')), isFalse);
    });

    test('edits saved before this was recorded are never reported', () {
      const old = ClassPatch(room: 'LAB 1');
      expect(old.isStale(_edit(a, room: 'DK 9')), isFalse);
    });

    test('the remembered values survive a JSON round trip', () {
      final overrides = TimetableOverrides(
        selectionId: _id,
        edits: {'A|1|480': ClassPatch.diff(a, _edit(a, room: 'LAB 1'))!},
      );
      final copy = TimetableOverrides.fromJson(
        jsonDecode(jsonEncode(overrides.toJson())) as Map<String, dynamic>,
      );
      expect(copy.edits['A|1|480']!.base, {'room': 'DK 3'});
      expect(copy.edits['A|1|480']!.isStale(_edit(a, room: 'DK 9')), isTrue);
    });

    test('findDrifted lists edited classes whose official version moved', () {
      final overrides = TimetableOverrides(
        selectionId: _id,
        edits: {
          'A|1|480': ClassPatch.diff(a, _edit(a, room: 'LAB 1'))!,
          'GONE|1|480': const ClassPatch(room: 'X', base: {'room': 'Y'}),
        },
      );
      expect(findDrifted([a, b], overrides), isEmpty);
      expect(findDrifted([_edit(a, room: 'DK 9'), b], overrides), {'A|1|480'});
    });

    test('keeping the edit makes it current again', () {
      final moved = _edit(a, room: 'DK 9');
      final patch = ClassPatch.diff(a, _edit(a, room: 'LAB 1'))!;
      final kept = patch.withBase(moved);
      expect(kept.isStale(moved), isFalse);
      expect(kept.apply(moved).room, 'LAB 1');
    });
  });

  test('user keys are told apart from official ones', () {
    expect(isUserKey('+123'), isTrue);
    expect(isUserKey('ABC12345|1|480'), isFalse);
  });

  group('switchImpact', () {
    const old = (semesterId: 'S1', programme: 'P', groupId: 'G1');
    const otherGroup = (semesterId: 'S1', programme: 'P', groupId: 'G2');
    const otherSemester = (semesterId: 'S2', programme: 'P', groupId: 'G1');
    final both = TimetableOverrides(
      selectionId: selectionId(old),
      hidden: const {'B|2|540'},
      added: [_class('+1')],
    );
    final addedOnly = TimetableOverrides(
      selectionId: selectionId(old),
      added: [_class('+1')],
    );
    final editsOnly = TimetableOverrides(
      selectionId: selectionId(old),
      hidden: const {'B|2|540'},
    );

    test(
      'another group or semester with added classes offers to keep them',
      () {
        for (final next in [otherGroup, otherSemester]) {
          final impact = switchImpact(next: next, overrides: both);

          expect(impact.offersKeepAdded, isTrue);
          expect(impact.groupBound, 1);
          expect(impact.needsConfirm, isTrue);
        }
      },
    );

    test('added classes alone still ask', () {
      final impact = switchImpact(next: otherGroup, overrides: addedOnly);

      expect(impact.offersKeepAdded, isTrue);
      expect(impact.groupBound, 0);
      expect(impact.needsConfirm, isTrue);
    });

    test('edits alone need the plain confirmation', () {
      final impact = switchImpact(next: otherGroup, overrides: editsOnly);

      expect(impact.needsConfirm, isTrue);
      expect(impact.offersKeepAdded, isFalse);
    });

    test('nothing saved asks nothing', () {
      final impact = switchImpact(
        next: otherGroup,
        overrides: TimetableOverrides(selectionId: selectionId(old)),
      );

      expect(impact.needsConfirm, isFalse);
    });

    test('choosing what is already saved changes nothing', () {
      final impact = switchImpact(next: old, overrides: both);

      expect(impact.groupBound, 0);
      expect(impact.offersKeepAdded, isFalse);
      expect(impact.needsConfirm, isFalse);
    });
  });
}
