import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/storage/safe_prefs.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';

class CampusNotifier extends Notifier<int> {
  static const _prefsKey = 'campus_index';

  @override
  int build() => 0;

  Future<void> load() async {
    await withPrefs('load campus', (prefs) async {
      final saved = prefs.getInt(_prefsKey);
      if (saved != null && saved >= 0 && saved < campuses.length) {
        state = saved;
      }
    });
  }

  Future<void> setCampus(int index) async {
    if (index < 0 || index >= campuses.length || state == index) return;

    state = index;

    await withPrefs('save campus', (prefs) => prefs.setInt(_prefsKey, index));
  }
}

final campusProvider = NotifierProvider<CampusNotifier, int>(
  CampusNotifier.new,
);
