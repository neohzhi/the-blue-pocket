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
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

/// Hub card: prominent top entry for the class under way or coming next, or a
/// prompt to choose a group.
class NextClassCard extends ConsumerWidget {
  const NextClassCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selection = ref.watch(timetableSelectionProvider);
    final group = ref.watch(selectedGroupProvider);

    final classes = group.hasError ? null : ref.watch(effectiveClassesProvider);
    final String overline;
    final String title;
    final String? subtitle;
    final String? room;
    final bool openTimetableOnTap;

    if (selection != null && group.isLoading) {
      overline = l10n.timetable_title;
      title = l10n.common_loading;
      subtitle = null;
      room = null;
      openTimetableOnTap = true;
    } else if (selection != null && group.hasError) {
      overline = l10n.timetable_title;
      title = l10n.timetable_load_error;
      subtitle = l10n.common_retry;
      room = null;
      openTimetableOnTap = true;
    } else if (classes == null) {
      overline = l10n.timetable_title;
      title = selection == null
          ? l10n.timetable_setup_title
          : l10n.timetable_stale_title;
      subtitle = selection == null ? null : l10n.timetable_stale_body;
      room = null;
      openTimetableOnTap = false;
    } else {
      final campusNow = TickerMode.valuesOf(context).enabled
          ? ref.watch(campusTimeProvider)
          : ref.read(campusTimeProvider);
      final now = campusClock(campusNow);
      final next = nextClass(classes, now);
      overline = next?.inProgress == true
          ? l10n.timetable_card_now
          : l10n.timetable_card_next;
      title = next?.entry.name ?? l10n.timetable_card_none;
      subtitle = next == null
          ? null
          : '${relativeDayLabel(l10n, next.day, DateTime.utc(now.year, now.month, now.day))}'
                ' · ${timeRange(context, next.entry)}';
      room = next?.entry.room;
      openTimetableOnTap = true;
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        enableBlur: false,
        borderRadius: 20,
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.30),
          width: 1.2,
        ),
        padding: const EdgeInsets.all(16),
        semanticLabel: [
          overline,
          title,
          ?subtitle,
          if (room != null) l10n.timetable_room(room),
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
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.calendar_month_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      overline,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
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
              Icon(Icons.chevron_right_rounded, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
