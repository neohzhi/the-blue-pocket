import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

class LocaleNotifier extends Notifier<AppLanguage> {
  static const _prefsKey = 'unimap_app_language';

  @override
  AppLanguage build() => AppLanguage.en;

  /// Call before runApp.
  Future<void> load() async {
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
