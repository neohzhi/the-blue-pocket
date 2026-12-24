import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart'
    show MethodCall, MethodChannel, MissingPluginException;

/// Receives a timetable file that another app opened with Blue Pocket
/// ("Open with"). Android only: elsewhere nothing answers and nothing arrives.
class SharedTimetableChannel {
  static const _channel = MethodChannel(
    'com.thebluepocket.app/shared_timetable',
  );

  /// Calls [onFile] with the file that started the app, if any, and with every
  /// file opened while it runs. A file that could not be read arrives empty.
  static Future<void> init({required void Function(Uint8List) onFile}) async {
    _channel.setMethodCallHandler((MethodCall call) async {
      final bytes = call.arguments;
      if (call.method == 'opened' && bytes is Uint8List) onFile(bytes);
    });
    try {
      final initial = await _channel.invokeMethod<Uint8List>('takeInitial');
      if (initial != null) onFile(initial);
    } on MissingPluginException {
      // Not Android.
    } catch (e, st) {
      debugPrint('Reading the file the app was opened with failed: $e\n$st');
    }
  }
}
