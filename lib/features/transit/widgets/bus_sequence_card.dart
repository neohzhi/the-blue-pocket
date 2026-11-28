import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/animated_state_switcher.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/features/transit/time_layout.dart';
import 'package:the_blue_pocket/features/transit/widgets/bus_header.dart';
import 'package:the_blue_pocket/features/transit/widgets/stop_row.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class BusSequenceCard extends ConsumerWidget {
  final String badgeLabel;
  final Color badgeColor;
  final TimeOfDay departureTime;
  final List<RouteStop> stops;
  final TimeOfDay now;
  final String Function(TimeOfDay) formatTime;

  final bool showCountdown;

  // Badge padding (10 + 10). Bold, because it is the widest weight used.
  static const double badgeChrome = 20;
  static const double headerGap = 8;
  static const TextStyle badgeStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle departureTimeStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.bold,
  );

  const BusSequenceCard({
    super.key,
    required this.badgeLabel,
    required this.badgeColor,
    required this.departureTime,
    required this.stops,
    required this.now,
    required this.formatTime,
    this.showCountdown = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final t = ref.watch(translationProvider);

    final isCompleted =
        stops.isNotEmpty &&
        hasRouteStopPassed(departureTime, finalStopOffset(stops), now);

    final minutesUntil =
        timeOfDayToMinutes(departureTime) - timeOfDayToMinutes(now);
    final countdownText = showCountdown && minutesUntil > 0 && minutesUntil < 60
        ? t('transit_departs_in', {'min': '$minutesUntil'})
        : null;

    final displayBadgeLabel = isCompleted
        ? t('transit_route_completed')
        : badgeLabel;

    final displayBadgeColor = isCompleted ? scheme.outline : badgeColor;

    final headerTextColor = isCompleted
        ? scheme.onSurfaceVariant.withAlpha(120)
        : scheme.onSurface;

    return GlassCard(
      borderRadius: 22,
      enableBlur: false,
      padding: const EdgeInsets.all(18),
      child: Builder(
        builder: (context) {
          final layout = TimeLayoutScope.of(context);
          final stacked = layout.stacked;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (countdownText != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Align(
                    alignment: stacked
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: Text(
                      countdownText,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ),
              BusHeader(
                stacked: stacked,
                badge: AnimatedStateSwitcher(
                  stateKey: (isCompleted, displayBadgeLabel),
                  child: Container(
                    key: ValueKey((isCompleted, displayBadgeLabel)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: displayBadgeColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      displayBadgeLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: displayBadgeColor,
                      ),
                    ),
                  ),
                ),
                time: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: headerTextColor,
                  ),
                  child: Text(formatTime(departureTime)),
                ),
              ),
              const SizedBox(height: 14),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: headerTextColor,
                ),
                child: Text(t('transit_route_sequence')),
              ),
              const SizedBox(height: 12),
              for (int i = 0; i < stops.length; i++)
                StopRow(
                  stop: stops[i],
                  isFirst: i == 0,
                  isLast: i == stops.length - 1,
                  stopTime: addMinutesToTimeOfDay(
                    departureTime,
                    stops[i].offsetMinutes,
                  ),
                  hasPassed: hasRouteStopPassed(
                    departureTime,
                    stops[i].offsetMinutes,
                    now,
                  ),
                  formatTime: formatTime,
                ),
            ],
          );
        },
      ),
    );
  }
}
