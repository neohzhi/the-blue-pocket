import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/animated_state_switcher.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/features/transit/stop_actions.dart';
import 'package:the_blue_pocket/features/transit/time_layout.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';
import 'package:the_blue_pocket/shared/navigation/active_tab_provider.dart';
import 'package:the_blue_pocket/shared/navigation/map_focus_provider.dart';

class StopRow extends ConsumerWidget {
  final RouteStop stop;
  final bool isFirst;
  final bool isLast;
  final TimeOfDay stopTime;
  final bool hasPassed;
  final String Function(TimeOfDay) formatTime;

  static const double dotSize = 10;
  static const double gutterGap = 12;
  static const double timeGap = 12;
  static const double chevronGap = 2;
  static const double chevronSize = 18;

  static const TextStyle nameStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle timeStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.bold,
  );

  // A forced strut gives every line of the name the same height whatever
  // font a language falls back to, so the dot alignment is exact.
  static const StrutStyle _nameStrut = StrutStyle(
    fontSize: 14,
    height: 1.25,
    forceStrutHeight: true,
  );

  const StopRow({
    super.key,
    required this.stop,
    required this.isFirst,
    required this.isLast,
    required this.stopTime,
    required this.hasPassed,
    required this.formatTime,
  });

  Future<void> _handleTap(BuildContext context, WidgetRef ref) async {
    final t = ref.read(localeProvider.notifier).t;
    final l10n = ref.read(l10nProvider);
    final stopName = stop.localizedName(l10n);
    final options = findPoiOptionsForStop(stop.place);

    if (options.isEmpty) {
      if (!context.mounted) return;

      showStopMessage(context, t('transit_stop_no_pin', {'stop': stopName}));
      return;
    }

    PoiLookupResult? chosen;

    if (options.length == 1) {
      final confirmed = await confirmViewStopOnMap(context, t, stopName);

      if (confirmed != true) return;

      chosen = options.first;
    } else {
      if (!context.mounted) return;

      chosen = await pickStopDestination(context, t, l10n, stopName, options);
    }

    if (chosen == null) return;
    if (!context.mounted) return;

    ref.read(mapFocusProvider.notifier).request(chosen.poi, chosen.campusIndex);

    ref.read(activeTabProvider.notifier).setActiveTab(kMapTabIndex);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final t = ref.watch(translationProvider);
    final l10n = context.l10n;

    final dotColor = hasPassed ? scheme.outline.withAlpha(100) : scheme.primary;

    // Opaque, so the connector can run up to the dot's centre and be hidden
    // behind it without showing through a translucent fill.
    final dotFill = hasPassed
        ? Color.alphaBlend(dotColor, scheme.surface)
        : scheme.surface;

    final textColor = hasPassed
        ? scheme.onSurfaceVariant.withAlpha(120)
        : scheme.onSurface;

    final chevronColor = hasPassed
        ? scheme.onSurfaceVariant.withAlpha(70)
        : scheme.onSurfaceVariant.withAlpha(170);

    final layout = TimeLayoutScope.of(context);
    final animDuration = prefersReducedMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 320);

    final timeText = AnimatedDefaultTextStyle(
      duration: animDuration,
      curve: Curves.easeOutCubic,
      style: timeStyle.copyWith(color: textColor),
      child: Text(formatTime(stopTime)),
    );

    final connector = Container(
      width: 2,
      color: scheme.surfaceContainerHighest,
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        onTap: () => _handleTap(context, ref),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _handleTap(context, ref),
          excludeFromSemantics: true,
          child: Builder(
            builder: (context) {
              final name = stop.localizedName(l10n);

              final stacked = layout.stacked;

              return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Stack(
                  children: [
                    // Timeline gutter: a slot exactly one name-line tall holding the
                    // dot, then the connector filling the rest of the row.
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: dotSize,
                      child: Column(
                        children: [
                          _FirstLineSlot(
                            style: nameStyle,
                            strut: _nameStrut,
                            children: [
                              // Lower half of the slot: dot centre to slot bottom.
                              if (!isLast)
                                Positioned.fill(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: FractionallySizedBox(
                                      heightFactor: 0.5,
                                      child: connector,
                                    ),
                                  ),
                                ),
                              AnimatedStateSwitcher(
                                stateKey: hasPassed,
                                child: Container(
                                  key: ValueKey(hasPassed),
                                  width: dotSize,
                                  height: dotSize,
                                  decoration: BoxDecoration(
                                    color: dotFill,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: dotColor,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (!isLast)
                            Expanded(
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: connector,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(width: dotSize + gutterGap),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AnimatedDefaultTextStyle(
                                        duration: animDuration,
                                        curve: Curves.easeOutCubic,
                                        style: nameStyle.copyWith(
                                          color: textColor,
                                        ),
                                        child: Text(
                                          name,
                                          strutStyle: _nameStrut,
                                        ),
                                      ),
                                      if (stacked) ...[
                                        const SizedBox(height: 2),
                                        timeText,
                                      ],
                                      if (isFirst || isLast)
                                        Text(
                                          isFirst
                                              ? t('transit_departure_point')
                                              : t('transit_final_stop'),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: scheme.outline,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (!stacked) ...[
                                  const SizedBox(width: timeGap),
                                  timeText,
                                ],
                                const SizedBox(width: chevronGap),
                                _FirstLineSlot(
                                  style: nameStyle,
                                  strut: _nameStrut,
                                  children: [
                                    AnimatedStateSwitcher(
                                      stateKey: hasPassed,
                                      child: Icon(
                                        key: ValueKey(hasPassed),
                                        Icons.chevron_right_rounded,
                                        size: chevronSize,
                                        color: chevronColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A box exactly one line of the stop name tall, with [children] centred on
/// it.
///
/// The height comes from laying out an invisible no-break space with the same
/// style and a forced strut, not from a hand-estimated line-height factor, so
/// the timeline dot and chevron stay centred on the first line at any font
/// size, in any language, including fallback CJK fonts with taller glyphs.
class _FirstLineSlot extends StatelessWidget {
  final TextStyle style;
  final StrutStyle strut;
  final List<Widget> children;

  const _FirstLineSlot({
    required this.style,
    required this.strut,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(
          child: Text('\u00A0', style: style, strutStyle: strut, maxLines: 1),
        ),
        ...children,
      ],
    );
  }
}
