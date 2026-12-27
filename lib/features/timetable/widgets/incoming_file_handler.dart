import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/providers/incoming_file_provider.dart';
import 'package:the_blue_pocket/features/timetable/timetable_navigation.dart';
import 'package:the_blue_pocket/features/timetable/timetable_share_actions.dart';

/// Offers a timetable file that another app opened with Blue Pocket: shows the
/// timetable and asks before importing. Nothing changes unless the person
/// confirms.
///
/// Place it only where the app itself is on screen, so a file that arrives
/// during first run or re-consent waits for it. It listens with `listenManual`
/// because a watching widget stops hearing providers while a screen covers it,
/// and the file usually arrives with the person on a screen above the shell.
/// Imports one file at a time: a newer one waits for the open confirmation to
/// close, and if several arrive first the newest is used.
class IncomingTimetableFileHandler extends ConsumerStatefulWidget {
  const IncomingTimetableFileHandler({
    super.key,
    required this.child,
    this.showTimetable = openTimetable,
  });

  final Widget child;

  /// Replaceable in tests, which have no timetable data to show.
  final void Function(NavigatorState navigator) showTimetable;

  @override
  ConsumerState<IncomingTimetableFileHandler> createState() =>
      _IncomingTimetableFileHandlerState();
}

class _IncomingTimetableFileHandlerState
    extends ConsumerState<IncomingTimetableFileHandler> {
  bool _queued = false;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(incomingTimetableFileProvider, (_, file) {
      if (file != null) _queue();
    });
    ref.listenManual(timetableImportBusyProvider, (_, busy) {
      if (!busy && ref.read(incomingTimetableFileProvider) != null) _queue();
    });
    if (ref.read(incomingTimetableFileProvider) != null) _queue();
  }

  /// Waits for a frame so the import never starts in the middle of a build.
  void _queue() {
    if (_queued || _importing || ref.read(timetableImportBusyProvider)) return;
    _queued = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _queued = false;
        if (!mounted || ref.read(timetableImportBusyProvider)) return;
        final bytes = ref.read(incomingTimetableFileProvider.notifier).take();
        if (bytes != null) unawaited(_import(bytes));
      })
      ..scheduleFrame();
  }

  Future<void> _import(Uint8List bytes) async {
    _importing = true;
    try {
      widget.showTimetable(Navigator.of(context));
      await importTimetableBytes(context, bytes);
    } finally {
      _importing = false;
    }
    if (mounted && ref.read(incomingTimetableFileProvider) != null) _queue();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
