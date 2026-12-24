import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/features/timetable/timetable_picker_screen.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../../support/harness.dart';

/// Starts with saved changes, as if loaded from the phone.
class _Seeded extends TimetableOverridesNotifier {
  final TimetableOverrides seed;

  _Seeded(this.seed);

  @override
  TimetableOverrides build() => seed;
}

ClassEntry _class(String key, {String room = 'DK 3'}) => ClassEntry(
  key: key,
  day: 1,
  start: 480,
  end: 590,
  code: 'EEE',
  name: 'Circuits',
  kind: ClassKind.lecture,
  tag: 'LECTURE',
  room: room,
);

const _newSelection = (semesterId: 'S2', programme: 'EE', groupId: 'G2');
const _oldSelection = (semesterId: 'S1', programme: 'CE', groupId: 'G1');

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

final _official = _class('A|1|480');
final _mine = _class('+1');

TimetableOverrides _saved({bool edits = true}) => TimetableOverrides(
  selectionId: selectionId(_oldSelection),
  edits: edits
      ? {
          _official.key: ClassPatch.diff(
            _official,
            _class('A|1|480', room: 'DK 9'),
          )!,
        }
      : const {},
  hidden: edits ? const {'B|2|540'} : const {},
  added: [_mine],
);

/// Opens the picker and walks to the preview of the new group.
Future<ProviderContainer> _openPreview(
  WidgetTester tester,
  TimetableOverrides saved,
) async {
  await pumpApp(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const TimetablePickerScreen(),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
    overrides: [
      timetableIndexProvider.overrideWith((ref) async => _index),
      programmeGroupsProvider.overrideWith((ref, file) async => _groups),
      timetableOverridesProvider.overrideWith(() => _Seeded(saved)),
    ],
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(TimetablePickerScreen)),
  );
  for (final label in ['Semester 2', 'EE', 'Group 2']) {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }
  return container;
}

void main() {
  setUpAll(ensureTranslationsLoaded);

  Future<void> useTimetable(WidgetTester tester) async {
    await tester.tap(find.text('Use this timetable'));
    await tester.pumpAndSettle();
  }

  bool ticked(WidgetTester tester) =>
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value ??
      false;

  group('with edits and added classes', () {
    testWidgets('one dialog covers the deletion and the choice', (
      tester,
    ) async {
      await _openPreview(tester, _saved());
      await useTimetable(tester);

      expect(find.text('Switch timetable?'), findsOneWidget);
      expect(
        find.text(
          "Your edits and removed classes for this timetable will be deleted (2). This can't be undone.",
        ),
        findsOneWidget,
      );
      expect(find.text('Keep my added classes (1)'), findsOneWidget);
      expect(ticked(tester), isTrue);
    });

    testWidgets('deletes edits and removals, keeps added when ticked', (
      tester,
    ) async {
      final container = await _openPreview(tester, _saved());
      await useTimetable(tester);
      await tester.tap(find.text('Switch and delete'));
      await tester.pumpAndSettle();

      final overrides = container.read(timetableOverridesProvider);
      expect(container.read(timetableSelectionProvider), _newSelection);
      expect(overrides.edits, isEmpty);
      expect(overrides.hidden, isEmpty);
      expect(overrides.added.map((c) => c.key), [_mine.key]);
    });

    testWidgets('also removes the added classes when unticked', (tester) async {
      final container = await _openPreview(tester, _saved());
      await useTimetable(tester);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      await tester.tap(find.text('Switch and delete'));
      await tester.pumpAndSettle();

      expect(container.read(timetableOverridesProvider).isEmpty, isTrue);
    });

    testWidgets('Cancel leaves the old timetable and its changes alone', (
      tester,
    ) async {
      final container = await _openPreview(tester, _saved());
      final before = container.read(timetableOverridesProvider);
      await useTimetable(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(container.read(timetableOverridesProvider), same(before));
      expect(container.read(timetableSelectionProvider), isNull);
    });
  });

  group('with only added classes', () {
    testWidgets('asks whether to keep them, ticked by default', (tester) async {
      await _openPreview(tester, _saved(edits: false));
      await useTimetable(tester);

      expect(find.text('Switch timetable?'), findsOneWidget);
      expect(find.text('Keep my added classes (1)'), findsOneWidget);
      expect(ticked(tester), isTrue);
    });

    testWidgets('added-only dialog has no body line', (tester) async {
      await _openPreview(tester, _saved(edits: false));
      await useTimetable(tester);

      final texts = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(Dialog),
              matching: find.byType(Text),
            ),
          )
          .map((w) => w.data)
          .toList();
      expect(texts, [
        'Switch timetable?',
        'Keep my added classes (1)',
        'Cancel',
        'Switch',
      ]);
    });

    testWidgets('keeps them when left ticked', (tester) async {
      final container = await _openPreview(tester, _saved(edits: false));
      await useTimetable(tester);
      await tester.tap(find.text('Switch'));
      await tester.pumpAndSettle();

      expect(container.read(timetableSelectionProvider), _newSelection);
      expect(
        container.read(timetableOverridesProvider).added.map((c) => c.key),
        [_mine.key],
      );
    });

    testWidgets('removes them when unticked', (tester) async {
      final container = await _openPreview(tester, _saved(edits: false));
      await useTimetable(tester);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      await tester.tap(find.text('Switch'));
      await tester.pumpAndSettle();

      expect(container.read(timetableSelectionProvider), _newSelection);
      expect(container.read(timetableOverridesProvider).added, isEmpty);
    });
  });

  testWidgets('edits without added classes get the plain confirmation', (
    tester,
  ) async {
    final container = await _openPreview(
      tester,
      TimetableOverrides(
        selectionId: selectionId(_oldSelection),
        hidden: const {'B|2|540'},
      ),
    );
    await useTimetable(tester);

    expect(find.text('Switch timetable?'), findsOneWidget);
    expect(
      find.text(
        "Your edits and removed classes for this timetable will be deleted (1). This can't be undone.",
      ),
      findsOneWidget,
    );
    expect(find.byType(CheckboxListTile), findsNothing);

    await tester.tap(find.text('Switch and delete'));
    await tester.pumpAndSettle();
    expect(container.read(timetableSelectionProvider), _newSelection);
    expect(container.read(timetableOverridesProvider).hidden, isEmpty);
  });

  testWidgets('does not ask when there are no saved changes', (tester) async {
    final container = await _openPreview(
      tester,
      TimetableOverrides(selectionId: selectionId(_oldSelection)),
    );
    await useTimetable(tester);

    expect(find.byType(Dialog), findsNothing);
    expect(container.read(timetableSelectionProvider), _newSelection);
  });
}
