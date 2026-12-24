import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/dismissible_banner.dart';

/// Dismissible note explaining that links open in a secure in-app browser.
///
/// Now a thin wrapper over the shared [DismissibleBanner], so the Hub and every other
/// screen using that note look and behave the same.
class SecureBanner extends StatelessWidget {
  final String message;
  final String dismissLabel;
  final VoidCallback onDismiss;

  const SecureBanner({
    super.key,
    required this.message,
    required this.dismissLabel,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return DismissibleBanner(
      message: message,
      dismissLabel: dismissLabel,
      onDismiss: onDismiss,
    );
  }
}
