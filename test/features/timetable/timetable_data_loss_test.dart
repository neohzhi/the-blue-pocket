import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/class_edit_screen.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/features/timetable/timetable_screen.dart';

import '../../support/harness.dart';

const _selection = (semesterId: 'S1', programme: 'CE', groupId: 'G1');

class _Selected extends TimetableSelectionNotifier {
  @override
  TimetableSelection? build() => _selection;
}

class _SpyOverrides extends TimetableOverridesNotifier {
  final TimetableOverrides _initial;
  int discardCalls = 0;
  int useOfficialCalls = 0;
  int resetClassCalls = 0;

  _SpyOverrides(this._initial);

  @override
  TimetableOverrides build() => _initial;

  @override
  Future<void> discardOrphans(List<ClassEntry> official) async {
    discardCalls++;
  }

  @override
  Future<void> useOfficialForDrifted(List<ClassEntry> official) async {
    useOfficialCalls++;
  }

  @override
  Future<void> resetClass(String key) async {
    resetClassCalls++;
  }
}

const _officialClass = ClassEntry(
  key: 'A|1|480',
  day: 1,
  start: 480,
  end: 590,
  code: 'EEE',
  name: 'Circuits',
  kind: ClassKind.lecture,
  tag: 'LECTURE',
  room: 'DK 3',
);

final _overrides = TimetableOverrides(
  selectionId: selectionId(_selection),
  edits: const {
    'ORPHAN|1|480': ClassPatch(room: 'Old'),
    'A|1|480': ClassPatch(room: 'DK 9', base: {'room': 'DK 1'}),
  },
);

void main() {
  testWidgets('Discard and Use official require confirmation', (tester) async {
    final spy = _SpyOverrides(_overrides);
    await pumpApp(
      tester,
      const TimetableScreen(),
      at: DateTime.utc(2026, 10, 5, 2, 0), // Monday 10:00 MYT
      overrides: [
        timetableIndexProvider.overrideWith(
          (ref) async => const TimetableIndex([]),
        ),
        timetableSelectionProvider.overrideWith(_Selected.new),
        timetableOverridesProvider.overrideWith(() => spy),
        selectedGroupProvider.overrideWith(
          (ref) async => const GroupTimetable(
            id: 'G1',
            label: 'Group 1',
            classes: [_officialClass],
          ),
        ),
      ],
    );
    await tester.pumpAndSettle();

    // Discard orphans: Cancel does nothing, Confirm applies.
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Discard unmatched changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(spy.discardCalls, 0);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Discard'));
    await tester.pumpAndSettle();
    expect(spy.discardCalls, 1);

    // Use official: Cancel does nothing, Confirm applies.
    await tester.tap(find.text('Use official'));
    await tester.pumpAndSettle();
    expect(find.text('Use official timetable?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(spy.useOfficialCalls, 0);

    await tester.tap(find.text('Use official'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Use official'));
    await tester.pumpAndSettle();
    expect(spy.useOfficialCalls, 1);
  });

  testWidgets('ClassEditScreen confirms Reset to official and unsaved Back', (
    tester,
  ) async {
    final spy = _SpyOverrides(
      TimetableOverrides(
        selectionId: selectionId(_selection),
        edits: const {'A|1|480': ClassPatch(room: 'DK 9')},
      ),
    );
    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ClassEditScreen(entry: _officialClass),
                ),
              ),
              child: const Text('Edit'),
            ),
          ),
        ),
      ),
      overrides: [
        timetableIndexProvider.overrideWith(
          (ref) async => const TimetableIndex([]),
        ),
        timetableSelectionProvider.overrideWith(_Selected.new),
        timetableOverridesProvider.overrideWith(() => spy),
        selectedGroupProvider.overrideWith(
          (ref) async => const GroupTimetable(
            id: 'G1',
            label: 'Group 1',
            classes: [_officialClass],
          ),
        ),
      ],
    );

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    // Clean form pops immediately without confirmation.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ClassEditScreen), findsNothing);

    // Re-open, edit name, press Back -> confirmation dialog appears.
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Advanced Circuits');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard unsaved changes?'), findsOneWidget);

    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byType(ClassEditScreen), findsOneWidget);

    // Reset to official requires confirmation.
    await tester.ensureVisible(find.text('Reset to official'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset to official'));
    await tester.pumpAndSettle();
    expect(find.text('Reset class to official?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(spy.resetClassCalls, 0);

    await tester.tap(find.text('Reset to official'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Reset to official'));
    await tester.pumpAndSettle();
    expect(spy.resetClassCalls, 1);
    expect(find.byType(ClassEditScreen), findsNothing);
  });
}
