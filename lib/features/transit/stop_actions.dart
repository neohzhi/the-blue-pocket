import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';

Future<PoiLookupResult?> pickStopDestination(
  BuildContext context,
  AppLocalizations l10n,
  String stopName,
  List<PoiLookupResult> options,
) {
  return showOptionSheet<PoiLookupResult>(
    context,
    title: l10n.transit_stop_pick_destination_title,
    description: l10n.transit_stop_pick_destination_body(stopName),
    options: [
      for (final option in options)
        SheetOption(value: option, label: option.poi.localizedLabel(l10n)),
    ],
  );
}

void showStopMessage(BuildContext context, String message) {
  showAppSnackBar(
    ScaffoldMessenger.of(context),
    Theme.of(context).colorScheme,
    message,
    icon: Icons.info_outline_rounded,
  );
}
