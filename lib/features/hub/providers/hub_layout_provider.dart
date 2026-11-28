import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/layout/hub_layout.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/services/quick_links_widget_service.dart';

const String _prefsKey = 'hub_layout';

/// The user's Student Hub layout (which academic cards show, and their order).
///
/// Loaded before the first frame (see bootstrap) so the Hub never flashes the default
/// order. It stays on the device and is part of no account or backup.
class HubLayoutNotifier extends Notifier<HubLayout> {
  @override
  HubLayout build() => const HubLayout();

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = HubLayout.fromJson(prefs.getString(_prefsKey));
    } catch (e) {
      debugPrint('HubLayoutNotifier.load failed: $e');
    }
    await _publishToWidgets();
  }

  Future<void> move(String id, int newIndex) =>
      _commit(state.moved(kAcademicLinks, id, newIndex));

  Future<void> setVisible(String id, bool visible) =>
      _commit(state.withVisible(kAcademicLinks, id, visible));

  Future<void> reset() => _commit(const HubLayout());

  Future<void> _commit(HubLayout next) async {
    if (next == state) return;
    state = next;

    try {
      final prefs = await SharedPreferences.getInstance();
      if (next.isDefault) {
        await prefs.remove(_prefsKey);
      } else {
        await prefs.setString(_prefsKey, next.toJson());
      }
    } catch (e) {
      // Still applied for this session; it just won't survive a restart.
      debugPrint('HubLayoutNotifier save failed: $e');
    }
    await _publishToWidgets();
  }

  /// Lets the iOS Quick Links widget follow the same order (no-op elsewhere).
  Future<void> _publishToWidgets() => QuickLinksWidgetService.publishLayout([
    for (final l in state.visible(kAcademicLinks)) l.id,
  ]);
}

final hubLayoutProvider = NotifierProvider<HubLayoutNotifier, HubLayout>(
  HubLayoutNotifier.new,
);

/// What the Student Hub shows, in the user's order.
final visibleAcademicLinksProvider = Provider<List<PortalLink>>(
  (ref) => ref.watch(hubLayoutProvider).visible(kAcademicLinks),
);

/// Every academic link in the user's order, hidden ones included. Used by the
/// Widgets & Shortcuts screen, where a hidden card can still be pinned.
final orderedAcademicLinksProvider = Provider<List<PortalLink>>(
  (ref) => ref.watch(hubLayoutProvider).ordered(kAcademicLinks),
);
