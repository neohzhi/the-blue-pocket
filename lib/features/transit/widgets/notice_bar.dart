import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/features/transit/widgets/marquee_text.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

class NoticeBar extends ConsumerStatefulWidget {
  final bool hasFridayBreak;

  const NoticeBar({super.key, required this.hasFridayBreak});

  @override
  ConsumerState<NoticeBar> createState() => _NoticeBarState();
}

class _NoticeBarState extends ConsumerState<NoticeBar> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;
    final reducedMotion = prefersReducedMotion(context);

    final breakTime = formatJumaatBreakWindow(
      format: (tod) => formatTimeLocalized(context, tod),
    );

    final isFriday = ref.watch(
      campusTimeProvider.select((now) => now.weekday == DateTime.friday),
    );

    final showFridayAlert = isFriday && widget.hasFridayBreak;

    final headline = showFridayAlert
        ? t('transit_notice_friday_on', {'break_time': breakTime})
        : t('transit_notice_main');

    final headlineStyle = TextStyle(
      fontSize: 13,
      fontWeight: showFridayAlert ? FontWeight.w700 : FontWeight.normal,
      color: scheme.onSurface,
      height: 1.3,
    );

    final semanticFullText = _expanded && showFridayAlert
        ? '$headline ${t('transit_notice_main')}'
        : headline;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Under reduced motion MarqueeText already wraps in place, so only a
        // Friday alert has extra content to reveal.
        final textSlotWidth = (constraints.maxWidth - 14 - 14 - 18 - 10 - 26)
            .clamp(0.0, double.infinity);
        final overflows =
            !reducedMotion &&
            measureTextWidth(context, headline, headlineStyle) > textSlotWidth;
        final expandable = showFridayAlert || overflows;
        final expanded = expandable && _expanded;

        return GlassCard(
          borderRadius: 16,
          onTap: expandable
              ? () => setState(() => _expanded = !_expanded)
              : null,
          enableBlur: false,
          padding: EdgeInsets.zero,
          semanticLabel: semanticFullText,
          semanticIsToggle: expandable,
          semanticSelected: expandable ? expanded : null,
          child: AnimatedSize(
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    showFridayAlert
                        ? Icons.warning_amber_rounded
                        : Icons.info_outline,
                    size: 18,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          expanded
                              ? Text(headline, style: headlineStyle)
                              : MarqueeText(
                                  text: headline,
                                  style: headlineStyle,
                                ),
                          if (expanded && showFridayAlert) ...[
                            const SizedBox(height: 6),
                            Text(
                              t('transit_notice_main'),
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (expandable) ...[
                    const SizedBox(width: 6),
                    Icon(
                      expanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
