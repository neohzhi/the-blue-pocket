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

  test('l10n_untranslated.json has no missing translation keys', () {
    final file = File('l10n_untranslated.json');
    if (!file.existsSync()) return;
    final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    expect(decoded, isEmpty);
  });
}
