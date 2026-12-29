import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/animated_state_switcher.dart';
import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/features/transit/providers/bus_widget_pin_provider.dart';
import 'package:the_blue_pocket/features/transit/providers/pinned_route_provider.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class PinToHomeScreenButton extends ConsumerStatefulWidget {
  final RouteDefinition route;

  /// Uses the full "Pin to Home Screen" / "Remove from Home Screen" wording instead
  /// of the compact one meant for the Transit screen's button row.
  final bool longLabel;

  const PinToHomeScreenButton({
    super.key,
    required this.route,
    this.longLabel = false,
  });

  @override
  ConsumerState<PinToHomeScreenButton> createState() =>
      _PinToHomeScreenButtonState();
}

class _PinToHomeScreenButtonState extends ConsumerState<PinToHomeScreenButton> {
  bool _tapInFlight = false;

  Future<void> _handleTap(bool isPinned) async {
    if (_tapInFlight) return;
    _tapInFlight = true;
    try {
      await _togglePin(isPinned);
    } finally {
      _tapInFlight = false;
    }
  }

  Future<void> _togglePin(bool isPinned) async {
    final route = widget.route;
    final t = ref.read(localeProvider.notifier).t;
    final l10n = ref.read(l10nProvider);
    final scheme = Theme.of(context).colorScheme;

    if (isPinned) {
      await ref.read(pinnedRouteProvider.notifier).unpin();
      if (!mounted) return;
      _showPinFeedback(context, scheme, t('widget_unpin_confirm_snackbar'));
      return;
    }

    final outcome = await ref
        .read(busWidgetPinProvider.notifier)
        .startPin(route, t, l10n);
    if (!mounted) return;

    switch (outcome) {
      case BusWidgetPinOutcome.pinnedExisting:
        _showPinFeedback(
          context,
          scheme,
          l10n.widget_pin_confirm_snackbar(route.localizedName(l10n)),
        );
      case BusWidgetPinOutcome.manualAdd:
        _showPinFeedback(
          context,
          scheme,
          l10n.widget_pin_manual_snackbar(route.localizedName(l10n)),
        );
      case BusWidgetPinOutcome.awaitingConfirmation:
      case BusWidgetPinOutcome.busy:
        break;
    }
  }

  void _showPinFeedback(
    BuildContext context,
    ColorScheme scheme,
    String message,
  ) {
    showAppSnackBar(ScaffoldMessenger.of(context), scheme, message);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = ref.watch(translationProvider);
    final l10n = context.l10n;
    final pinnedId = ref.watch(pinnedRouteProvider).routeId;
    final pinState = ref.watch(busWidgetPinProvider);
    final isPinned = pinnedId == widget.route.id;
    final isAwaitingThis = pinState.awaitingRouteId == widget.route.id;
    final isBusyOther = pinState.isAwaiting && !isAwaitingThis;
    final reducedMotion = prefersReducedMotion(context);

    ref.listen<BusWidgetPinState>(busWidgetPinProvider, (previous, next) {
      final event = next.lastEvent;
      if (event == null || event.id == previous?.lastEvent?.id) return;
      if (!event.placed || event.routeId != widget.route.id || !mounted) return;
      _showPinFeedback(
        context,
        scheme,
        l10n.widget_pin_confirm_snackbar(widget.route.localizedName(l10n)),
      );
    });

    final labelColor = isPinned ? scheme.primaryText : scheme.onSurfaceVariant;

    final label = isAwaitingThis
        ? t('widget_pin_awaiting_button_short')
        : (isPinned
              ? t(
                  widget.longLabel
                      ? 'widget_unpin_button'
                      : 'widget_unpin_button_short',
                )
              : t(
                  widget.longLabel
                      ? 'widget_pin_button'
                      : 'widget_pin_button_short',
                ));

    return GlassCard(
      borderRadius: 16,
      padding: EdgeInsets.zero,
      enableBlur: false,
      fillColor: isPinned ? scheme.primary.withValues(alpha: 0.15) : null,
      onTap: () => _handleTap(isPinned),
      enabled: !isAwaitingThis && !isBusyOther,
      semanticLabel: isAwaitingThis
          ? t('widget_pin_awaiting_semantic_label')
          : (isPinned ? t('widget_unpin_button') : t('widget_pin_button')),
      semanticIsToggle: !isAwaitingThis,
      semanticSelected: isAwaitingThis ? null : isPinned,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedStateSwitcher(
                stateKey: (isAwaitingThis, isPinned),
                child: isAwaitingThis
                    ? (reducedMotion
                          ? Icon(
                              Icons.hourglass_top_rounded,
                              key: const ValueKey('awaiting-static'),
                              color: labelColor,
                              size: 18,
                            )
                          : SizedBox(
                              key: const ValueKey('awaiting'),
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: labelColor,
                              ),
                            ))
                    : Icon(
                        isPinned
                            ? Icons.push_pin_rounded
                            : Icons.push_pin_outlined,
                        key: ValueKey(isPinned),
                        color: labelColor,
                        size: 18,
                      ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: ExcludeSemantics(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: labelColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
