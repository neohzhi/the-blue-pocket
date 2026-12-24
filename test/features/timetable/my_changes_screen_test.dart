import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/my_changes_screen.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../../support/harness.dart';

/// Records what the screen asks the notifier to do.
class _SpyOverrides extends TimetableOverridesNotifier {
  final reset = <String>[];
  final restored = <String>[];
  final removed = <String>[];
  final saved = <ClassEntry>[];
  var cleared = 0;

  @override
  Future<void> resetClass(String key) async => reset.add(key);

  @override
  Future<void> restore(String key) async => restored.add(key);

  @override
  Future<void> removeAdded(String key) async => removed.add(key);

  @override
  Future<void> saveAdded(ClassEntry entry) async => saved.add(entry);

  @override
  Future<void> clear() async => cleared++;
}

ClassEntry _class(
  String key, {
  int day = 1,
  int start = 480,
  int end = 590,
  String name = 'Circuits',
  String room = 'DK 3',
}) => ClassEntry(
  key: key,
  day: day,
  start: start,
  end: end,
  code: 'EEE',
  name: name,
  kind: ClassKind.lecture,
  tag: 'LECTURE',
  room: room,
);

final _official = _class('A|1|480');
final _summary = ChangeSummary(
  edited: [
    EditedClass(
      official: _official,
      mine: _class('A|1|480', room: 'DK 9', start: 540, end: 650),
      fields: const [ClassField.room, ClassField.time],
      officialChanged: false,
    ),
  ],
  removed: [_class('B|2|540', day: 2, start: 540, end: 650, name: 'Maths')],
  added: [_class('+1', day: 3, name: 'Study group')],
);

Future<_SpyOverrides> _open(
  WidgetTester tester,
  ChangeSummary summary, {
  double textScale = 1.0,
}) async {
  final spy = _SpyOverrides();
  await pumpApp(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const MyChangesScreen()),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
    textScale: textScale,
    overrides: [
      changeSummaryProvider.overrideWithValue(summary),
      timetableOverridesProvider.overrideWith(() => spy),
    ],
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return spy;
}

/// Taps [finder] after scrolling it into view; rows below the fold are not
/// built until the list reaches them.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(ensureTranslationsLoaded);

  testWidgets('shows each change next to the official version', (tester) async {
    await _open(tester, _summary);

    expect(find.text('Edited classes (1)'), findsOneWidget);
    expect(find.text('Official: DK 3'), findsOneWidget);
    expect(find.text('Yours: DK 9'), findsOneWidget);
    expect(find.text('Room'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('Maths'), findsOneWidget);
    expect(find.text('Study group'), findsOneWidget);
  });

  testWidgets('says "nothing changed" when there are no changes', (
    tester,
  ) async {
    await _open(tester, const ChangeSummary());

    expect(find.textContaining("haven't changed anything"), findsOneWidget);
    expect(find.text('Reset all changes'), findsNothing);
  });

  testWidgets('Reset to official resets that class only', (tester) async {
    final spy = await _open(tester, _summary);

    await _tapVisible(tester, find.text('Reset to official'));

    expect(spy.reset, ['A|1|480']);
  });

  testWidgets('Restore brings a removed class back', (tester) async {
    final spy = await _open(tester, _summary);

    await _tapVisible(tester, find.text('Restore'));

    expect(spy.restored, ['B|2|540']);
  });

  testWidgets('removing an added class can be undone', (tester) async {
    final spy = await _open(tester, _summary);

    await _tapVisible(tester, find.text('Remove class'));

    expect(spy.removed, ['+1']);
    expect(find.text('Class removed'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(spy.saved.map((c) => c.key), ['+1']);
  });

  testWidgets('Reset all asks first, and Cancel changes nothing', (
    tester,
  ) async {
    final spy = await _open(tester, _summary);

    await _tapVisible(tester, find.text('Reset all changes'));
    expect(find.text('Reset all changes?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(spy.cleared, 0);
    expect(find.text('My changes'), findsOneWidget);
  });

  testWidgets('confirming Reset all clears the changes and leaves', (
    tester,
  ) async {
    final spy = await _open(tester, _summary);

    await _tapVisible(tester, find.text('Reset all changes'));
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    expect(spy.cleared, 1);
    expect(find.text('My changes'), findsNothing);
  });

  testWidgets('an edited class is read out as one summary', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, _summary);

    expect(
      find.bySemanticsLabel(RegExp('Room: official DK 3, yours DK 9')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('buttons are labelled and big enough to tap', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, _summary);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('holds up at 200% text on a small phone', (tester) async {
    await _open(tester, _summary, textScale: 2.0);
    await scrollThrough(tester);

    expect(tester.takeException(), isNull);
  });
}
