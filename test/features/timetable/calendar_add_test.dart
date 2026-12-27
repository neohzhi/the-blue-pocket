import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/calendar_add.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

import '../../support/harness.dart';

final _classes = [
  const ClassEntry(
    key: 'EEE|1|480',
    day: 1,
    start: 480,
    end: 590,
    code: 'EEE',
    name: 'Circuits',
    kind: ClassKind.lecture,
    tag: 'LECTURE',
    room: 'DK 3',
  ),
];

Future<void> _tapAdd(
  WidgetTester tester, {
  required OpenCalendarFile open,
  required SaveCalendarFile save,
}) async {
  await pumpApp(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => addTimetableToCalendar(
              context,
              classes: _classes,
              t: ProviderScope.containerOf(
                context,
                listen: false,
              ).read(translationProvider),
              open: open,
              save: save,
            ),
            child: const Text('add'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('add'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(ensureTranslationsLoaded);

  final android = TargetPlatformVariant.only(TargetPlatform.android);

  group('add to calendar on Android', () {
    testWidgets('opens the file in the calendar app and stops there', (
      tester,
    ) async {
      Uint8List? opened;
      var saves = 0;
      await _tapAdd(
        tester,
        open: (bytes) async {
          opened = bytes;
          return true;
        },
        save: (_, _) async {
          saves++;
          return null;
        },
      );

      expect(utf8.decode(opened!), contains('BEGIN:VCALENDAR'));
      expect(saves, 0);
      expect(find.byType(SnackBar), findsNothing);
    }, variant: android);

    testWidgets('saves the file when no app takes it', (tester) async {
      String? name;
      await _tapAdd(
        tester,
        open: (_) async => false,
        save: (n, _) async {
          name = n;
          return Uri.parse('content://saved/timetable.ics');
        },
      );

      expect(name, 'timetable.ics');
      expect(find.text('Timetable saved.'), findsOneWidget);
    }, variant: android);

    testWidgets('says nothing when the person backs out of saving', (
      tester,
    ) async {
      await _tapAdd(
        tester,
        open: (_) async => false,
        save: (_, _) async => null,
      );

      expect(find.byType(SnackBar), findsNothing);
    }, variant: android);

    testWidgets('says so when it fails', (tester) async {
      await _tapAdd(
        tester,
        open: (_) async => throw Exception('no disk'),
        save: (_, _) async => null,
      );

      expect(
        find.text("Couldn't add the timetable to your calendar."),
        findsOneWidget,
      );
    }, variant: android);
  });
}
