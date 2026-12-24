import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/reminder_settings_screen.dart';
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
    timetableIndexProvider.overrideWith(
      (ref) async => const TimetableIndex([]),
    ),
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

Future<void> _openSheet(WidgetTester tester, String tooltip) async {
  await tester.tap(find.byTooltip(tooltip));
  await tester.pumpAndSettle();
}

Finder get _noIcons =>
    find.descendant(of: find.byType(OptionTile), matching: find.byType(Icon));

void main() {
  setUpAll(ensureTranslationsLoaded);

  group('the bar', () {
    testWidgets('has only share and more; reminders are in the menu', (
      tester,
    ) async {
      await _pump(tester, withClasses: true);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Share timetable'), findsOneWidget);
      expect(find.byTooltip('More options'), findsOneWidget);
      expect(find.byTooltip('Class reminders'), findsNothing);
      expect(find.byType(OptionTile), findsNothing);
    });

    testWidgets('with no group chosen, import is offered next to choosing', (
      tester,
    ) async {
      await pumpApp(tester, const TimetableScreen());
      await tester.pumpAndSettle();

      expect(find.text('Choose group'), findsOneWidget);
      expect(
        find.widgetWithText(TextButton, 'Import timetable'),
        findsOneWidget,
      );
      expect(find.byTooltip('Share timetable'), findsNothing);
      expect(find.byTooltip('More options'), findsNothing);
    });
  });

  group('share sheet', () {
    testWidgets('lists what can be done with the timetable, each explained', (
      tester,
    ) async {
      await _pump(tester, withClasses: true);
      await tester.pumpAndSettle();
      await _openSheet(tester, 'Share timetable');

      expect(find.byType(OptionTile), findsNWidgets(3));
      expect(find.text('Send to a friend'), findsOneWidget);
      expect(
        find.text('Share the file in WhatsApp, Telegram or any app'),
        findsOneWidget,
      );
      expect(find.text('Add to calendar'), findsOneWidget);
      expect(find.text('Save a copy'), findsOneWidget);
      expect(
        find.text('Keep the timetable file on this phone'),
        findsOneWidget,
      );
      expect(_noIcons, findsNothing);
    });

    testWidgets('offers no calendar when there are no classes', (tester) async {
      await _pump(tester, withClasses: false);
      await tester.pumpAndSettle();
      await _openSheet(tester, 'Share timetable');

      expect(find.byType(OptionTile), findsNWidgets(2));
      expect(find.text('Add to calendar'), findsNothing);
      expect(find.text('Send to a friend'), findsOneWidget);
      expect(find.text('Save a copy'), findsOneWidget);
    });
  });

  group('more sheet', () {
    testWidgets('has reminders, import and change group, each explained', (
      tester,
    ) async {
      await _pump(tester, withClasses: true);
      await tester.pumpAndSettle();
      await _openSheet(tester, 'More options');

      expect(find.byType(OptionTile), findsNWidgets(3));
      expect(find.text('Class reminders'), findsOneWidget);
      expect(find.text('Import timetable'), findsOneWidget);
      expect(find.text('Use a file a friend sent you'), findsOneWidget);
      expect(find.text('Change group'), findsOneWidget);
      expect(_noIcons, findsNothing);
    });

    testWidgets('Class reminders opens the reminder settings', (tester) async {
      await _pump(tester, withClasses: true);
      await tester.pumpAndSettle();
      await _openSheet(tester, 'More options');
      await tester.tap(find.text('Class reminders'));
      await tester.pumpAndSettle();

      expect(find.byType(ReminderSettingsScreen), findsOneWidget);
      expect(find.byType(OptionTile), findsNothing);
    });

    testWidgets('Change group opens the picker', (tester) async {
      await _pump(tester, withClasses: true);
      await tester.pumpAndSettle();
      await _openSheet(tester, 'More options');
      await tester.tap(find.text('Change group'));
      await tester.pumpAndSettle();

      expect(find.byType(TimetablePickerScreen), findsOneWidget);
      expect(find.byType(OptionTile), findsNothing);
    });
  });

  group('both sheets', () {
    for (final tooltip in ['Share timetable', 'More options']) {
      testWidgets('$tooltip: a quick double tap opens one sheet', (
        tester,
      ) async {
        await _pump(tester, withClasses: true);
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip(tooltip));
        await tester.tap(find.byTooltip(tooltip), warnIfMissed: false);
        await tester.pumpAndSettle();

        // Two stacked sheets would show six rows.
        expect(find.byType(OptionTile), findsNWidgets(3));
      });

      testWidgets('$tooltip: dismissing does nothing and it opens again', (
        tester,
      ) async {
        await _pump(tester, withClasses: true);
        await tester.pumpAndSettle();
        await _openSheet(tester, tooltip);

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.byType(OptionTile), findsNothing);
        expect(find.byType(TimetablePickerScreen), findsNothing);
        expect(find.byType(ReminderSettingsScreen), findsNothing);

        await _openSheet(tester, tooltip);
        expect(find.byType(OptionTile), findsWidgets);
      });

      testWidgets('$tooltip: meets tap target and label rules', (tester) async {
        await _pump(tester, withClasses: true);
        await tester.pumpAndSettle();
        final handle = tester.ensureSemantics();
        try {
          await _openSheet(tester, tooltip);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        } finally {
          handle.dispose();
        }
      });

      testWidgets('$tooltip: still fits at large text sizes', (tester) async {
        await _pump(tester, withClasses: true, textScale: 2.0);
        await tester.pumpAndSettle();
        await _openSheet(tester, tooltip);

        expect(find.byType(OptionTile), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the bar meets tap target and label rules', (tester) async {
      await _pump(tester, withClasses: true);
      await tester.pumpAndSettle();
      final handle = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    });

    testWidgets('rows are read as one button with their explanation', (
      tester,
    ) async {
      await _pump(tester, withClasses: true);
      await tester.pumpAndSettle();
      final handle = tester.ensureSemantics();
      try {
        await _openSheet(tester, 'Share timetable');

        expect(
          tester.getSemantics(find.bySemanticsLabel(RegExp('^Save a copy'))),
          isSemantics(
            isButton: true,
            hasTapAction: true,
            hasCheckedState: false,
          ),
        );
      } finally {
        handle.dispose();
      }
    });
  });
}
