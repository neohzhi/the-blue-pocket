import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A timetable file another app opened with Blue Pocket, held until the app
/// shell can act on it. First run and re-consent come first, so a file that
/// arrives during them is not lost or acted on too early.
class IncomingTimetableFileNotifier extends Notifier<Uint8List?> {
  @override
  Uint8List? build() => null;

  void offer(Uint8List bytes) => state = bytes;

  /// The waiting file, and forgets it.
  Uint8List? take() {
    final bytes = state;
    state = null;
    return bytes;
  }
}

final incomingTimetableFileProvider =
    NotifierProvider<IncomingTimetableFileNotifier, Uint8List?>(
      IncomingTimetableFileNotifier.new,
    );
