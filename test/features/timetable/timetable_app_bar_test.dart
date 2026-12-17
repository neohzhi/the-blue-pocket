import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_picker_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_screen.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../../support/harness.dart';

const _selection = (semesterId: 'S1', programme: 'CE', groupId: 'G1');

class _Selected extends TimetableSelectionNotifier {
  @override
  TimetableSelection? build() => _selection;
}

ClassEntry _class() => const ClassEntry(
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

Future<void> _pump(
  WidgetTester tester, {
  required bool withClasses,
  double textScale = 1.0,
}) => pumpApp(
  tester,
  const TimetableScreen(),
  textScale: textScale,
  overrides: [
    timetableSelectionProvider.overrideWith(_Selected.new),
    selectedGroupProvider.overrideWith(
      (ref) async => GroupTimetable(
        id: 'G1',
        label: 'Group 1',
        classes: withClasses ? [_class()] : const [],
      ),
    ),
  ],
);

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('More options'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(ensureTranslationsLoaded);

  testWidgets('keeps reminders on the bar and the rest in the menu', (
    tester,
  ) async {
    await _pump(tester, withClasses: true);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Class reminders'), findsOneWidget);
    expect(find.byTooltip('More options'), findsOneWidget);
    expect(find.text('Add to calendar'), findsNothing);
    expect(find.text('Change group'), findsNothing);

    await _openMenu(tester);

    expect(find.text('Share timetable'), findsOneWidget);
    expect(find.text('Import timetable'), findsOneWidget);
    expect(find.text('Add to calendar'), findsOneWidget);
    expect(find.text('Change group'), findsOneWidget);
  });

  testWidgets('the menu rows are plain text, with no icons', (tester) async {
    await _pump(tester, withClasses: true);
    await tester.pumpAndSettle();
    await _openMenu(tester);

    expect(find.byType(OptionTile), findsNWidgets(4));
    expect(
      find.descendant(of: find.byType(OptionTile), matching: find.byType(Icon)),
      findsNothing,
    );
  });

  testWidgets('Change group opens the picker', (tester) async {
    await _pump(tester, withClasses: true);
    await tester.pumpAndSettle();
    await _openMenu(tester);
    await tester.tap(find.text('Change group'));
    await tester.pumpAndSettle();

    expect(find.byType(TimetablePickerScreen), findsOneWidget);
    expect(find.byType(OptionTile), findsNothing);
  });

  testWidgets('offers no calendar export when there are no classes', (
    tester,
  ) async {
    await _pump(tester, withClasses: false);
    await tester.pumpAndSettle();
    await _openMenu(tester);

    expect(find.text('Add to calendar'), findsNothing);
    expect(find.text('Share timetable'), findsOneWidget);
    expect(find.text('Import timetable'), findsOneWidget);
    expect(find.text('Change group'), findsOneWidget);
  });

  testWidgets('a quick double tap opens one menu', (tester) async {
    await _pump(tester, withClasses: true);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More options'));
    await tester.tap(find.byTooltip('More options'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Change group'), findsOneWidget);
  });

  testWidgets('dismissing the menu does nothing and it can open again', (
    tester,
  ) async {
    await _pump(tester, withClasses: true);
    await tester.pumpAndSettle();
    await _openMenu(tester);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.byType(OptionTile), findsNothing);
    expect(find.byType(TimetablePickerScreen), findsNothing);

    await _openMenu(tester);
    expect(find.text('Change group'), findsOneWidget);
  });

  testWidgets('the bar and the open menu meet tap target and label rules', (
    tester,
  ) async {
    await _pump(tester, withClasses: true);
    await tester.pumpAndSettle();
    final handle = tester.ensureSemantics();
    try {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await _openMenu(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    } finally {
      handle.dispose();
    }
  });

  testWidgets('menu rows are announced as buttons', (tester) async {
    await _pump(tester, withClasses: true);
    await tester.pumpAndSettle();
    final handle = tester.ensureSemantics();
    try {
      await _openMenu(tester);

      expect(
        tester.getSemantics(find.bySemanticsLabel('Change group')),
        isSemantics(isButton: true, hasTapAction: true, hasCheckedState: false),
      );
      expect(find.bySemanticsLabel('More options'), findsWidgets);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('the menu still fits at large text sizes', (tester) async {
    await _pump(tester, withClasses: true, textScale: 2.0);
    await tester.pumpAndSettle();
    await _openMenu(tester);

    expect(find.text('Change group'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with no group chosen yet, import is offered next to choosing', (
    tester,
  ) async {
    await pumpApp(tester, const TimetableScreen());
    await tester.pumpAndSettle();

    expect(find.text('Choose group'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Import timetable'), findsOneWidget);
    // No timetable yet, so no menu with share or change group.
    expect(find.byTooltip('More options'), findsNothing);
  });
}
