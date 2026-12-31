import 'package:material_ui/material_ui.dart';

/// Floating, rounded message bar shared by every screen that reports a
/// transient message, so they all look and behave the same.
void showAppSnackBar(
  ScaffoldMessengerState messenger,
  ColorScheme scheme,
  String message, {
  IconData? icon,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final hasAction = actionLabel != null && onAction != null;
  final accessibleNavigation =
      messenger.mounted &&
      (MediaQuery.maybeAccessibleNavigationOf(messenger.context) ?? false);
  final persist = hasAction && accessibleNavigation;

  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        duration: Duration(seconds: hasAction ? 6 : 4),
        persist: persist,
        showCloseIcon: persist,
        closeIconColor: scheme.onInverseSurface,
        content: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: scheme.inversePrimary),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: scheme.onInverseSurface, fontSize: 14),
              ),
            ),
            if (hasAction) ...[
              const SizedBox(width: 16),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: scheme.inversePrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                onPressed: () {
                  messenger.hideCurrentSnackBar();
                  onAction();
                },
                child: Text(
                  actionLabel,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
      ),
    );
}
