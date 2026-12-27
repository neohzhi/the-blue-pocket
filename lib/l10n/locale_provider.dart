import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

/// Holds the user's explicit language override (`null` = System Default).
///
/// Watched alongside [localeProvider] by [TheBluePocketApp] and the language
/// picker so toggling between System Default and the same resolved language
/// (e.g., System Default [English] -> explicit English) triggers a rebuild.
class LocaleOverrideNotifier extends Notifier<AppLanguage?> {
  @override
  AppLanguage? build() => null;

  void setOverride(AppLanguage? language) {
    state = language;
  }
}

final localeOverrideProvider =
    NotifierProvider<LocaleOverrideNotifier, AppLanguage?>(
      LocaleOverrideNotifier.new,
    );

class LocaleNotifier extends Notifier<AppLanguage> {
  static const _prefsKey = 'unimap_app_language';

  /// The phone's language the last time [followSystem] looked, as an
  /// [AppLanguage.name] or [_unsupported]. Telling a *change* of the phone's
  /// language apart from "still the same" is what lets the person's own choice in
  /// the app stand until the phone's language is changed again.
  static const _systemKey = 'unimap_system_language';

  /// Stored in [_systemKey] while the phone uses a language the app lacks.
  static const _unsupported = 'none';

  /// The explicit language choice, or `null` when following System Default.
  AppLanguage? get overrideLanguage => ref.read(localeOverrideProvider);

  @override
  AppLanguage build() => AppLanguage.en;

  /// Call before runApp for zero-flicker cold boot. [systemLocales] is the
  /// phone's language list; leave it out except in tests.
  ///
  /// Missing, corrupt, legacy, or removed stored tags fall back silently to
  /// System Default (`null`) and resolve from [systemLocales] without throwing.
  Future<void> load({List<Locale>? systemLocales}) async {
    final locales = systemLocales ?? PlatformDispatcher.instance.locales;
    AppLanguage? parsed;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.get(_prefsKey);
      parsed = AppLanguage.tryParseStorageTag(raw);
    } catch (_) {
      // Falls back silently to System Default if storage is unavailable.
      parsed = null;
    }

    ref.read(localeOverrideProvider.notifier).setOverride(parsed);
    state = parsed ?? AppLanguage.fromLocales(locales);

    // The person may have picked this app's language in the phone's Settings
    // while it was closed (iOS restarts the app for that). While it is running,
    // SystemLocaleObserver reports the change instead.
    await followSystem(locales);
  }

  /// Responds to OS locale changes (via `SystemLocaleObserver.didChangeLocales`
  /// or during cold boot).
  ///
  /// - When set to System Default (`overrideLanguage == null`), always resolves
  ///   dynamically to `AppLanguage.fromLocales(locales)`.
  /// - When an explicit language was picked in-app, keeps it while the phone's
  ///   language is unchanged or unsupported, and switches when the phone's
  ///   language changes to another supported language (e.g., per-app language
  ///   in Android 13+ / iOS Settings).
  Future<void> followSystem(List<Locale> locales) async {
    final system = AppLanguage.tryFromLocales(locales);
    final current = system?.name ?? _unsupported;

    if (ref.read(localeOverrideProvider) == null) {
      state = system ?? AppLanguage.en;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_systemKey, current);
      } catch (_) {
        // Non-fatal: System Default still tracks OS locale in memory.
      }
      return;
    }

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

  /// Sets an explicit language override and persists it.
  Future<void> setLanguage(AppLanguage language) async {
    if (ref.read(localeOverrideProvider) == language && state == language) {
      return;
    }
    ref.read(localeOverrideProvider.notifier).setOverride(language);
    state = language;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, language.name);
    } catch (_) {
      // Non-fatal: the choice still applies for this session.
    }
  }

  /// Clears any explicit language override and follows the OS locale dynamically.
  Future<void> setSystemDefault({List<Locale>? systemLocales}) async {
    final locales = systemLocales ?? PlatformDispatcher.instance.locales;
    final resolved = AppLanguage.fromLocales(locales);
    ref.read(localeOverrideProvider.notifier).setOverride(null);
    state = resolved;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
      final system = AppLanguage.tryFromLocales(locales);
      await prefs.setString(_systemKey, system?.name ?? _unsupported);
    } catch (_) {
      // Non-fatal: System Default still applies for this session.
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
