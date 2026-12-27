import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_navigation.dart';
import 'package:the_blue_pocket/features/timetable/timetable_picker_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_schedule.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

/// Hub card: the class under way or coming next, or a prompt to choose a group.
class NextClassCard extends ConsumerWidget {
  const NextClassCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final selection = ref.watch(timetableSelectionProvider);
    final group = ref.watch(selectedGroupProvider);
    if (selection != null && group.isLoading) {
      return const SizedBox.shrink();
    }

    final classes = group.hasError ? null : ref.watch(effectiveClassesProvider);
    final String overline;
    final String title;
    final String? subtitle;
    final String? room;
    final bool openTimetableOnTap;
    if (selection != null && group.hasError) {
      overline = t('timetable_title');
      title = t('timetable_load_error');
      subtitle = t('common_retry');
      room = null;
      openTimetableOnTap = true;
    } else if (classes == null) {
      overline = t('timetable_title');
      title = selection == null
          ? t('timetable_setup_title')
          : t('timetable_stale_title');
      subtitle = selection == null ? null : t('timetable_stale_body');
      room = null;
      openTimetableOnTap = false;
    } else {
      final campusNow = TickerMode.valuesOf(context).enabled
          ? ref.watch(campusTimeProvider)
          : ref.read(campusTimeProvider);
      final now = campusClock(campusNow);
      final next = nextClass(classes, now);
      overline = next?.inProgress == true
          ? t('timetable_card_now')
          : t('timetable_card_next');
      title = next?.entry.name ?? t('timetable_card_none');
      subtitle = next == null
          ? null
          : '${relativeDayLabel(t, next.day, DateTime.utc(now.year, now.month, now.day))}'
                ' · ${timeRange(context, next.entry)}';
      room = next?.entry.room;
      openTimetableOnTap = true;
    }

    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: GlassCard(
        enableBlur: false,
        borderRadius: 20,
        padding: const EdgeInsets.all(16),
        semanticLabel: [
          overline,
          title,
          ?subtitle,
          if (room != null) t('timetable_room', {'room': room}),
        ].join('. '),
        onTap: () => Navigator.of(context).push(
          openTimetableOnTap
              ? timetableRoute()
              : MaterialPageRoute<void>(
                  builder: (_) => const TimetablePickerScreen(),
                ),
        ),
        // The label above already says everything the card shows.
        child: ExcludeSemantics(
          child: Row(
            children: [
              Icon(
                Icons.calendar_month_outlined,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      overline,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primaryText,
                      ),
                    ),
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: muted,
                        ),
                      ),
                    if (room != null)
                      Text(
                        room,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: muted,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
