import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // App Store upload checks that an embedded extension carries the same version as its
  // app. Runner takes both from Flutter, so the widget extension must too: a literal
  // "1.0" here would stay behind on the next release.
  test('the iOS widget extension takes its version from Flutter', () {
    final project = File('ios/Runner.xcodeproj/project.pbxproj')
        .readAsStringSync();

    final configs =
        RegExp(
              r'isa = XCBuildConfiguration;\r?\n(.*?)\r?\n\t\t\};',
              dotAll: true,
            )
            .allMatches(project)
            .map((m) => m.group(1)!)
            .where(
              (c) => c.contains(
                'PRODUCT_BUNDLE_IDENTIFIER = com.thebluepocket.app.BusWidget;',
              ),
            )
            .toList();

    expect(configs, hasLength(3), reason: 'Debug, Release and Profile');
    for (final c in configs) {
      expect(c, contains(r'MARKETING_VERSION = "$(FLUTTER_BUILD_NAME)";'));
      expect(
        c,
        contains(r'CURRENT_PROJECT_VERSION = "$(FLUTTER_BUILD_NUMBER)";'),
      );
      expect(c, contains('baseConfigurationReference'));
    }
  });
}
