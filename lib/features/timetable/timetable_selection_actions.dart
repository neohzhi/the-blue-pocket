import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Makes [selection] the person's timetable. It asks first when that would
/// delete their edits and removals, or when they have added classes that could
/// carry over. Returns whether the choice was made.
Future<bool> chooseTimetable(
  BuildContext context,
  TimetableSelection selection,
) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final t = container.read(translationProvider);
  final impact = switchImpact(
    next: selection,
    overrides: container.read(timetableOverridesProvider),
  );
  var keepAdded = true;
  if (impact.needsConfirm) {
    final losing = {'count': '${impact.groupBound}'};
    if (impact.offersKeepAdded) {
      // Edits and removals go with the old group; the person decides about the
      // classes they added, which have no dates and would otherwise keep
      // repeating in the new timetable.
      final deleting = impact.groupBound > 0;
      final choice = await showGlassConfirmDialogWithToggle(
        context,
        title: t('timetable_switch_title'),
        body: deleting ? t('timetable_switch_body', losing) : null,
        confirmLabel: deleting
            ? t('timetable_switch_confirm')
            : t('timetable_keep_confirm'),
        cancelLabel: t('action_cancel'),
        toggleLabel: t('timetable_keep_toggle', {'count': '${impact.added}'}),
        destructive: deleting,
      );
      if (!choice.confirmed || !context.mounted) return false;
      keepAdded = choice.toggled;
    } else {
      final confirmed = await showGlassConfirmDialog(
        context,
        title: t('timetable_switch_title'),
        body: t('timetable_switch_body', losing),
        confirmLabel: t('timetable_switch_confirm'),
        cancelLabel: t('action_cancel'),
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
