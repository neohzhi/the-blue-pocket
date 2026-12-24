import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/timetable_share_actions.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../../support/harness.dart';

Future<void> _open(WidgetTester tester, Uint8List bytes) async {
  await pumpApp(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => importTimetableBytes(context, bytes),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(ensureTranslationsLoaded);

  group('a file another app opened with the app', () {
    testWidgets('that could not be read says so', (tester) async {
      await _open(tester, Uint8List(0));

      expect(find.text("Couldn't import that file."), findsOneWidget);
    });

    testWidgets('that is not a timetable says so', (tester) async {
      await _open(tester, Uint8List.fromList(utf8.encode('{}')));

      expect(
        find.text("That file isn't a Blue Pocket timetable."),
        findsOneWidget,
      );
    });
  });
}
