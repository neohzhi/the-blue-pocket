import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart' as geo;

/// Opens this app's page in the phone's system settings, where permissions
/// such as notifications and location can be changed once the system has
/// stopped asking. Returns whether it opened; never throws.
///
/// The plugin that does the work is named here and nowhere else, so changing
/// it later is a one-file change.
Future<bool> openAppSystemSettings() async {
  try {
    return await geo.Geolocator.openAppSettings();
  } catch (e, st) {
    debugPrint('Opening system settings failed: $e\n$st');
    return false;
  }
}
