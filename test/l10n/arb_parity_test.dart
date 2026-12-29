import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

/// Guards assets/l10n/*.arb: every language must have exactly the English keys and
/// the same {placeholders}, so a missing or mistyped string fails here instead of
/// showing a raw key on a user's Home Screen.

/// Every `assets/l10n/app_<code>.arb`, so adding a language needs no change here.
final _languages = [
  for (final f in Directory('assets/l10n').listSync())
    if (f is File && RegExp(r'app_[A-Za-z_]+\.arb$').hasMatch(f.path))
      RegExp(r'app_([A-Za-z_]+)\.arb$').firstMatch(f.path)!.group(1)!,
]..sort();
final _placeholder = RegExp(r'\{([A-Za-z_][A-Za-z0-9_]*)\}');

Map<String, String> _load(String language) {
  final raw = File('assets/l10n/app_$language.arb').readAsStringSync();
  final json = jsonDecode(raw) as Map<String, dynamic>;
  return {
    for (final e in json.entries)
      if (!e.key.startsWith('@') && e.value is String) e.key: e.value as String,
  };
}

Set<String> _placeholders(String text) =>
    _placeholder.allMatches(text).map((m) => m.group(1)!).toSet();

void main() {
  final tables = {for (final l in _languages) l: _load(l)};
  final en = tables['en']!;

  for (final language in _languages.where((l) => l != 'en')) {
    final table = tables[language]!;

    test('$language has exactly the English keys', () {
      expect(
        en.keys.toSet().difference(table.keys.toSet()),
        isEmpty,
        reason: 'keys missing in $language',
      );
      expect(
        table.keys.toSet().difference(en.keys.toSet()),
        isEmpty,
        reason: 'keys in $language that English does not have',
      );
    });

    test('$language keeps the same {placeholders} as English', () {
      final mismatched = <String>[];
      for (final e in en.entries) {
        final translated = table[e.key];
        if (translated == null) continue; // reported by the key test above
        final a = _placeholders(e.value);
        final b = _placeholders(translated);
        if (a.length != b.length || !a.containsAll(b)) mismatched.add(e.key);
      }
      expect(mismatched, isEmpty);
    });
  }

  test('no language has an empty string', () {
    for (final entry in tables.entries) {
      final empty = [
        for (final e in entry.value.entries)
          if (e.value.trim().isEmpty) e.key,
      ];
      expect(empty, isEmpty, reason: 'empty values in ${entry.key}');
    }
  });

  test('every AppLanguage has an ARB file, and every ARB file a language', () {
    final fromEnum = {for (final l in AppLanguage.values) l.arbCode};
    expect(fromEnum, _languages.toSet());
  });

  test('every language name resolves to a non-empty string in every locale', () {
    for (final uiLang in AppLanguage.values) {
      final l10n = uiLang.l10n;
      for (final l in AppLanguage.values) {
        expect(
          l.localizedName(l10n).trim(),
          isNotEmpty,
          reason: 'empty name for ${l.name} in ${uiLang.name}',
        );
      }
    }
  });

  test('every {placeholder} in English is declared in its metadata', () {
    final raw = File('assets/l10n/app_en.arb').readAsStringSync();
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final missing = <String>[];
    for (final e in json.entries) {
      if (e.key.startsWith('@') || e.value is! String) continue;
      final used = _placeholders(e.value as String);
      if (used.isEmpty) continue;
      final meta = json['@${e.key}'];
      final declared =
          meta is Map<String, dynamic> &&
              meta['placeholders'] is Map<String, dynamic>
          ? (meta['placeholders'] as Map<String, dynamic>).keys.toSet()
          : <String>{};
      final undeclared = used.difference(declared);
      if (undeclared.isNotEmpty) {
        missing.add('${e.key}: ${undeclared.join(', ')}');
      }
    }
    expect(missing, isEmpty);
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
