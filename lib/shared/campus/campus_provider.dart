import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/shared/campus/campus_data.dart';

class CampusNotifier extends Notifier<int> {
  static const _prefsKey = 'campus_index';

  @override
  int build() => 0;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_prefsKey);
      if (saved != null && saved >= 0 && saved < campuses.length) {
        state = saved;
      }
    } catch (_) {}
  }

  Future<void> setCampus(int index) async {
    if (state == index) return;

    state = index;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefsKey, index);
    } catch (_) {}
  }
}

final campusProvider = NotifierProvider<CampusNotifier, int>(
  CampusNotifier.new,
);
