import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the Student Hub's "secure in-app browser" notice is shown.
///
/// Preloaded in `bootstrap()` so [HubScreen] renders at its final height on
/// frame 1 instead of shifting after an async `SharedPreferences` read.
class HubSecureBannerNotifier extends Notifier<bool> {
  static const prefsKey = 'hide_secure_banner';

  @override
  bool build() => true;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = !(prefs.getBool(prefsKey) ?? false);
    } catch (e, st) {
      debugPrint('HubSecureBannerNotifier.load failed: $e\n$st');
    }
  }

  Future<void> dismiss() async {
    if (!state) return;
    state = false;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsKey, true);
    } catch (e, st) {
      // The dismissal still applies for the current session.
      debugPrint('HubSecureBannerNotifier.dismiss failed: $e\n$st');
    }
  }
}

final hubSecureBannerProvider = NotifierProvider<HubSecureBannerNotifier, bool>(
  HubSecureBannerNotifier.new,
);
