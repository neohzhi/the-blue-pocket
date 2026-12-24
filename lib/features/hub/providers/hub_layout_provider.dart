import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/layout/hub_layout.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/services/quick_links_widget_service.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

const String _prefsKey = 'hub_layout';

/// The user's Student Hub layout (which academic cards show, and their order).
///
/// Loaded before the first frame (see bootstrap) so the Hub never flashes the default
/// order. It stays on the device and is part of no account or backup.
class HubLayoutNotifier extends Notifier<HubLayout> {
  @override
  HubLayout build() {
    // The iOS widget shows portal titles in the app's language, so a language
    // change (including the one load() finds at startup) must reach it too.
    ref.listen(localeProvider, (previous, next) {
      if (previous != next) _publishToWidgets();
    });
    return const HubLayout();
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = HubLayout.fromJson(prefs.getString(_prefsKey));
    } catch (e) {
      debugPrint('HubLayoutNotifier.load failed: $e');
    }
  }

  /// Publishes the current layout and titles to the iOS Quick Links widget.
  /// Deferred post-frame at startup so it does not block first frame or race
  /// with `localeProvider.load()`.
  Future<void> publishToWidgets() => _publishToWidgets();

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

  /// Lets the iOS Quick Links widget follow the same order and the app's language
  /// (no-op elsewhere, and before anything else so tests need no asset bundle).
  Future<void> _publishToWidgets() async {
    if (!QuickLinksWidgetService.supported) return;
    await ensureTranslationsLoaded();
    // Read after the await: whatever is current now is what gets published.
    final language = ref.read(localeProvider);
    String t(String key) => translateKey(language, key);
    await QuickLinksWidgetService.publishLayout(
      [for (final l in state.visible(kAcademicLinks)) l.id],
      titles: {for (final l in kAcademicLinks) l.id: t(l.titleKey)},
      widgetName: t('ws_quick_links_widget_name'),
    );
  }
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
