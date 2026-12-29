import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('BusWidgetPresenter uses localized XML fallbacks and Locale.ROOT', () {
    final code = File(
      'android/app/src/main/kotlin/com/thebluepocket/app/widget/BusWidgetPresenter.kt',
    ).readAsStringSync();

    expect(code, isNot(contains('"Refresh"')));
    expect(code, isNot(contains('"PAUSED"')));
    expect(code, isNot(contains('"ENDED"')));
    expect(code, contains('R.string.bus_widget_refresh_description'));
    expect(code, contains('R.string.bus_widget_badge_paused'));
    expect(code, contains('R.string.bus_widget_badge_ended'));
    expect(code, contains('uppercase(Locale.ROOT)'));
  });

  test('BusWidgetBinder uses Presentation.staleSuffix and Locale.ROOT', () {
    final code = File(
      'android/app/src/main/kotlin/com/thebluepocket/app/widget/BusWidgetBinder.kt',
    ).readAsStringSync();

    expect(
      code,
      isNot(contains('getString(R.string.bus_widget_stale_suffix)')),
    );
    expect(code, contains('p.staleSuffix'));
    expect(code, isNot(contains('.uppercase()')));
    expect(code, contains('.uppercase(Locale.ROOT)'));
  });

  test(
    'iOS BusWidgetStateEngine uses localized BusWidgetStrings fallbacks',
    () {
      final code = File('ios/BusWidget/BusWidgetStateEngine.swift')
          .readAsStringSync();

      expect(code, isNot(contains('"Refresh"')));
      expect(code, isNot(contains('"PAUSED"')));
      expect(code, isNot(contains('"ENDED"')));
      expect(code, contains('BusWidgetStrings.refreshDescription'));
      expect(code, contains('BusWidgetStrings.badgePaused'));
      expect(code, contains('BusWidgetStrings.badgeEnded'));
    },
  );

  test('iOS BusWidgetProvider samplePreview uses localized strings', () {
    final code = File('ios/BusWidget/BusWidgetProvider.swift')
        .readAsStringSync();

    expect(code, isNot(contains('"CURRENT BUS"')));
    expect(code, isNot(contains('"NEXT STOP"')));
    expect(code, isNot(contains('Arriving in 4 min')));
    expect(code, contains('BusWidgetStrings.previewRoute'));
    expect(code, contains('BusWidgetStrings.previewBadge'));
    expect(code, contains('BusWidgetStrings.previewEta'));
  });

  test('iOS WidgetLang walks full preferredLanguages list', () {
    final formatting = File('ios/BusWidget/BusWidgetFormatting.swift')
        .readAsStringSync();
    final bundle = File('ios/BusWidget/BusWidgetBundle.swift')
        .readAsStringSync();

    expect(formatting, contains('for code in Locale.preferredLanguages'));
    expect(formatting, isNot(contains('Locale.preferredLanguages.first')));
    expect(bundle, contains('WidgetLang.current.pick'));
    expect(bundle, isNot(contains('Locale.preferredLanguages.first')));
  });

  test('iOS eaduan zhHant fallback matches app_zh_Hant.arb', () {
    final arb = jsonDecode(
      File('assets/l10n/app_zh_Hant.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    final expected = arb['hub_link_eaduan_title'] as String;
    final bundle = File('ios/BusWidget/BusWidgetBundle.swift')
        .readAsStringSync();

    expect(bundle, contains('"$expected"'));
  });
}
