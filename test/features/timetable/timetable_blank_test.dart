import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart' show XFile;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/features/timetable/timetable_picker_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_share.dart';
import 'package:the_blue_pocket/features/timetable/timetable_share_actions.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../../support/harness.dart';

const _official = (semesterId: 'S1', programme: 'CE', groupId: 'G1');

ClassEntry _class(String key) => ClassEntry(
  key: key,
  day: 1,
  start: 480,
  end: 590,
  code: '',
  name: 'Circuits',
  kind: ClassKind.lecture,
  room: 'DK 3',
);

TimetableOverrides _blankWith(List<ClassEntry> added) =>
    TimetableOverrides(selectionId: selectionId(kBlankSelection), added: added);

class _Seeded extends TimetableOverridesNotifier {
  final TimetableOverrides seed;

  _Seeded(this.seed);

  @override
  TimetableOverrides build() => seed;
}

class _Selected extends TimetableSelectionNotifier {
  final TimetableSelection? seed;

  _Selected(this.seed);

  @override
  TimetableSelection? build() => seed;
}

final _index = TimetableIndex([
  SemesterEntry(
    id: 'S1',
    label: 'Semester 1',
    programmes: [
      const ProgrammeEntry(
        code: 'CE',
        file: 'ce.json',
        groups: [GroupSummary(id: 'G1', label: 'Group 1')],
      ),
    ],
  ),
]);

/// Bundled data that cannot be read: a blank timetable must not need it.
final _brokenIndex = timetableIndexProvider.overrideWith(
  (ref) async => throw StateError('no bundled data'),
);

ProviderContainer _containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

void main() {
  setUpAll(ensureTranslationsLoaded);

  group('the blank choice', () {
    test('is told apart from a real group and from nothing', () {
      expect(isBlankSelection(kBlankSelection), isTrue);
      expect(isBlankSelection(_official), isFalse);
      expect(isBlankSelection(null), isFalse);
    });

    test('has no official classes and needs no bundled data', () async {
      final container = ProviderContainer(
        overrides: [
          timetableSelectionProvider.overrideWith(
            () => _Selected(kBlankSelection),
          ),
          timetableOverridesProvider.overrideWith(
            () => _Seeded(_blankWith([_class('+1')])),
          ),
          _brokenIndex,
        ],
      );
      addTearDown(container.dispose);

      expect(await container.read(selectedGroupProvider.future), kBlankGroup);
      expect(container.read(effectiveClassesProvider)!.map((c) => c.key), [
        '+1',
      ]);
    });

    test('is shared and read back like any other timetable', () {
      final text = encodeSharedTimetable(
        kBlankSelection,
        _blankWith([_class('+1')]),
      );

      final shared = decodeSharedTimetable(text);

      expect(shared.selection, kBlankSelection);
      expect(shared.changes.added.single.key, '+1');
    });
  });

  group('choosing it', () {
    Future<void> openPicker(
      WidgetTester tester, {
      TimetableSelection? selection,
      TimetableOverrides? initialOverrides,
      bool brokenIndex = false,
    }) async {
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
          if (brokenIndex)
            _brokenIndex
          else
            timetableIndexProvider.overrideWith((ref) async => _index),
          if (selection != null)
            timetableSelectionProvider.overrideWith(() => _Selected(selection)),
          if (initialOverrides != null)
            timetableOverridesProvider.overrideWith(
              () => _Seeded(initialOverrides),
            ),
        ],
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('is offered with the semesters and starts the timetable', (
      tester,
    ) async {
      await openPicker(tester);
      expect(find.text('Semester 1'), findsOneWidget);

      await tester.tap(find.text('Start blank'));
      await tester.pumpAndSettle();

      expect(
        _containerOf(tester).read(timetableSelectionProvider),
        kBlankSelection,
      );
      expect(find.byType(TimetablePickerScreen), findsNothing);
    });

    testWidgets('is still offered when the bundled data cannot be read', (
      tester,
    ) async {
      await openPicker(tester, brokenIndex: true);

      expect(find.text('Start blank'), findsOneWidget);
    });

    testWidgets('is offered when a search finds no programme', (tester) async {
      await openPicker(tester);
      await tester.tap(find.text('Semester 1'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ZZZ');
      await tester.pumpAndSettle();

      expect(find.text('No programme matches your search.'), findsOneWidget);
      await tester.tap(find.text('Start blank'));
      await tester.pumpAndSettle();

      expect(
        _containerOf(tester).read(timetableSelectionProvider),
        kBlankSelection,
      );
    });

    testWidgets('asks about the classes already added, and keeps them', (
      tester,
    ) async {
      await openPicker(
        tester,
        selection: _official,
        initialOverrides: TimetableOverrides(
          selectionId: selectionId(_official),
          added: [_class('+1')],
        ),
      );

      await tester.tap(find.text('Start blank'));
      await tester.pumpAndSettle();
      expect(find.text('Keep my added classes (1)'), findsOneWidget);
      await tester.tap(find.text('Switch'));
      await tester.pumpAndSettle();

      final container = _containerOf(tester);
      expect(container.read(timetableSelectionProvider), kBlankSelection);
      expect(container.read(timetableOverridesProvider).added, hasLength(1));
    });
  });

  group('the timetable screen', () {
    Future<void> openScreen(
      WidgetTester tester, {
      TimetableSelection? selection = kBlankSelection,
      List<ClassEntry> added = const [],
    }) async {
      await pumpApp(
        tester,
        const TimetableScreen(),
        overrides: [
          _brokenIndex,
          timetableSelectionProvider.overrideWith(() => _Selected(selection)),
          if (selection != null)
            timetableOverridesProvider.overrideWith(
              () => _Seeded(
                TimetableOverrides(
                  selectionId: selectionId(selection),
                  added: added,
                ),
              ),
            ),
        ],
      );
      await tester.pumpAndSettle();
    }

    testWidgets('invites the first class when it is empty', (tester) async {
      await openScreen(tester);

      expect(find.text('Your timetable is empty'), findsOneWidget);
      expect(find.text('Add class'), findsOneWidget);
      expect(find.textContaining('Based on the official'), findsNothing);
    });

    testWidgets('opens on the campus clock\'s day', (tester) async {
      await pumpApp(
        tester,
        const TimetableScreen(),
        at: kFridayNoon,
        overrides: [
          timetableSelectionProvider.overrideWith(
            () => _Selected(kBlankSelection),
          ),
          timetableOverridesProvider.overrideWith(
            () => _Seeded(_blankWith(const [])),
          ),
        ],
      );
      await tester.pumpAndSettle();

      expect(find.text('Friday · Today'), findsOneWidget);
    });

    testWidgets('does not call the person\'s own classes changes', (
      tester,
    ) async {
      await openScreen(tester, added: [_class('+1')]);
      // The screen opens on today, which can leave Monday scrolled off the row.
      await tester.ensureVisible(find.text('Mon'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mon'));
      await tester.pumpAndSettle();

      expect(find.text('Circuits'), findsOneWidget);
      expect(find.text('Added by you'), findsNothing);
      expect(find.textContaining('My changes'), findsNothing);
      expect(find.textContaining('official timetable'), findsNothing);
      expect(find.text('Your timetable is empty'), findsNothing);
    });

    testWidgets('is offered next to import when nothing is chosen', (
      tester,
    ) async {
      await openScreen(tester, selection: null);

      expect(find.text('Import timetable'), findsOneWidget);
      await tester.tap(find.text('Start blank'));
      await tester.pumpAndSettle();

      expect(find.text('Your timetable is empty'), findsOneWidget);
    });
  });

  group('importing', () {
    String file(TimetableSelection selection, TimetableOverrides changes) =>
        encodeSharedTimetable(selection, changes);

    Future<void> run(WidgetTester tester, String text) async {
      await pumpApp(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => importTimetable(
                  context,
                  pick: () async =>
                      XFile.fromData(Uint8List.fromList(utf8.encode(text))),
                ),
                child: const Text('import'),
              ),
            ),
          ),
        ),
        overrides: [_brokenIndex],
      );
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
    }

    testWidgets('takes a blank timetable without any bundled group', (
      tester,
    ) async {
      await run(tester, file(kBlankSelection, _blankWith([_class('+1')])));

      expect(find.textContaining('Your own timetable'), findsOneWidget);
      expect(find.textContaining('Added classes: 1.'), findsOneWidget);
      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();

      final container = _containerOf(tester);
      expect(container.read(timetableSelectionProvider), kBlankSelection);
      expect(container.read(timetableOverridesProvider).added, hasLength(1));
    });

    testWidgets('refuses a blank timetable that edits official classes', (
      tester,
    ) async {
      await run(
        tester,
        file(
          kBlankSelection,
          TimetableOverrides(
            selectionId: selectionId(kBlankSelection),
            hidden: const {'X|2|540'},
          ),
        ),
      );

      expect(
        find.text(
          "That timetable file is damaged or has values the app can't use.",
        ),
        findsOneWidget,
      );
      expect(find.text('Import this timetable?'), findsNothing);
    });
  });
}
