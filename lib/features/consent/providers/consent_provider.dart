import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/legal/legal_content.dart'
    show kLegalVersion;

/// Version of the Terms and Privacy Policy the app currently asks people to
/// accept. It follows `kLegalVersion` in `legal_content.dart`: raise that one
/// when the text changes materially, which invalidates prior consent and shows
/// the re-consent screen.
const int kTermsVersion = kLegalVersion;

/// Device-level record of which version of the legal documents was accepted.
///
/// The state is the accepted version (0 = never accepted). It lives only in this
/// device's SharedPreferences: the app has no backup, export or import path
/// that could carry it elsewhere, and Android backup is switched off.
class ConsentNotifier extends Notifier<int> {
  static const acceptedVersionKey = 'accepted_terms_version';

  /// When the documents were accepted: UTC, ISO 8601 (for example
  /// `2026-11-15T09:30:00.000Z`). Kept for the record; nothing reads it back.
  static const acceptedAtKey = 'accepted_terms_at';

  @override
  int build() => 0;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = prefs.getInt(acceptedVersionKey) ?? 0;
    } catch (e, st) {
      debugPrint('Consent load failed: $e\n$st');
      // Fail closed: state stays at its default (not accepted), so the
      // consent gate is (re-)shown instead of the app hanging on startup.
    }
  }

  /// Records acceptance of [kTermsVersion]. Returns false, and leaves the state
  /// unchanged so the gate stays up and the person can try again, if the
  /// record could not be saved.
  ///
  /// SharedPreferences cannot write several keys in one transaction, so the
  /// version is written last: the gate trusts only the version, which means an
  /// interrupted save can never count as consent.
  Future<bool> accept({DateTime? at}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stamp = (at ?? DateTime.now()).toUtc().toIso8601String();

      final stampSaved = await prefs.setString(acceptedAtKey, stamp);
      final versionSaved =
          stampSaved && await prefs.setInt(acceptedVersionKey, kTermsVersion);
      if (!versionSaved) {
        debugPrint('Consent save was not accepted by storage.');
        return false;
      }

      state = kTermsVersion;
      return true;
    } catch (e, st) {
      debugPrint('Consent save failed: $e\n$st');
      return false;
    }
  }
}

final consentProvider = NotifierProvider<ConsentNotifier, int>(
  ConsentNotifier.new,
);
