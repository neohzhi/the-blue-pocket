import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

Future<void> _pump(WidgetTester tester, {required bool withClasses}) => pumpApp(
  tester,
  const TimetableScreen(),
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

void main() {
  setUpAll(ensureTranslationsLoaded);

  testWidgets('keeps reminders on the bar and the rest in the menu', (
    tester,
  ) async {
    await _pump(tester, withClasses: true);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Class reminders'), findsOneWidget);
    expect(find.byTooltip('Add to calendar'), findsNothing);
    expect(find.byTooltip('Change group'), findsNothing);

    await tester.tap(find.byType(PopupMenuButton<Object?>).first);
    await tester.pumpAndSettle();

    expect(find.text('Add to calendar'), findsOneWidget);
    expect(find.text('Change group'), findsOneWidget);
  });

  testWidgets('the menu opens the group picker', (tester) async {
    await _pump(tester, withClasses: true);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<Object?>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change group'));
    await tester.pumpAndSettle();

    expect(find.byType(TimetablePickerScreen), findsOneWidget);
  });

  testWidgets('offers no calendar export when there are no classes', (
    tester,
  ) async {
    await _pump(tester, withClasses: false);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<Object?>).first);
    await tester.pumpAndSettle();

    expect(find.text('Add to calendar'), findsNothing);
    expect(find.text('Change group'), findsOneWidget);
  });

  testWidgets('meets tap target and label guidelines', (tester) async {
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
}
