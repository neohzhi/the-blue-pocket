import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/features/transit/time_layout.dart';
import 'package:the_blue_pocket/features/transit/time_layout_resolver.dart';
import 'package:the_blue_pocket/features/transit/widgets/bus_sequence_card.dart';
import 'package:the_blue_pocket/features/transit/widgets/status_banner.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

class ScheduleSection extends ConsumerWidget {
  final RouteDefinition route;

  const ScheduleSection({super.key, required this.route});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;
    final now = ref.watch(campusTimeProvider);
    final timeOfDayNow = TimeOfDay.fromDateTime(now);
    String fmt(TimeOfDay tod) => formatTimeLocalized(context, tod);

    final schedule = route.getSchedule(now);
    final (lastBus, nextBus) = bracketingDepartures(schedule, timeOfDayNow);

    final cards = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (schedule.isEmpty)
          GlassCard(
            borderRadius: 16,
            enableBlur: false,
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Text(
                t('transit_no_services'),
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        if (nextBus == null && lastBus != null)
          StatusBanner(
            text: t('transit_service_ended', {'time': fmt(lastBus)}),
          ),
        if (lastBus == null && nextBus != null)
          StatusBanner(
            text: t('transit_service_starts', {'time': fmt(nextBus)}),
          ),
        if (lastBus != null)
          BusSequenceCard(
            badgeLabel: t('transit_current_bus'),
            badgeColor: scheme.secondary,
            departureTime: lastBus,
            stops: route.stops,
            now: timeOfDayNow,
            formatTime: fmt,
          ),
        if (lastBus != null && nextBus != null) const SizedBox(height: 16),
        if (nextBus != null)
          BusSequenceCard(
            badgeLabel: t('transit_next_bus'),
            badgeColor: scheme.primary,
            departureTime: nextBus,
            stops: route.stops,
            now: timeOfDayNow,
            formatTime: fmt,
            showCountdown: true,
          ),
      ],
    );

    // Every time on this screen (both card headers and every stop row) follows
    // one layout decision, so they can never disagree with each other.
    return LayoutBuilder(
      builder: (context, constraints) => Material(
        // Same ambient text style the cards measure with (GlassCard adds a
        // transparent Material), so the fit test below matches what is drawn.
        type: MaterialType.transparency,
        child: Builder(
          builder: (context) {
            final layout = resolveTimeLayout(
              context,
              sectionWidth: constraints.maxWidth,
              badgeLabels: [
                t('transit_current_bus'),
                t('transit_next_bus'),
                t('transit_route_completed'),
              ],
              departures: [?lastBus, ?nextBus],
              stops: route.stops,
              translate: t,
              formatTime: fmt,
              countdownSample: t('transit_departs_in', {'min': '59'}),
            );
            return TimeLayoutScope(layout: layout, child: cards);
          },
        ),
      ),
    );
  }
}
