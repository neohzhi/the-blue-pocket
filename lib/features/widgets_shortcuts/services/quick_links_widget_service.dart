import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// iOS "Quick Links" widget (PortalLinksWidget in the BusWidget extension).
///
/// iOS has no API for an app to place a widget, so the app can only explain how to
/// add it and, afterwards, notice that it is there.
class QuickLinksWidgetService {
  QuickLinksWidgetService._();

  /// Must equal `PortalLinksWidget.kind` in BusWidgetBundle.swift.
  static const String iOSKind = 'PortalLinksWidget';

  /// App Group shared with the widget extension (same one the bus widget uses).
  static const String _appGroupId = 'group.my.unimap.the_blue_pocket.widget';

  /// Must equal the key read by `PortalLinksStrings.links` in BusWidgetBundle.swift.
  static const String _layoutKey = 'portal_links_layout';

  /// Tells the iOS widget which portals to show and in what order (the Student Hub
  /// layout), then reloads it. The widget falls back to its default list when nothing
  /// has been published. No-op off iOS.
  static Future<void> publishLayout(List<String> visibleIds) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      await HomeWidget.setAppGroupId(_appGroupId);
      await HomeWidget.saveWidgetData<String>(
        _layoutKey,
        jsonEncode(visibleIds),
      );
      await HomeWidget.updateWidget(iOSName: iOSKind);
    } catch (e) {
      debugPrint('QuickLinksWidgetService.publishLayout failed: $e');
    }
  }

  /// Whether a Quick Links widget is on a Home Screen. Display only, so an
  /// unreadable answer is reported as "not added".
  static Future<bool> isPlacedOnIOS() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return false;
    try {
      final widgets = await HomeWidget.getInstalledWidgets();
      return widgets.any((w) => w.iOSKind == iOSKind);
    } catch (e) {
      debugPrint('QuickLinksWidgetService.isPlacedOnIOS failed: $e');
      return false;
    }
  }
}
