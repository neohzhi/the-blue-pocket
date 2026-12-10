import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/features/settings/widgets/settings_section.dart';
import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/services/reminder_service.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class ReminderSettingsScreen extends ConsumerStatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  ConsumerState<ReminderSettingsScreen> createState() =>
      _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState
    extends ConsumerState<ReminderSettingsScreen> {
  late Future<bool> _permitted = ReminderService.permissionGranted();

  Future<void> _setEnabled(bool on) async {
    final notifier = ref.read(reminderPrefsProvider.notifier);
    if (!on) return notifier.setEnabled(false);

    final t = ref.read(translationProvider);
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (ref.read(timetableSelectionProvider) == null) {
      showAppSnackBar(messenger, scheme, t('reminders_need_group'));
      return;
    }
    if (await ReminderService.requestPermission()) {
      await notifier.setEnabled(true);
    } else {
      showAppSnackBar(messenger, scheme, t('reminders_blocked'));
    }
    if (mounted) {
      setState(() {
        _permitted = ReminderService.permissionGranted();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final prefs = ref.watch(reminderPrefsProvider);
    final theme = Theme.of(context);
    final bottom = MediaQuery.of(context).padding.bottom + 30.0;

    return GlassScaffold(
      appBar: AppBar(title: Text(t('reminders_title')), centerTitle: true),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(0, 12, 0, bottom),
          children: [
            GroupedCard(
              child: SwitchListTile(
                title: Text(t('reminders_switch')),
                value: prefs.enabled,
                onChanged: _setEnabled,
              ),
            ),
            FutureBuilder<bool>(
              future: _permitted,
              builder: (context, snapshot) =>
                  prefs.enabled && snapshot.data == false
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(32, 12, 32, 0),
                      child: Text(
                        t('reminders_blocked'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 28),
            SettingsSection(
              title: t('reminders_lead_label'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    for (final minutes in kReminderLeadMinutes)
                      ButtonSegment(
                        value: minutes,
                        label: Text('$minutes'),
                        tooltip: t('reminders_lead_a11y', {
                          'minutes': '$minutes',
                        }),
                      ),
                  ],
                  selected: {prefs.leadMinutes},
                  onSelectionChanged: prefs.enabled
                      ? (selection) => ref
                            .read(reminderPrefsProvider.notifier)
                            .setLeadMinutes(selection.first)
                      : null,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 20, 32, 0),
              child: Text(
                t('reminders_footer'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
