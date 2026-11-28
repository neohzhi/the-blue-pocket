import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

// NOTE: replace `the_blue_pocket` with the `name:` in your pubspec.yaml.

void main() {
  final en = appTranslations[AppLanguage.en]!;

  test('every language has exactly the same keys as English', () {
    for (final entry in appTranslations.entries) {
      if (entry.key == AppLanguage.en) continue;
      final keys = entry.value.keys.toSet();
      expect(
        en.keys.toSet().difference(keys),
        isEmpty,
        reason: '${entry.key.name} is missing keys',
      );
      expect(
        keys.difference(en.keys.toSet()),
        isEmpty,
        reason: '${entry.key.name} has keys English does not',
      );
    }
  });

  test('no translation is empty', () {
    for (final entry in appTranslations.entries) {
      entry.value.forEach((key, value) {
        expect(
          value.trim(),
          isNotEmpty,
          reason: '${entry.key.name}.$key is empty',
        );
      });
    }
  });

  test('placeholders match across languages', () {
    final placeholder = RegExp(r'\{(\w+)\}');
    en.forEach((key, enValue) {
      final expected = placeholder
          .allMatches(enValue)
          .map((m) => m.group(1))
          .toSet();
      for (final entry in appTranslations.entries) {
        final actual = placeholder
            .allMatches(entry.value[key] ?? '')
            .map((m) => m.group(1))
            .toSet();
        expect(
          actual,
          expected,
          reason: '${entry.key.name}.$key placeholders differ',
        );
      }
    });
  });

  test("every literal t('key') used in lib/ exists", () {
    final call = RegExp(r"\bt\(\s*'([A-Za-z0-9_]+)'");
    final missing = <String>{};

    for (final file
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .where((f) => !f.path.contains('l10n'))) {
      for (final m in call.allMatches(file.readAsStringSync())) {
        final key = m.group(1)!;
        if (!en.containsKey(key)) missing.add('$key (${file.path})');
      }
    }

    expect(missing, isEmpty);
  });
}
