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
  static const String _appGroupId = 'group.com.thebluepocket.app';

  /// Must equal the key read by `PortalLinksStrings.links` in BusWidgetBundle.swift.
  static const String _layoutKey = 'portal_links_layout';

  /// Portal titles in the app's own language, as a JSON object of id to title. Must
  /// equal `PortalLinksStrings.titlesKey` in BusWidgetBundle.swift.
  static const String _titlesKey = 'portal_links_titles';

  /// The widget's caption in the app's language. Must equal
  /// `PortalLinksStrings.nameKey` in BusWidgetBundle.swift.
  static const String _nameKey = 'portal_links_name';

  /// Whether this build talks to the iOS widget at all. Check it before doing any
  /// work that only the widget needs (such as loading translations).
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Tells the iOS widget which portals to show and in what order (the Student Hub
  /// layout) and how to title them in the app's language, then reloads it. The
  /// widget falls back to its own default list and phone-language titles when
  /// nothing has been published. No-op off iOS.
  static Future<void> publishLayout(
    List<String> visibleIds, {
    Map<String, String>? titles,
    String? widgetName,
  }) async {
    if (!supported) return;
    try {
      await HomeWidget.setAppGroupId(_appGroupId);
      await HomeWidget.saveWidgetData<String>(
        _layoutKey,
        jsonEncode(visibleIds),
      );
      if (titles != null) {
        await HomeWidget.saveWidgetData<String>(_titlesKey, jsonEncode(titles));
      }
      if (widgetName != null) {
        await HomeWidget.saveWidgetData<String>(_nameKey, widgetName);
      }
      await HomeWidget.updateWidget(iOSName: iOSKind);
    } catch (e) {
      debugPrint('QuickLinksWidgetService.publishLayout failed: $e');
    }
  }

  /// Clears persisted iOS App Group data so the Quick Links widget falls back
  /// to defaults after an app-data reset. No-op off iOS.
  static Future<void> clear() async {
    if (!supported) return;
    try {
      await HomeWidget.setAppGroupId(_appGroupId);
      await HomeWidget.saveWidgetData<String>(_layoutKey, null);
      await HomeWidget.saveWidgetData<String>(_titlesKey, null);
      await HomeWidget.saveWidgetData<String>(_nameKey, null);
      await HomeWidget.updateWidget(iOSName: iOSKind);
    } catch (e) {
      debugPrint('QuickLinksWidgetService.clear failed: $e');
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
