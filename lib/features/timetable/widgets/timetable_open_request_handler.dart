import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_navigation.dart';

/// Opens the timetable for each reminder tap, once the app itself is on screen.
///
/// Place it only where the app is shown, so a tap during first run or
/// re-consent never skips that flow and is honoured afterwards. It listens with
/// `listenManual` because a watching widget stops hearing providers while a
/// screen covers it, and the person is often on one when they tap a reminder.
class TimetableOpenRequestHandler extends ConsumerStatefulWidget {
  const TimetableOpenRequestHandler({
    super.key,
    required this.child,
    this.showTimetable = openTimetable,
  });

  final Widget child;

  /// Replaceable in tests, which have no timetable data to show.
  final void Function(NavigatorState navigator) showTimetable;

  @override
  ConsumerState<TimetableOpenRequestHandler> createState() =>
      _TimetableOpenRequestHandlerState();
}

class _TimetableOpenRequestHandlerState
    extends ConsumerState<TimetableOpenRequestHandler> {
  /// The last request acted on; see [timetableOpenRequestProvider].
  int _handled = 0;
  bool _queued = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(timetableOpenRequestProvider, (_, _) => _queue());
    _queue();
  }

  /// Waits for a frame so the screen never changes in the middle of a build.
  void _queue() {
    if (_queued || ref.read(timetableOpenRequestProvider) == _handled) return;
    _queued = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _queued = false;
        if (!mounted) return;
        _handled = ref.read(timetableOpenRequestProvider);
        widget.showTimetable(Navigator.of(context));
      })
      ..scheduleFrame();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
