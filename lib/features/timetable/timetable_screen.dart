import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/reminder_settings_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_picker_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_schedule.dart';
import 'package:the_blue_pocket/features/timetable/widgets/class_tile.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  int _day = toCampusTime(DateTime.now()).weekday;

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final selection = ref.watch(timetableSelectionProvider);
    final group = ref.watch(selectedGroupProvider);
    final bottom = MediaQuery.of(context).padding.bottom + 30.0;

    return GlassScaffold(
      appBar: AppBar(
        title: Text(t('timetable_title')),
        centerTitle: true,
        actions: [
          if (group.value != null) ...[
            IconButton(
              tooltip: t('reminders_title'),
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () => _push(const ReminderSettingsScreen()),
            ),
            IconButton(
              tooltip: t('timetable_change_group'),
              icon: const Icon(Icons.swap_horiz),
              onPressed: () => _push(const TimetablePickerScreen()),
            ),
          ],
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: group.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _Message(
            title: t('timetable_load_error'),
            actionLabel: t('common_retry'),
            onAction: () => ref
              ..invalidate(timetableIndexProvider)
              ..invalidate(programmeGroupsProvider),
          ),
          data: (timetable) => timetable == null
              ? _Message(
                  title: selection == null
                      ? t('timetable_setup_title')
                      : t('timetable_stale_title'),
                  body: selection == null
                      ? t('timetable_setup_body')
                      : t('timetable_stale_body'),
                  actionLabel: t('timetable_choose_group'),
                  onAction: () => _push(const TimetablePickerScreen()),
                )
              : _DayView(
                  classes: timetable.classes,
                  selectedDay: _day,
                  onDay: (day) => setState(() => _day = day),
                  bottomPadding: bottom,
                  t: t,
                ),
        ),
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  final List<ClassEntry> classes;
  final int selectedDay;
  final ValueChanged<int> onDay;
  final double bottomPadding;
  final Translate t;

  const _DayView({
    required this.classes,
    required this.selectedDay,
    required this.onDay,
    required this.bottomPadding,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final days = [
      for (var d = 1; d <= 7; d++)
        if (d <= 5 || classes.any((c) => c.day == d)) d,
    ];
    final day = days.contains(selectedDay) ? selectedDay : days.first;
    final today = classesOnDay(classes, day);

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in days)
              ChoiceChip(
                label: Text(dayShortName(t, d)),
                tooltip: dayName(t, d),
                selected: d == day,
                onSelected: (_) => onDay(d),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            dayName(t, day),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 12),
        if (today.isEmpty)
          Text(
            t('timetable_no_classes_day'),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else
          for (final c in today)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ClassTile(entry: c, t: t),
            ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final String title;
  final String? body;
  final String actionLabel;
  final VoidCallback onAction;

  const _Message({
    required this.title,
    this.body,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
