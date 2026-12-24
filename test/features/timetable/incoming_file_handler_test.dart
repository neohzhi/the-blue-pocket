import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/providers/incoming_file_provider.dart';
import 'package:the_blue_pocket/features/timetable/widgets/incoming_file_handler.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../../support/harness.dart';

const _notATimetable = "That file isn't a Blue Pocket timetable.";
const _unreadable = "Couldn't import that file.";

Uint8List _bytes(String text) => Uint8List.fromList(utf8.encode(text));

class _Waiting extends IncomingTimetableFileNotifier {
  @override
  Uint8List? build() => _bytes('{}');
}

/// A shell with a button that covers it with another screen, as when the
/// person is in the timetable or Settings.
Widget _shell({void Function(NavigatorState)? onShowTimetable}) =>
    IncomingTimetableFileHandler(
      showTimetable: onShowTimetable ?? (_) {},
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

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

void main() {
  setUpAll(ensureTranslationsLoaded);

  testWidgets('handles a file that arrives while a screen covers the shell', (
    tester,
  ) async {
    await pumpApp(tester, _shell());
    await tester.tap(find.text('shell'));
    await tester.pumpAndSettle();
    expect(find.text('covering screen'), findsOneWidget);

    final container = _container(tester);
    container.read(incomingTimetableFileProvider.notifier).offer(_bytes('{}'));
    await tester.pumpAndSettle();

    expect(find.text(_notATimetable), findsOneWidget);
    expect(container.read(incomingTimetableFileProvider), isNull);
  });

  testWidgets('handles a file that was already waiting when it mounted', (
    tester,
  ) async {
    await pumpApp(
      tester,
      _shell(),
      overrides: [incomingTimetableFileProvider.overrideWith(_Waiting.new)],
    );
    await tester.pumpAndSettle();

    expect(find.text(_notATimetable), findsOneWidget);
  });

  testWidgets('shows the timetable before it asks', (tester) async {
    var shown = 0;
    await pumpApp(tester, _shell(onShowTimetable: (_) => shown++));

    _container(tester)
        .read(incomingTimetableFileProvider.notifier)
        .offer(_bytes('{}'));
    await tester.pumpAndSettle();

    expect(shown, 1);
  });

  testWidgets('handles a second file after the first', (tester) async {
    await pumpApp(tester, _shell());
    final notifier = _container(tester)
        .read(incomingTimetableFileProvider.notifier);

    notifier.offer(_bytes('{}'));
    await tester.pumpAndSettle();
    expect(find.text(_notATimetable), findsOneWidget);

    // Let the first message go before the second one needs the screen.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    notifier.offer(Uint8List(0));
    await tester.pumpAndSettle();

    expect(find.text(_unreadable), findsOneWidget);
  });
}
