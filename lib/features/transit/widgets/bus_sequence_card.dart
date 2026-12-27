import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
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
  final DateTime departure;
  final List<RouteStop> stops;
  final DateTime now;
  final String Function(TimeOfDay) formatTime;

  final bool showCountdown;

  // Badge padding (10 + 10). Bold, because it is the widest weight used.
  static const double badgeChrome = 20;
  static const double headerGap = 8;
  static const TextStyle badgeStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle countdownStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  const BusSequenceCard({
    super.key,
    required this.badgeLabel,
    required this.badgeColor,
    required this.departure,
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
        hasDepartureStopPassed(departure, finalStopOffset(stops), now);

    final nowMinute = DateTime.utc(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );
    final departureUtc = DateTime.utc(
      departure.year,
      departure.month,
      departure.day,
      departure.hour,
      departure.minute,
    );
    final minutesUntil = departureUtc.difference(nowMinute).inMinutes;
    final countdownText = showCountdown && minutesUntil > 0 && minutesUntil < 60
        ? t('transit_departs_in', {'min': '$minutesUntil'})
        : null;

    final displayBadgeLabel = isCompleted
        ? t('transit_route_completed')
        : badgeLabel;

    final isDark = theme.brightness == Brightness.dark;
    final cardSurface = isDark ? UniMapColors.surfaceDarkCard : Colors.white;
    final displayBadgeColor = isCompleted
        ? scheme.outline
        : accessibleAccent(badgeColor, cardSurface, minContrast: 4.5);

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
                time: countdownText == null
                    ? null
                    : Text(
                        countdownText,
                        style: countdownStyle.copyWith(
                          color: scheme.primaryText,
                        ),
                      ),
              ),
              const SizedBox(height: 14),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isCompleted
                      ? headerTextColor
                      : scheme.onSurfaceVariant,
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
                    TimeOfDay.fromDateTime(departure),
                    stops[i].offsetMinutes,
                  ),
                  hasPassed: hasDepartureStopPassed(
                    departure,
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
