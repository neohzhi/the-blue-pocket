import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';

const _groupA = (semesterId: 'S1', programme: 'P1', groupId: 'G1');
const _groupB = (semesterId: 'S1', programme: 'P1', groupId: 'G2');
const _nextSemester = (semesterId: 'S2', programme: 'P1', groupId: 'G1');

ClassEntry _class(String key, {int day = 1, String room = 'DK 3'}) =>
    ClassEntry(
      key: key,
      day: day,
      start: 480,
      end: 590,
      code: 'A',
      name: 'Circuits',
      kind: ClassKind.lecture,
      tag: 'LECTURE',
      room: room,
    );

void main() {
  final official = _class('A|1|480');
  final added = _class('+1', day: 3);

  late ProviderContainer container;

  Future<TimetableOverridesNotifier> startInGroupA() async {
    SharedPreferences.setMockInitialValues({});
    container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(timetableSelectionProvider.notifier).select(_groupA);
    return container.read(timetableOverridesProvider.notifier);
  }

  Future<void> makeChanges(TimetableOverridesNotifier notifier) async {
    await notifier.saveEdit(official, _class('A|1|480', room: 'DK 9'));
    await notifier.hide('B|2|540');
    await notifier.saveAdded(added);
  }

  test(
    'choosing another group deletes edits and removals, keeps added',
    () async {
      final notifier = await startInGroupA();
      await makeChanges(notifier);

      await notifier.discardForSelection(_groupB);

      final state = container.read(timetableOverridesProvider);
      expect(state.selectionId, selectionId(_groupB));
      expect(state.edits, isEmpty);
      expect(state.hidden, isEmpty);
      expect(state.added.map((c) => c.key), [added.key]);
    },
  );

  test('what is kept is saved, and survives a restart', () async {
    final notifier = await startInGroupA();
    await makeChanges(notifier);
    await notifier.discardForSelection(_groupB);

    final restarted = ProviderContainer();
    addTearDown(restarted.dispose);
    await restarted.read(timetableOverridesProvider.notifier).load();

    final state = restarted.read(timetableOverridesProvider);
    expect(state.selectionId, selectionId(_groupB));
    expect(state.added.map((c) => c.key), [added.key]);
    expect(state.edits, isEmpty);
  });

  test('choosing the same group changes nothing', () async {
    final notifier = await startInGroupA();
    await makeChanges(notifier);
    final before = container.read(timetableOverridesProvider);

    await notifier.discardForSelection(_groupA);

    expect(container.read(timetableOverridesProvider), same(before));
  });

  test('a new edit in the other group starts clean but keeps added', () async {
    final notifier = await startInGroupA();
    await makeChanges(notifier);
    await container.read(timetableSelectionProvider.notifier).select(_groupB);

    await notifier.hide('X|4|600');

    final state = container.read(timetableOverridesProvider);
    expect(state.selectionId, selectionId(_groupB));
    expect(state.hidden, {'X|4|600'});
    expect(state.edits, isEmpty);
    expect(state.added.map((c) => c.key), [added.key]);
  });

  test('can drop the added classes too when asked', () async {
    final notifier = await startInGroupA();
    await makeChanges(notifier);

    await notifier.discardForSelection(_nextSemester, keepAdded: false);

    final state = container.read(timetableOverridesProvider);
    expect(state.selectionId, selectionId(_nextSemester));
    expect(state.isEmpty, isTrue);
  });

  group('replaceTimetable', () {
    final theirs = TimetableOverrides(
      selectionId: selectionId(_groupB),
      hidden: const {'X|2|540'},
      added: [_class('+9', day: 4)],
    );

    test(
      'sets the group and its changes together, dropping the old ones',
      () async {
        final notifier = await startInGroupA();
        await makeChanges(notifier);

        await notifier.replaceTimetable(_groupB, theirs);

        expect(container.read(timetableSelectionProvider), _groupB);
        final state = container.read(timetableOverridesProvider);
        expect(state.selectionId, selectionId(_groupB));
        expect(state.edits, isEmpty);
        expect(state.hidden, {'X|2|540'});
        expect(state.added.map((c) => c.key), ['+9']);
      },
    );

    test(
      'both are already in place when the call returns, before any write',
      () async {
        final notifier = await startInGroupA();
        await makeChanges(notifier);

        final done = notifier.replaceTimetable(_groupB, theirs);

        expect(container.read(timetableSelectionProvider), _groupB);
        expect(
          container.read(timetableOverridesProvider).selectionId,
          selectionId(_groupB),
        );
        await done;
      },
    );

    test('is what the app finds after a restart', () async {
      final notifier = await startInGroupA();
      await makeChanges(notifier);
      await notifier.replaceTimetable(_groupB, theirs);

      final restarted = ProviderContainer();
      addTearDown(restarted.dispose);
      await restarted.read(timetableSelectionProvider.notifier).load();
      await restarted.read(timetableOverridesProvider.notifier).load();

      expect(restarted.read(timetableSelectionProvider), _groupB);
      final state = restarted.read(timetableOverridesProvider);
      expect(state.hidden, {'X|2|540'});
      expect(state.added.map((c) => c.key), ['+9']);
      expect(state.edits, isEmpty);
    });

    test(
      'importing the group already chosen still replaces its changes',
      () async {
        final notifier = await startInGroupA();
        await makeChanges(notifier);
        final same = TimetableOverrides(
          selectionId: selectionId(_groupA),
          hidden: const {'Y|1|600'},
        );

        await notifier.replaceTimetable(_groupA, same);

        final state = container.read(timetableOverridesProvider);
        expect(state.hidden, {'Y|1|600'});
        expect(state.edits, isEmpty);
        expect(state.added, isEmpty);
      },
    );

    test(
      'an app stopped between the two writes is left in a usable state',
      () async {
        // The changes reached the disk, the new group did not.
        SharedPreferences.setMockInitialValues({
          'timetable_semester': _groupA.semesterId,
          'timetable_programme': _groupA.programme,
          'timetable_group': _groupA.groupId,
          'timetable_edits': jsonEncode(theirs.toJson()),
        });
        final restarted = ProviderContainer();
        addTearDown(restarted.dispose);
        await restarted.read(timetableSelectionProvider.notifier).load();
        await restarted.read(timetableOverridesProvider.notifier).load();
        final notifier = restarted.read(timetableOverridesProvider.notifier);

        // Still the old group; the other group's removals do not apply to it.
        expect(restarted.read(timetableSelectionProvider), _groupA);
        await notifier.hide('K|1|480');
        final state = restarted.read(timetableOverridesProvider);
        expect(state.selectionId, selectionId(_groupA));
        expect(state.hidden, {'K|1|480'});
      },
    );
  });

  test(
    'keepDrifted prunes edits that converged with official updates',
    () async {
      final notifier = await startInGroupA();
      final official = _class('A|1|480', room: 'DK 3');
      final edited = official.withDetails(
        name: official.name,
        room: 'LAB 1',
        day: official.day,
        start: official.start,
        end: official.end,
        kind: official.kind,
      );
      await notifier.saveEdit(official, edited);
      expect(container.read(timetableOverridesProvider).edits, hasLength(1));

      // Official timetable catches up to the user's exact edit.
      final converged = official.withDetails(
        name: official.name,
        room: 'LAB 1',
        day: official.day,
        start: official.start,
        end: official.end,
        kind: official.kind,
      );
      await notifier.keepDrifted([converged]);
      expect(container.read(timetableOverridesProvider).edits, isEmpty);
    },
  );
}
