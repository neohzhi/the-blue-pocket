import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_navigation.dart';
import 'package:the_blue_pocket/features/timetable/timetable_screen.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../../support/harness.dart';

Future<void> _pumpHome(WidgetTester tester) => pumpApp(
  tester,
  Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: () => openTimetable(Navigator.of(context)),
          child: const Text('tap reminder'),
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(ensureTranslationsLoaded);

  test('each tap is a new request, so the shell acts on every one', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(timetableOpenRequestProvider), 0);
    container.read(timetableOpenRequestProvider.notifier).request();
    container.read(timetableOpenRequestProvider.notifier).request();

    expect(container.read(timetableOpenRequestProvider), 2);
  });

  testWidgets('opens the timetable', (tester) async {
    await _pumpHome(tester);

    await tester.tap(find.text('tap reminder'));
    await tester.pumpAndSettle();

    expect(find.byType(TimetableScreen), findsOneWidget);
  });

  testWidgets('a second tap does not stack another timetable', (tester) async {
    await _pumpHome(tester);
    final context = tester.element(find.text('tap reminder'));
    final navigator = Navigator.of(context);

    openTimetable(navigator);
    await tester.pumpAndSettle();
    openTimetable(navigator);
    await tester.pumpAndSettle();

    expect(find.byType(TimetableScreen), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.byType(TimetableScreen), findsNothing);
    expect(find.text('tap reminder'), findsOneWidget);
  });

  testWidgets('opens on top of another screen without closing it', (
    tester,
  ) async {
    await _pumpHome(tester);
    final context = tester.element(find.text('tap reminder'));
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('editing')),
      ),
    );
    await tester.pumpAndSettle();

    openTimetable(navigator);
    await tester.pumpAndSettle();
    expect(find.byType(TimetableScreen), findsOneWidget);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('editing'), findsOneWidget);
  });
}
