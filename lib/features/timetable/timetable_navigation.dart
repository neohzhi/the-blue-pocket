import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/timetable_screen.dart';

const String kTimetableRouteName = 'timetable';

final Expando<int> _mountedTimetableRoutes = Expando<int>('timetable_routes');

class _TimetableRoute extends MaterialPageRoute<void> {
  NavigatorState? _hostNavigator;

  _TimetableRoute()
    : super(
        settings: const RouteSettings(name: kTimetableRouteName),
        builder: (_) => const TimetableScreen(),
      );

  @override
  void install() {
    super.install();
    final nav = navigator;
    if (nav != null) {
      _hostNavigator = nav;
      _mountedTimetableRoutes[nav] = (_mountedTimetableRoutes[nav] ?? 0) + 1;
    }
  }

  @override
  void dispose() {
    final nav = _hostNavigator;
    if (nav != null) {
      final count = (_mountedTimetableRoutes[nav] ?? 1) - 1;
      _mountedTimetableRoutes[nav] = count < 0 ? 0 : count;
      _hostNavigator = null;
    }
    super.dispose();
  }
}

/// The timetable screen, named so [openTimetable] can tell it is already shown.
Route<void> timetableRoute() => _TimetableRoute();

/// Shows the timetable, bringing an existing one to the front instead of
/// stacking another copy above sub-screens or modals. The screen handles its
/// own loading and "no group chosen" states, which matters on a cold start
/// when the timetable data is still loading.
void openTimetable(NavigatorState navigator) {
  if ((_mountedTimetableRoutes[navigator] ?? 0) > 0) {
    navigator.popUntil((route) => route.settings.name == kTimetableRouteName);
    return;
  }
  navigator.push(timetableRoute());
}
