import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

/// Displays the non-live-tracking schedule notice (plus the Friday prayer
/// break banner on Fridays) wrapped in full so riders never have to tap or
/// chase a looping marquee line.
class NoticeBar extends ConsumerWidget {
  final bool hasFridayBreak;

  const NoticeBar({super.key, required this.hasFridayBreak});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    final breakTime = formatJumaatBreakWindow(
      format: (tod) => formatTimeLocalized(context, tod),
    );

    final isFriday = ref.watch(
      campusTimeProvider.select((now) => now.weekday == DateTime.friday),
    );

    final showFridayAlert = isFriday && hasFridayBreak;

    return GlassCard(
      borderRadius: 16,
      enableBlur: false,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              showFridayAlert
                  ? Icons.warning_amber_rounded
                  : Icons.info_outline,
              size: 18,
              color: scheme.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showFridayAlert) ...[
                  Text(
                    l10n.transit_notice_friday_on(breakTime),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  l10n.transit_notice_main,
                  style: TextStyle(
                    fontSize: showFridayAlert ? 12.5 : 13,
                    color: showFridayAlert
                        ? scheme.onSurfaceVariant
                        : scheme.onSurface,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
