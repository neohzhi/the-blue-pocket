import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

/// Runs [body] with the shared preferences, treating storage as best-effort.
///
/// Settings the app can live without (theme, campus, map view, filters) fall
/// back to their defaults or stay in memory when storage fails. That is the
/// right behaviour, but a failure should still leave a trace, so it is logged
/// under [what] instead of being swallowed by an empty `catch (_) {}`.
Future<void> withPrefs(
  String what,
  Future<void> Function(SharedPreferences prefs) body,
) async {
  try {
    await body(await SharedPreferences.getInstance());
  } catch (e, st) {
    debugPrint('Preferences: $what failed: $e\n$st');
  }
}
