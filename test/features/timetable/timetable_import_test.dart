import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/features/timetable/timetable_share.dart';
import 'package:the_blue_pocket/features/timetable/timetable_share_actions.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../../support/harness.dart';

const _mine = (semesterId: 'S1', programme: 'CE', groupId: 'G1');
const _theirs = (semesterId: 'S2', programme: 'EE', groupId: 'G2');

ClassEntry _class(String key) => ClassEntry(
  key: key,
  day: 1,
  start: 480,
  end: 590,
  code: 'EEE',
  name: 'Circuits',
  kind: ClassKind.lecture,
  tag: 'LECTURE',
  room: 'DK 3',
);

final _index = TimetableIndex([
  SemesterEntry(
    id: 'S2',
    label: 'Semester 2',
    programmes: [
      const ProgrammeEntry(
        code: 'EE',
        file: 'ee.json',
        groups: [GroupSummary(id: 'G2', label: 'Group 2')],
      ),
    ],
  ),
]);

final _groups = [
  GroupTimetable(id: 'G2', label: 'Group 2', classes: [_class('N|1|480')]),
];

class _Seeded extends TimetableOverridesNotifier {
  final TimetableOverrides seed;

  _Seeded(this.seed);

  @override
  TimetableOverrides build() => seed;
}

class _SeededSelection extends TimetableSelectionNotifier {
  final TimetableSelection? seed;

  _SeededSelection(this.seed);

  @override
  TimetableSelection? build() => seed;
}

/// What a friend in group 2 would send: one removed class, one added.
String _friendsFile({TimetableOverrides? changes}) => encodeSharedTimetable(
  _theirs,
  changes ??
      TimetableOverrides(
        selectionId: selectionId(_theirs),
        hidden: const {'X|2|540'},
        added: [_class('+9')],
      ),
);

XFile _file(String text) =>
    XFile.fromData(Uint8List.fromList(utf8.encode(text)));

TimetableOverrides _myChanges() => TimetableOverrides(
  selectionId: selectionId(_mine),
  hidden: const {'B|2|540'},
  added: [_class('+1')],
);

Future<ProviderContainer> _open(
  WidgetTester tester,
  Future<XFile?> Function() pick, {
  bool hasCurrent = true,
}) async {
  await pumpApp(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => importTimetable(context, pick: pick),
            child: const Text('import'),
          ),
        ),
      ),
    ),
    overrides: [
      timetableIndexProvider.overrideWith((ref) async => _index),
      programmeGroupsProvider.overrideWith((ref, file) async => _groups),
      timetableOverridesProvider.overrideWith(
        () => _Seeded(
          hasCurrent ? _myChanges() : const TimetableOverrides(selectionId: ''),
        ),
      ),
      timetableSelectionProvider.overrideWith(
        () => _SeededSelection(hasCurrent ? _mine : null),
      ),
    ],
  );
  return ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
}

Future<void> _tapImport(WidgetTester tester) async {
  await tester.tap(find.text('import'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(ensureTranslationsLoaded);

  group('a good file', () {
    testWidgets('shows what is in it before changing anything', (tester) async {
      final container = await _open(tester, () async => _file(_friendsFile()));
      await _tapImport(tester);

      expect(find.text('Import this timetable?'), findsOneWidget);
      expect(find.textContaining('Group 2 · Semester 2'), findsOneWidget);
      expect(
        find.textContaining('Changes: 1. Added classes: 1.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('replaces your current timetable'),
        findsOneWidget,
      );
      expect(container.read(timetableSelectionProvider), _mine);
    });

    testWidgets('replaces the timetable and its changes on confirm', (
      tester,
    ) async {
      final container = await _open(tester, () async => _file(_friendsFile()));
      await _tapImport(tester);
      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();

      expect(container.read(timetableSelectionProvider), _theirs);
      final changes = container.read(timetableOverridesProvider);
      expect(changes.selectionId, selectionId(_theirs));
      expect(changes.hidden, {'X|2|540'});
      expect(changes.added.map((c) => c.key), ['+9']);
      expect(find.text('Timetable imported.'), findsOneWidget);
    });

    testWidgets('Cancel changes nothing', (tester) async {
      final container = await _open(tester, () async => _file(_friendsFile()));
      await _tapImport(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(container.read(timetableSelectionProvider), _mine);
      expect(
        container.read(timetableOverridesProvider).added.map((c) => c.key),
        ['+1'],
      );
      expect(find.text('Timetable imported.'), findsNothing);
    });

    testWidgets('with nothing to lose, it does not warn about replacing', (
      tester,
    ) async {
      final container = await _open(
        tester,
        () async => _file(_friendsFile()),
        hasCurrent: false,
      );
      await _tapImport(tester);

      expect(find.textContaining('replaces your current'), findsNothing);

      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();
      expect(container.read(timetableSelectionProvider), _theirs);
    });

    testWidgets('a file with just the group and no changes imports too', (
      tester,
    ) async {
      final container = await _open(
        tester,
        () async => _file(
          _friendsFile(
            changes: TimetableOverrides(selectionId: selectionId(_theirs)),
          ),
        ),
      );
      await _tapImport(tester);
      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();

      expect(container.read(timetableSelectionProvider), _theirs);
      expect(container.read(timetableOverridesProvider).isEmpty, isTrue);
    });
  });

  group('nothing changes when', () {
    Future<void> expectRefused(
      WidgetTester tester,
      Future<XFile?> Function() pick,
      String message,
    ) async {
      final container = await _open(tester, pick);
      await _tapImport(tester);

      expect(find.text(message), findsOneWidget);
      expect(find.text('Import this timetable?'), findsNothing);
      expect(container.read(timetableSelectionProvider), _mine);
      expect(
        container.read(timetableOverridesProvider).added.map((c) => c.key),
        ['+1'],
      );
    }

    testWidgets('the person backs out of the file picker', (tester) async {
      final container = await _open(tester, () async => null);
      await _tapImport(tester);

      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(container.read(timetableSelectionProvider), _mine);
    });

    testWidgets('the file is not a timetable', (tester) async {
      await expectRefused(
        tester,
        () async => _file('just some notes'),
        "That file isn't a Blue Pocket timetable.",
      );
    });

    testWidgets('the file is not text at all', (tester) async {
      await expectRefused(
        tester,
        () async =>
            XFile.fromData(Uint8List.fromList([0xFF, 0xFE, 0xFD, 0x80])),
        "That file isn't a Blue Pocket timetable.",
      );
    });

    testWidgets('the file is too large', (tester) async {
      await expectRefused(
        tester,
        () async => XFile.fromData(Uint8List(kShareMaxBytes + 1)),
        'That file is too large to be a timetable.',
      );
    });

    testWidgets('it came from a newer version of the app', (tester) async {
      final newer = (jsonDecode(_friendsFile()) as Map<String, dynamic>)
        ..['v'] = 2;
      await expectRefused(
        tester,
        () async => _file(jsonEncode(newer)),
        'That timetable was made with a newer version of the app. '
        'Update the app and try again.',
      );
    });

    testWidgets('its group is not in this version of the app', (tester) async {
      final unknown = encodeSharedTimetable((
        semesterId: 'S9',
        programme: 'EE',
        groupId: 'G2',
      ), TimetableOverrides(selectionId: 'S9|EE|G2'));
      await expectRefused(
        tester,
        () async => _file(unknown),
        "This app doesn't have that group's timetable. "
        'Update the app and try again.',
      );
    });

    testWidgets('its group is missing from a programme we do have', (
      tester,
    ) async {
      final missing = encodeSharedTimetable((
        semesterId: 'S2',
        programme: 'EE',
        groupId: 'G7',
      ), TimetableOverrides(selectionId: 'S2|EE|G7'));
      await expectRefused(
        tester,
        () async => _file(missing),
        "This app doesn't have that group's timetable. "
        'Update the app and try again.',
      );
    });

    testWidgets('an edit would leave a class that cannot be shown', (
      tester,
    ) async {
      final broken = TimetableOverrides(
        selectionId: selectionId(_theirs),
        edits: {'N|1|480': const ClassPatch(end: 400)},
      );
      await expectRefused(
        tester,
        () async => _file(_friendsFile(changes: broken)),
        "That timetable file is damaged or has values the app can't use.",
      );
    });

    testWidgets('reading the file fails', (tester) async {
      await expectRefused(
        tester,
        () async => throw Exception('permission denied'),
        "Couldn't read that file.",
      );
    });
  });
}
