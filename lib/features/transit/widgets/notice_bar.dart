import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

    final breakTime = formatJumaatBreakWindow(
      format: (tod) => formatTimeLocalized(context, tod),
    );

    final isFriday = ref.watch(
      campusTimeProvider.select((t) => t.weekday == DateTime.friday),
    );

    final showFridayAlert = isFriday && widget.hasFridayBreak;

    final headline = showFridayAlert
        ? t('transit_notice_friday_on', {'break_time': breakTime})
        : t('transit_notice_main');

    final semanticFullText = _expanded && showFridayAlert
        ? '$headline ${t('transit_notice_main')}'
        : headline;

    return GlassCard(
      borderRadius: 16,
      onTap: () => setState(() => _expanded = !_expanded),
      enableBlur: false,
      padding: EdgeInsets.zero,
      semanticLabel: semanticFullText,
      semanticIsToggle: true,
      semanticSelected: _expanded,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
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
                      _expanded
                          ? Text(
                              headline,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: showFridayAlert
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                                color: scheme.onSurface,
                                height: 1.3,
                              ),
                            )
                          : MarqueeText(
                              text: headline,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: showFridayAlert
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                                color: scheme.onSurface,
                                height: 1.3,
                              ),
                            ),
                      if (_expanded && showFridayAlert) ...[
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
              const SizedBox(width: 6),
              Icon(
                _expanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
