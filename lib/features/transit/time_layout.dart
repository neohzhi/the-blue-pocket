import 'package:material_ui/material_ui.dart';

/// How departure times are laid out across the whole schedule section.
///
/// Decided once for every card header and every stop row, so when one time
/// drops below its label they all do, and when one stays at the right they all
/// stay. Times always follow the phone's font size; nothing here shrinks them.
class TimeLayout {
  /// Times sit under their badge / stop name instead of at the right.
  final bool stacked;

  const TimeLayout({required this.stacked});

  static const natural = TimeLayout(stacked: false);

  @override
  bool operator ==(Object other) =>
      other is TimeLayout && other.stacked == stacked;

  @override
  int get hashCode => stacked.hashCode;
}

class TimeLayoutScope extends InheritedWidget {
  final TimeLayout layout;

  const TimeLayoutScope({
    super.key,
    required this.layout,
    required super.child,
  });

  static TimeLayout of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TimeLayoutScope>()?.layout ??
      TimeLayout.natural;

  @override
  bool updateShouldNotify(TimeLayoutScope oldWidget) =>
      layout != oldWidget.layout;
}
