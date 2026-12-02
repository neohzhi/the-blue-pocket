import 'package:material_ui/material_ui.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart';
import 'package:url_launcher/url_launcher.dart' as standard_launcher;

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Opens [rawUrl] in a custom tab (http/https) or hands it to the platform (tel:, mailto:, ...).
/// Shows a snack bar naming [title] when the link cannot be opened.
Future<void> openExternalLink(
  BuildContext context, {
  required Translate t,
  required String rawUrl,
  required String title,
}) async {
  final uri = Uri.parse(rawUrl);

  try {
    if (uri.scheme == 'http' || uri.scheme == 'https') {
      await launchUrl(
        uri,
        customTabsOptions: CustomTabsOptions(
          colorSchemes: CustomTabsColorSchemes.defaults(
            toolbarColor: Theme.of(context).colorScheme.primary,
          ),
          shareState: CustomTabsShareState.on,
          urlBarHidingEnabled: true,
          showTitle: true,
        ),
        safariVCOptions: SafariViewControllerOptions(
          preferredBarTintColor: Theme.of(context).colorScheme.primary,
          preferredControlTintColor: Colors.white,
          barCollapsingEnabled: true,
          dismissButtonStyle: SafariViewControllerDismissButtonStyle.close,
        ),
      );
    } else {
      await standard_launcher.launchUrl(uri);
    }
  } catch (e, st) {
    debugPrint('Open link failed ($title): $e\n$st');
    if (context.mounted) {
      showAppSnackBar(
        ScaffoldMessenger.of(context),
        Theme.of(context).colorScheme,
        t('hub_err_open', {'title': title}),
      );
    }
  }
}
