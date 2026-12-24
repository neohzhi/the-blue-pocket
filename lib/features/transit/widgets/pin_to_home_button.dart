import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/animated_state_switcher.dart';
import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/features/transit/providers/pinned_route_provider.dart';
import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';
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

class _PinToHomeScreenButtonState extends ConsumerState<PinToHomeScreenButton>
    with WidgetsBindingObserver {
  /// Backstop for launchers whose confirmation prompt never backgrounds the
  /// app, so no resume event arrives to settle the request.
  @visibleForTesting
  static Duration giveUpAfter = const Duration(seconds: 30);

  String? _awaitingConfirmationForRouteId;
  bool _awaitingConfirmation = false;
  bool _tapInFlight = false;
  Timer? _giveUpTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(PinToHomeScreenButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.route.id != widget.route.id) {
      _giveUpTimer?.cancel();
      _awaitingConfirmationForRouteId = null;
      _awaitingConfirmation = false;
    }
  }

  @override
  void dispose() {
    _giveUpTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _awaitingConfirmationForRouteId != null) {
      _confirmPlacementAfterResume();
    }
  }

  Future<void> _confirmPlacementAfterResume() async {
    _giveUpTimer?.cancel();
    final routeId = _awaitingConfirmationForRouteId;
    if (routeId == null) return;
    _awaitingConfirmationForRouteId = null;

    var placed = await BusWidgetService.hasPlacedWidget(fallbackOnError: false);

    // Launchers can report a freshly added widget a moment late.
    if (!placed) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      placed = await BusWidgetService.hasPlacedWidget(fallbackOnError: false);
    }

    if (!mounted) return;

    setState(() => _awaitingConfirmation = false);

    if (!placed || widget.route.id != routeId) return;

    final targetRoute = widget.route;
    final t = ref.read(localeProvider.notifier).t;
    final scheme = Theme.of(context).colorScheme;

    await ref.read(pinnedRouteProvider.notifier).pin(routeId);
    await BusWidgetService.markPlaced();

    if (!mounted) return;

    _showPinFeedback(
      context,
      scheme,
      t('widget_pin_confirm_snackbar', {'route': t(targetRoute.nameKey)}),
    );
  }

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
    final notifier = ref.read(pinnedRouteProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    if (isPinned) {
      await notifier.unpin();
      if (!mounted) return;
      _showPinFeedback(context, scheme, t('widget_unpin_confirm_snackbar'));
      return;
    }

    final alreadyPlaced = await BusWidgetService.hasPlacedWidget(
      fallbackOnError: false,
    );

    if (!mounted || widget.route.id != route.id) return;

    if (alreadyPlaced) {
      await notifier.pin(route.id);
      await BusWidgetService.markPlaced();

      if (!mounted) return;

      _showPinFeedback(
        context,
        scheme,
        t('widget_pin_confirm_snackbar', {'route': t(route.nameKey)}),
      );
      return;
    }

    final requested = await BusWidgetService.requestPin();

    if (!mounted || widget.route.id != route.id) return;

    if (!requested) {
      // The platform cannot place a widget from inside the app (iOS, or an
      // Android launcher without pin support). Record the pin now so the
      // snapshot is already in place and the widget shows this route the
      // moment the user adds it from the widget picker. The snackbar copy
      // ("will show once you add the widget") assumes exactly this; without
      // it the user would have to press Pin a second time after adding it.
      await notifier.pin(route.id);

      if (!mounted) return;

      _showPinFeedback(
        context,
        scheme,
        t('widget_pin_manual_snackbar', {'route': t(route.nameKey)}),
      );
      return;
    }

    setState(() {
      _awaitingConfirmation = true;
      _awaitingConfirmationForRouteId = route.id;
    });
    _giveUpTimer?.cancel();
    _giveUpTimer = Timer(giveUpAfter, () {
      if (mounted && _awaitingConfirmationForRouteId != null) {
        unawaited(_confirmPlacementAfterResume());
      }
    });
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
    final pinnedId = ref.watch(pinnedRouteProvider).routeId;
    final isPinned = pinnedId == widget.route.id;

    final labelColor = isPinned ? scheme.primary : scheme.onSurfaceVariant;

    final label = _awaitingConfirmation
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
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      enableBlur: false,
      fillColor: isPinned ? scheme.primary.withValues(alpha: 0.15) : null,
      onTap: () => _handleTap(isPinned),
      enabled: !_awaitingConfirmation,
      semanticLabel: _awaitingConfirmation
          ? t('widget_pin_awaiting_semantic_label')
          : (isPinned ? t('widget_unpin_button') : t('widget_pin_button')),
      semanticIsToggle: !_awaitingConfirmation,
      semanticSelected: _awaitingConfirmation ? null : isPinned,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedStateSwitcher(
            stateKey: (_awaitingConfirmation, isPinned),
            child: _awaitingConfirmation
                ? SizedBox(
                    key: const ValueKey('awaiting'),
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: labelColor,
                    ),
                  )
                : Icon(
                    isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                    key: ValueKey(isPinned),
                    color: labelColor,
                    size: 18,
                  ),
          ),
          const SizedBox(width: 8),
          Flexible(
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
        ],
      ),
    );
  }
}
