/// Decides whether a pointer release on the map is a deliberate one-finger tap.
///
/// A release only counts when exactly one finger was involved and it ended
/// within [slop] of where it started. Two-finger gestures (pinch, rotate, and
/// Mapbox's two-finger tap to zoom out) never count, however little the
/// fingers moved, so they can't open a pin by accident.
///
/// Pure Dart on purpose so it can be unit-tested without a widget tree.
class MapTapTracker {
  MapTapTracker({
    this.slop = 10.0,
    this.staleAfter = const Duration(seconds: 1),
  });

  /// Largest finger travel, in logical pixels, that still counts as a tap.
  final double slop;

  /// A finger not seen for this long is treated as gone. Guards against a lost
  /// up/cancel event leaving the tracker stuck in multi-touch forever.
  final Duration staleAfter;

  /// Last time each active pointer was seen, keyed by pointer id.
  final Map<int, Duration> _lastSeen = {};

  bool _multiTouch = false;
  int? _tapPointer;
  double _downX = 0;
  double _downY = 0;

  /// Call on pointer down. [at] is the event's timestamp.
  void down(int pointer, double x, double y, Duration at) {
    _lastSeen.removeWhere((_, seen) => at - seen > staleAfter);
    _lastSeen[pointer] = at;

    if (_lastSeen.length > 1) {
      _multiTouch = true;
      _tapPointer = null;
    } else {
      _multiTouch = false;
      _tapPointer = pointer;
      _downX = x;
      _downY = y;
    }
  }

  /// Call on pointer move so a finger that is still moving is never stale.
  void move(int pointer, Duration at) {
    if (_lastSeen.containsKey(pointer)) _lastSeen[pointer] = at;
  }

  /// Call on pointer up. Returns true when this release completes a tap.
  bool up(int pointer, double x, double y) {
    _lastSeen.remove(pointer);

    final dx = x - _downX;
    final dy = y - _downY;
    final isTap =
        !_multiTouch &&
        _tapPointer == pointer &&
        dx * dx + dy * dy <= slop * slop;

    _tapPointer = null;
    if (_lastSeen.isEmpty) _multiTouch = false;
    return isTap;
  }

  /// Call on pointer cancel (the system took the gesture).
  void cancel(int pointer) {
    _lastSeen.remove(pointer);
    _tapPointer = null;
    if (_lastSeen.isEmpty) _multiTouch = false;
  }
}
