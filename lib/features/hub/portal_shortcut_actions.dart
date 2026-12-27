import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/providers/portal_shortcuts_provider.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// What a portal's "add to Home Screen" control shows.
enum PortalShortcutButtonState {
  /// Pinning isn't available here, or the link can't be pinned.
  hidden,

  /// Tap to add the shortcut.
  available,

  /// The launcher's confirmation prompt is open.
  awaiting,

  /// Already on the Home Screen.
  added,
}

/// What a portal's "add to Home Screen" control should show right now.
PortalShortcutButtonState portalShortcutButtonState(
  PortalShortcutsState shortcuts,
  PortalLink link,
) {
  if (!shortcuts.supported || !kPinnablePortalLinks.contains(link)) {
    return PortalShortcutButtonState.hidden;
  }
  if (shortcuts.awaiting.contains(link.id)) {
    return PortalShortcutButtonState.awaiting;
  }
  if (shortcuts.pinned.contains(link.id)) {
    return PortalShortcutButtonState.added;
  }
  return PortalShortcutButtonState.available;
}

/// Shared by the Student Hub and the Widgets & Shortcuts screen, so both behave and
/// read identically: ask the launcher to pin [link], then report the outcome.
/// [isMounted] is the calling State's `mounted`.
Future<void> requestPortalShortcut(
  BuildContext context,
  WidgetRef ref,
  PortalLink link, {
  required bool Function() isMounted,
}) async {
  final t = ref.read(localeProvider.notifier).t;
  final notifier = ref.read(portalShortcutsProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  final scheme = Theme.of(context).colorScheme;
  final title = t(link.titleKey);

  if (ref.read(portalShortcutsProvider).pinned.contains(link.id)) {
    showAppSnackBar(
      messenger,
      scheme,
      t('hub_shortcut_already_snackbar', {'title': title}),
    );
    return;
  }

  unawaited(HapticFeedback.lightImpact());
  final outcome = await notifier.requestPin(link, t);
  if (!isMounted()) return;

  // A declined prompt is a deliberate choice, so it gets no message.
  final message = switch (outcome) {
    PortalPinOutcome.added => t('hub_shortcut_added_snackbar', {
      'title': title,
    }),
    PortalPinOutcome.failed ||
    PortalPinOutcome.unsupported => t('hub_shortcut_failed_snackbar'),
    PortalPinOutcome.dismissed || PortalPinOutcome.busy => null,
  };
  if (message != null) showAppSnackBar(messenger, scheme, message);
}
