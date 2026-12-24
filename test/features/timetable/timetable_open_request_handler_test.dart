import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_open_request_handler.dart';

import '../../support/harness.dart';

class _Tapped extends TimetableOpenRequestNotifier {
  @override
  int build() => 1;
}

/// A shell with a button that covers it with another screen, as when the
/// person is in Settings or the timetable.
Widget _shell(void Function(NavigatorState) onShow) =>
    TimetableOpenRequestHandler(
      showTimetable: onShow,
      child: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('covering screen')),
                ),
              ),
              child: const Text('shell'),
            ),
          ),
        ),
      ),
    );

TimetableOpenRequestNotifier _requests(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(timetableOpenRequestProvider.notifier);

void main() {
  testWidgets('opens the timetable for a tap while a screen covers the shell', (
    tester,
  ) async {
    var shown = 0;
    await pumpApp(tester, _shell((_) => shown++));
    await tester.tap(find.text('shell'));
    await tester.pumpAndSettle();
    expect(find.text('covering screen'), findsOneWidget);

    _requests(tester).request();
    await tester.pumpAndSettle();

    expect(shown, 1);
  });

  testWidgets('honours a tap that arrived before the shell existed', (
    tester,
  ) async {
    var shown = 0;
    await pumpApp(
      tester,
      _shell((_) => shown++),
      overrides: [timetableOpenRequestProvider.overrideWith(_Tapped.new)],
    );
    await tester.pumpAndSettle();

    expect(shown, 1);
  });

  testWidgets('opens once per tap and not again on its own', (tester) async {
    var shown = 0;
    await pumpApp(tester, _shell((_) => shown++));

    _requests(tester).request();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(shown, 1);

    _requests(tester).request();
    await tester.pumpAndSettle();
    expect(shown, 2);
  });

  testWidgets('does nothing without a tap', (tester) async {
    var shown = 0;
    await pumpApp(tester, _shell((_) => shown++));
    await tester.pumpAndSettle();

    expect(shown, 0);
  });
}
