import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

/// Makes [selection] the person's timetable. It asks first when that would
/// delete their edits and removals, or when they have added classes that could
/// carry over. Returns whether the choice was made.
Future<bool> chooseTimetable(
  BuildContext context,
  TimetableSelection selection,
) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final l10n = container.read(l10nProvider);
  final impact = switchImpact(
    next: selection,
    overrides: container.read(timetableOverridesProvider),
  );
  var keepAdded = true;
  if (impact.needsConfirm) {
    final losingCount = '${impact.groupBound}';
    if (impact.offersKeepAdded) {
      // Edits and removals go with the old group; the person decides about the
      // classes they added, which have no dates and would otherwise keep
      // repeating in the new timetable.
      final deleting = impact.groupBound > 0;
      final choice = await showGlassConfirmDialogWithToggle(
        context,
        title: l10n.timetable_switch_title,
        body: deleting ? l10n.timetable_switch_body(losingCount) : null,
        confirmLabel: deleting
            ? l10n.timetable_switch_confirm
            : l10n.timetable_keep_confirm,
        cancelLabel: l10n.action_cancel,
        toggleLabel: l10n.timetable_keep_toggle('${impact.added}'),
        destructive: deleting,
      );
      if (!choice.confirmed || !context.mounted) return false;
      keepAdded = choice.toggled;
    } else {
      final confirmed = await showGlassConfirmDialog(
        context,
        title: l10n.timetable_switch_title,
        body: l10n.timetable_switch_body(losingCount),
        confirmLabel: l10n.timetable_switch_confirm,
        cancelLabel: l10n.action_cancel,
        destructive: true,
      );
      if (!confirmed || !context.mounted) return false;
    }
  }
  await container
      .read(timetableOverridesProvider.notifier)
      .discardForSelection(selection, keepAdded: keepAdded);
  await container.read(timetableSelectionProvider.notifier).select(selection);
  return true;
}
