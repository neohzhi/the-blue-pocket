import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';

/// The phone only lists a language under the app's per-app language settings if
/// the platform files say the app has it. These keep them in step with
/// [AppLanguage] so adding a language cannot silently skip them.
void main() {
  final expected = {
    for (final language in AppLanguage.values) language.locale.toLanguageTag(),
  };

  test('Android locales_config.xml lists every AppLanguage', () {
    final xml = File('android/app/src/main/res/xml/locales_config.xml')
        .readAsStringSync();
    final listed = RegExp(r'<locale\s+android:name="([^"]+)"')
        .allMatches(xml)
        .map((m) => m.group(1)!)
        .toSet();

    expect(listed, expected);
  });

  test('Android manifest points at locales_config.xml', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(manifest, contains('android:localeConfig="@xml/locales_config"'));
  });

  test('Android build.gradle.kts does not enable generateLocaleConfig alongside manual XML', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();

    expect(gradle, isNot(contains('generateLocaleConfig = true')));
  });

  test('iOS Info.plist CFBundleLocalizations lists every AppLanguage', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final block = RegExp(
      r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(plist);
    expect(block, isNotNull, reason: 'CFBundleLocalizations is missing');
    final listed = RegExp(r'<string>([^<]+)</string>')
        .allMatches(block!.group(1)!)
        .map((m) => m.group(1)!)
        .toSet();

    expect(listed, expected);
  });

  test(
    'iOS BusWidget Info.plist CFBundleLocalizations lists every AppLanguage',
    () {
      final plist = File('ios/BusWidget/Info.plist').readAsStringSync();
      final block = RegExp(
        r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>',
        dotAll: true,
      ).firstMatch(plist);
      expect(block, isNotNull, reason: 'CFBundleLocalizations is missing');
      final listed = RegExp(r'<string>([^<]+)</string>')
          .allMatches(block!.group(1)!)
          .map((m) => m.group(1)!)
          .toSet();

      expect(listed, expected);
    },
  );

  test('iOS project knownRegions lists every AppLanguage', () {
    final pbxproj = File('ios/Runner.xcodeproj/project.pbxproj')
        .readAsStringSync();
    final block = RegExp(
      r'knownRegions\s*=\s*\((.*?)\);',
      dotAll: true,
    ).firstMatch(pbxproj);
    expect(block, isNotNull, reason: 'knownRegions is missing');
    final listed = RegExp(r'["\s]?([A-Za-z-]+)["\s]?,')
        .allMatches(block!.group(1)!)
        .map((m) => m.group(1)!.trim())
        .where((s) => s.isNotEmpty)
        .toSet();

    expect(listed, containsAll(expected));
  });

  test(
    'iOS Runner InfoPlist.strings localize location prompt for all languages',
    () {
      final pbxproj = File('ios/Runner.xcodeproj/project.pbxproj')
          .readAsStringSync();
      final entry = RegExp(
        r'"NSLocationWhenInUseUsageDescription"\s*=\s*"([^"]+)";',
      );
      for (final tag in expected) {
        final path = 'ios/Runner/$tag.lproj/InfoPlist.strings';
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: 'missing $path');
        final match = entry.firstMatch(file.readAsStringSync());
        expect(
          match?.group(1)?.trim(),
          isNotEmpty,
          reason: 'empty key in $path',
        );
        expect(
          pbxproj,
          contains('$tag.lproj/InfoPlist.strings'),
          reason: '$path not wired in project.pbxproj',
        );
      }
      expect(
        pbxproj,
        contains(
          'A1B2C3D40001000100000001 /* InfoPlist.strings in Resources */',
        ),
      );
    },
  );

  test(
    'iOS BusWidget InfoPlist.strings localize display name for all languages',
    () {
      final pbxproj = File('ios/Runner.xcodeproj/project.pbxproj')
          .readAsStringSync();
      final entry = RegExp(r'"CFBundleDisplayName"\s*=\s*"([^"]+)";');
      for (final tag in expected) {
        final path = 'ios/BusWidget/$tag.lproj/InfoPlist.strings';
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: 'missing $path');
        final match = entry.firstMatch(file.readAsStringSync());
        expect(
          match?.group(1)?.trim(),
          isNotEmpty,
          reason: 'empty key in $path',
        );
      }
      expect(
        pbxproj,
        contains(
          'A1B2C3D40002000100000001 /* InfoPlist.strings in Resources */',
        ),
      );
    },
  );

  test(
    'Android string resource folders have matching keys for all languages',
    () {
      const folders = [
        'values',
        'values-ms',
        'values-ta',
        'values-zh',
        'values-b+zh+Hant',
      ];
      final keyPattern = RegExp(r'<string\s+name="([^"]+)"');
      Set<String> readKeys(String path) => keyPattern
          .allMatches(File(path).readAsStringSync())
          .map((m) => m.group(1)!)
          .toSet();

      for (final name in [
        'bus_widget_strings.xml',
        'portal_shortcut_strings.xml',
      ]) {
        final base = readKeys('android/app/src/main/res/values/$name');
        expect(base, isNotEmpty);
        for (final folder in folders.skip(1)) {
          final path = 'android/app/src/main/res/$folder/$name';
          expect(File(path).existsSync(), isTrue, reason: 'missing $path');
          expect(readKeys(path), base, reason: 'key mismatch in $path');
        }
      }
    },
  );

  test('l10n_untranslated.json has no missing translation keys', () {
    final file = File('l10n_untranslated.json');
    if (!file.existsSync()) return;
    final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    expect(decoded, isEmpty);
  });
}
