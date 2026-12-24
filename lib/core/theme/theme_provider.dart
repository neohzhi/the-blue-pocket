import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/storage/safe_prefs.dart';

class ThemeNotifier extends Notifier<ThemeMode> {
  static const _prefsKey = 'theme_mode';

  @override
  ThemeMode build() => ThemeMode.system;

  Future<void> load() async {
    await withPrefs('load theme mode', (prefs) async {
      final saved = prefs.getString(_prefsKey);
      if (saved != null) {
        state = ThemeMode.values.firstWhere(
          (e) => e.name == saved,
          orElse: () => ThemeMode.system,
        );
      }
    });
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    await withPrefs(
      'save theme mode',
      (prefs) => prefs.setString(_prefsKey, mode.name),
    );
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, ThemeMode>(
  ThemeNotifier.new,
);
