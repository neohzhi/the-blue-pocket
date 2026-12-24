import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';

/// Whether the person has been through the intro slides on first run, so that
/// closing the app on the consent screen resumes there rather than replaying
/// them. Kept apart from consent for the same reason as the language step.
class IntroSeenNotifier extends Notifier<bool> {
  static const key = 'intro_seen';

  @override
  bool build() => false;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Anyone who already accepted the terms used the app before the intro
      // existed and is never shown it (Settings can replay it).
      final alreadyOnboarded =
          (prefs.getInt(ConsentNotifier.acceptedVersionKey) ?? 0) > 0;
      state = prefs.getBool(key) ?? alreadyOnboarded;
    } catch (e, st) {
      debugPrint('Intro-seen load failed: $e\n$st');
    }
  }

  Future<void> markSeen() async {
    if (state) return;
    state = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, true);
    } catch (e, st) {
      debugPrint('Intro-seen save failed: $e\n$st');
    }
  }
}

final introSeenProvider = NotifierProvider<IntroSeenNotifier, bool>(
  IntroSeenNotifier.new,
);
