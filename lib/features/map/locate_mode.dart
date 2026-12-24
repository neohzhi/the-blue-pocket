/// The three states of the "locate me" button.
///
/// * [idle]: the camera is wherever the user left it.
/// * [centered]: the camera was centred on the user, north up.
/// * [following]: the camera follows the user's puck, turning with their
///   heading (or staying north up when the system asks for reduced motion).
enum LocateMode { idle, centered, following }

/// What one tap on the button does from [mode].
///
/// Tapping while following returns to north-up [LocateMode.centered] rather
/// than [LocateMode.idle], so the button never lands on a state that does
/// nothing visible.
LocateMode nextLocateMode(LocateMode mode) => switch (mode) {
  LocateMode.idle => LocateMode.centered,
  LocateMode.centered => LocateMode.following,
  LocateMode.following => LocateMode.centered,
};

/// Any camera move the user makes themselves (pan, pinch, rotate) or that the
/// app makes for another reason (campus switch, opening a place) ends both
/// centred and following, because the camera is no longer tied to the user.
LocateMode afterCameraMovedAway(LocateMode mode) => LocateMode.idle;
