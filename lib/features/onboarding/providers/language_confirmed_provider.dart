import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';

/// Whether the person has been through the first-run language step. Kept apart
/// from consent so a terms update can ask for consent again without asking for
/// a language again.
class LanguageConfirmedNotifier extends Notifier<bool> {
  static const _key = 'language_confirmed';

  @override
  bool build() => false;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Anyone who already accepted the terms used the app before this step
      // existed, so they already have a language and are never asked.
      final alreadyOnboarded =
          (prefs.getInt(ConsentNotifier.acceptedVersionKey) ?? 0) > 0;
      state = prefs.getBool(_key) ?? alreadyOnboarded;
    } catch (e, st) {
      debugPrint('Language-confirmed load failed: $e\n$st');
    }
  }

  Future<void> confirm() async {
    state = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
    } catch (e, st) {
      debugPrint('Language-confirmed save failed: $e\n$st');
    }
  }
}

final languageConfirmedProvider =
    NotifierProvider<LanguageConfirmedNotifier, bool>(
      LanguageConfirmedNotifier.new,
    );
