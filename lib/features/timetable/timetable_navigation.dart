import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/timetable_screen.dart';

const String kTimetableRouteName = 'timetable';

/// The timetable screen, named so [openTimetable] can tell it is already shown.
Route<void> timetableRoute() => MaterialPageRoute(
  settings: const RouteSettings(name: kTimetableRouteName),
  builder: (_) => const TimetableScreen(),
);

/// Shows the timetable unless it is already the screen on top, so a second tap
/// on a reminder does not stack another copy. The screen handles its own
/// loading and "no group chosen" states, which matters on a cold start when
/// the timetable data is still loading.
void openTimetable(NavigatorState navigator) {
  var onTimetable = false;
  // Returning true stops at once, so this only reads the top route.
  navigator.popUntil((route) {
    onTimetable = route.settings.name == kTimetableRouteName;
    return true;
  });
  if (!onTimetable) navigator.push(timetableRoute());
}
