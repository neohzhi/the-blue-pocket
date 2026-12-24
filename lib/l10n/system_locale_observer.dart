import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/widgets.dart' show WidgetsBindingObserver;

/// Tells the app when the phone's language changes while it is running, for
/// example after the person picks a language for this app in the phone's
/// Settings (Android 13+ applies that without restarting the app).
class SystemLocaleObserver with WidgetsBindingObserver {
  SystemLocaleObserver(this._onChanged);

  final Future<void> Function(List<Locale> locales) _onChanged;

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (locales == null || locales.isEmpty) return;
    unawaited(_onChanged(locales));
  }
}
