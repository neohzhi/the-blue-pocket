import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

class LocaleNotifier extends Notifier<AppLanguage> {
  static const _prefsKey = 'unimap_app_language';

  /// The phone's language the last time [followSystem] looked, as an
  /// [AppLanguage.name] or [_unsupported]. Telling a *change* of the phone's
  /// language apart from "still the same" is what lets the person's own choice in
  /// the app stand until the phone's language is changed again.
  static const _systemKey = 'unimap_system_language';

  /// Stored in [_systemKey] while the phone uses a language the app lacks.
  static const _unsupported = 'none';

  @override
  AppLanguage build() => AppLanguage.en;

  /// Call before runApp. [systemLocales] is the phone's language list; leave it
  /// out except in tests.
  Future<void> load({List<Locale>? systemLocales}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null) {
        state = AppLanguage.values.firstWhere(
          (l) => l.name == saved,
          orElse: () => AppLanguage.en,
        );
      }
    } catch (_) {
      // Falls back to the default language if storage is unavailable.
    }
    // The person may have picked this app's language in the phone's Settings
    // while it was closed (iOS restarts the app for that). While it is running,
    // SystemLocaleObserver reports the change instead.
    await followSystem(systemLocales ?? PlatformDispatcher.instance.locales);
  }

  /// Switches to the phone's language when the phone's language has changed
  /// since the last time this ran, from the phone's language list or from the
  /// per-app language the person picked in the phone's Settings.
  ///
  /// The language picked inside the app is not overridden otherwise: it stays
  /// until the phone's language changes again. A phone language the app does not
  /// support changes nothing. The first time this runs there is nothing to
  /// compare with, so it only records the phone's language (this also keeps an
  /// upgrade from an older version from overriding a saved choice).
  Future<void> followSystem(List<Locale> locales) async {
    final system = AppLanguage.tryFromLocales(locales);
    final current = system?.name ?? _unsupported;
    AppLanguage? target;
    try {
      final prefs = await SharedPreferences.getInstance();
      final previous = prefs.getString(_systemKey);
      if (previous == current) return;
      await prefs.setString(_systemKey, current);
      // The first look only records; an unsupported language changes nothing.
      if (previous != null) target = system;
    } catch (_) {
      // Storage unavailable: leave the language as it is.
      return;
    }
    if (target != null) await setLanguage(target);
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (state == language) return;
    state = language;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, language.name);
    } catch (_) {
      // Non-fatal: the choice still applies for this session.
    }
  }

  /// Translates [key] into the current language, substituting `{placeholder}`
  /// values from [params]. Falls back to English, then the raw key. Reads
  /// `state` on every call, so it is safe to use via
  /// `ref.read(localeProvider.notifier).t` in callbacks.
  String t(String key, [Map<String, String>? params]) =>
      translateKey(state, key, params);
}

final localeProvider = NotifierProvider<LocaleNotifier, AppLanguage>(
  LocaleNotifier.new,
);

/// Translation function bound to the current language. Watch this in `build()`;
/// use `ref.read(localeProvider.notifier).t` in callbacks.
typedef Translate = String Function(String key, [Map<String, String>? params]);

final translationProvider = Provider<Translate>((ref) {
  final notifier = ref.watch(localeProvider.notifier);
  ref.watch(localeProvider);

  // Not `return notifier.t`: tear-offs of the same notifier are `==`, so
  // Riverpod would never notify watchers. A fresh closure is never equal, so
  // every recompute notifies.
  return (String key, [Map<String, String>? params]) => notifier.t(key, params);
});
