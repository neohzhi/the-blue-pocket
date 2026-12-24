import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The App Group follows group.bundle id, like the other apps, and must be
/// identical in Dart, Swift and both entitlement files or the widget reads no data.
void main() {
  test('the App Group is group.<bundle id> in Dart, Swift and both entitlements', () {
    const group = 'group.com.thebluepocket.app';
    final sources = [
      'lib/features/transit/services/bus_widget_service.dart',
      'lib/features/widgets_shortcuts/services/quick_links_widget_service.dart',
      'ios/BusWidget/BusWidgetKeys.swift',
    ];
    for (final path in sources) {
      expect(File(path).readAsStringSync(), contains(group), reason: path);
    }
    for (final path in [
      'ios/Runner/Runner.entitlements',
      'ios/BusWidget/BusWidget.entitlements',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains('<string>$group</string>'),
        reason: path,
      );
    }
  });
}
