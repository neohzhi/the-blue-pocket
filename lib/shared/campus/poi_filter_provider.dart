import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/shared/campus/poi_category.dart';

class PoiFilterNotifier extends Notifier<Map<PoiCategory, bool>> {
  static const _prefsPrefix = 'poi_filter_';

  @override
  Map<PoiCategory, bool> build() {
    return {for (final category in PoiCategory.values) category: true};
  }

  bool isVisible(PoiCategory category) => state[category] ?? true;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final updated = Map<PoiCategory, bool>.from(state);
      bool hasChanges = false;

      for (final category in PoiCategory.values) {
        final key = '$_prefsPrefix${category.name}';
        final savedValue = prefs.getBool(key);
        if (savedValue != null && updated[category] != savedValue) {
          updated[category] = savedValue;
          hasChanges = true;
        }
      }

      if (hasChanges) state = updated;
    } catch (_) {
      // Default to showing everything if storage is unavailable.
    }
  }

  void setVisible(PoiCategory category, bool value) {
    if (state[category] == value) return;
    state = {...state, category: value};

    _saveToPrefs(category, value);
  }

  Future<void> _saveToPrefs(PoiCategory category, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('$_prefsPrefix${category.name}', value);
    } catch (_) {
      // Non-fatal: the choice still applies for this session.
    }
  }

  void toggle(PoiCategory category) =>
      setVisible(category, !isVisible(category));
}

final poiFilterProvider =
    NotifierProvider<PoiFilterNotifier, Map<PoiCategory, bool>>(
      PoiFilterNotifier.new,
    );
