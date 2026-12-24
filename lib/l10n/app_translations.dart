import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;

import 'package:the_blue_pocket/l10n/app_language.dart';

/// Where the ARB files live. Must be listed under `flutter: assets:` in pubspec.yaml.
const String _arbAssetDir = 'assets/l10n';

/// All translatable UI copy, keyed by language then by string key.
///
/// The source of truth is `assets/l10n/app_<language>.arb`. The tables start empty
/// and are filled by [ensureTranslationsLoaded], which every entry point (app start
/// and the headless widget callbacks) awaits before calling [translateKey].
final Map<AppLanguage, Map<String, String>> appTranslations = {
  for (final language in AppLanguage.values) language: <String, String>{},
};

bool _loaded = false;
Future<void>? _loading;

/// Loads every language from its ARB asset once. Safe to call from any entry point,
/// any number of times: later calls share the first load. Never throws; a language
/// that fails to load is logged and falls back to English, then the raw key. A failed
/// load is retried by the next call.
Future<void> ensureTranslationsLoaded() => _loading ??= _loadAll();

Future<void> _loadAll() async {
  // Headless widget isolates reach here before any binding exists, and
  // rootBundle needs one to talk to the engine. A no-op when already initialised.
  WidgetsFlutterBinding.ensureInitialized();

  var ok = true;
  await Future.wait([
    for (final language in AppLanguage.values)
      _loadLanguage(language).catchError((Object e, StackTrace st) {
        ok = false;
        debugPrint('Failed to load ${language.name} translations: $e\n$st');
      }),
  ]);

  _loaded = ok;
  if (!ok) _loading = null;
}

Future<void> _loadLanguage(AppLanguage language) async {
  final raw = await rootBundle.loadString(
    '$_arbAssetDir/app_${language.arbCode}.arb',
  );
  final decoded = jsonDecode(raw) as Map<String, dynamic>;

  final table = <String, String>{};
  for (final entry in decoded.entries) {
    // `@@locale` and the `@key` metadata blocks are for translation tools.
    if (entry.key.startsWith('@')) continue;
    final value = entry.value;
    if (value is String) table[entry.key] = value;
  }
  appTranslations[language] = table;
}

/// Looks up [key] for [language], falling back to English, then to the raw key.
/// Shared by the UI and the headless widget isolate so the two can never
/// disagree. A key missing from every table is logged in debug builds: a raw
/// key reaching the user (e.g. on the Home Screen widget) is always a bug.
String translateKey(
  AppLanguage language,
  String key, [
  Map<String, String>? params,
]) {
  final found =
      appTranslations[language]?[key] ?? appTranslations[AppLanguage.en]?[key];
  assert(() {
    if (!_loaded) {
      debugPrint(
        'translateKey("$key") called before ensureTranslationsLoaded() finished',
      );
    } else if (found == null) {
      debugPrint('Missing translation key: "$key"');
    }
    return true;
  }());

  final text = found ?? key;
  if (params == null || params.isEmpty) return text;
  return text.replaceAllMapped(
    _paramPattern,
    (match) => params[match[1]!] ?? match[0]!,
  );
}

final RegExp _paramPattern = RegExp(r'\{([A-Za-z0-9_]+)\}');
