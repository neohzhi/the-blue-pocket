import 'package:material_ui/material_ui.dart';

/// Consumes route pushes coming from the platform (e.g. the widget's
/// `thebluepocket://openTransit?routeId=...` launch URI, which the engine turns
/// into the route "/?routeId=..."). The app is a single `home` screen with no
/// named routes, so letting the navigator see them throws "Could not find a
/// generator for route". The widget tap itself is handled by `HomeWidget`
/// (see `_handleWidgetLaunch`), not by route navigation.
class PlatformRouteSink with WidgetsBindingObserver {
  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async => true;
}
