import 'dart:async';

import 'package:flutter/foundation.dart'
    show LicenseEntryCollector, LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:the_blue_pocket/features/legal/licenses_screen.dart';
import 'package:the_blue_pocket/l10n/app_localizations.dart';

import '../support/harness.dart';

/// Replaces every registered licence with [collector] for one test.
void _useLicenses(LicenseEntryCollector collector) {
  LicenseRegistry.reset();
  addTearDown(LicenseRegistry.reset);
  LicenseRegistry.addLicense(collector);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final l10n = lookupAppLocalizations(const Locale('en'));
  final error = l10n.hub_err_open(l10n.legal_licenses);

  testWidgets('retry shows a labelled spinner, then the list', (tester) async {
    var loads = 0;
    final gate = Completer<void>();
    _useLicenses(() async* {
      loads++;
      if (loads == 1) throw StateError('unreadable');
      await gate.future;
      yield const LicenseEntryWithLineBreaks(<String>['alpha'], 'alpha text');
    });

    await pumpApp(tester, const LicensesScreen());
    await tester.pump();
    expect(find.text(error), findsOneWidget);

    await tester.tap(find.text(l10n.common_retry));
    await tester.pump();
    expect(tester.takeException(), isNull);
    // The old error must not stay up while the new load runs.
    expect(find.text(error), findsNothing);
    final spinner = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(spinner.semanticsLabel, l10n.common_loading);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('alpha'), findsOneWidget);
  });

  testWidgets('an empty registry shows the error, not a blank page', (
    tester,
  ) async {
    _useLicenses(() async* {});

    await pumpApp(tester, const LicensesScreen());
    await tester.pumpAndSettle();

    expect(find.text(error), findsOneWidget);
    expect(find.text(l10n.common_retry), findsOneWidget);
  });
}
