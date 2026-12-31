import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:the_blue_pocket/app/bootstrap.dart'
    show deferredBootstrapReadyProvider;
import 'package:the_blue_pocket/core/widgets/app_nav_bar.dart';
import 'package:the_blue_pocket/env/env.dart';
import 'package:the_blue_pocket/features/consent/launch_stage.dart';
import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';
import 'package:the_blue_pocket/features/hub/hub_launcher.dart';
import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/hub_screen.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/portal_shortcuts_provider.dart';
import 'package:the_blue_pocket/features/map/map_screen.dart';
import 'package:the_blue_pocket/features/onboarding/onboarding_flow.dart';
import 'package:the_blue_pocket/features/onboarding/providers/intro_seen_provider.dart';
import 'package:the_blue_pocket/features/onboarding/providers/language_confirmed_provider.dart';
import 'package:the_blue_pocket/features/settings/settings_screen.dart';
import 'package:the_blue_pocket/features/transit/providers/pinned_route_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/widgets/incoming_file_handler.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_open_request_handler.dart';
import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';
import 'package:the_blue_pocket/features/transit/transit_screen.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/navigation/active_tab_provider.dart';
import 'package:the_blue_pocket/shared/navigation/widget_deeplink_provider.dart';

class RootShell extends ConsumerStatefulWidget {
  const RootShell({super.key});

  @override
  ConsumerState<RootShell> createState() => _RootShellState();
}

class _RootShellState extends ConsumerState<RootShell>
    with WidgetsBindingObserver {
  final List<Widget> _screens = const [
    MapScreen(),
    TransitScreen(),
    HubScreen(),
    SettingsScreen(),
  ];

  /// Tabs opened at least once. Tabs are built lazily and kept alive, so
  /// startup doesn't pay for four screens, their blur layers and timers.
  final Set<int> _visitedTabs = {0};

  List<Widget> _buildTabs(int currentIndex) {
    _visitedTabs.add(currentIndex);

    return [
      for (var i = 0; i < _screens.length; i++)
        _visitedTabs.contains(i)
            ? TickerMode(enabled: i == currentIndex, child: _screens[i])
            : const SizedBox.shrink(),
    ];
  }

  StreamSubscription<Uri?>? _widgetClickSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _widgetClickSub = HomeWidget.widgetClicked.listen(_handleWidgetLaunch);
    HomeWidget.initiallyLaunchedFromHomeWidget()
        .then(_handleWidgetLaunch)
        .catchError((Object e, StackTrace st) {
          debugPrint('initiallyLaunchedFromHomeWidget failed: $e\n$st');
        });
  }

  LaunchStage _currentLaunchStage() => resolveLaunchStage(
    acceptedVersion: ref.read(consentProvider),
    currentVersion: kTermsVersion,
    languageConfirmed: ref.read(languageConfirmedProvider),
    introSeen: ref.read(introSeenProvider),
  );

  void _handleWidgetLaunch(Uri? uri) {
    if (!mounted || uri == null) return;
    if (_currentLaunchStage() != LaunchStage.app) return;

    // iOS: the widget's refresh button is a deep link (WidgetKit cannot run
    // Dart in the background without an App Intent), so it brings the app up
    // with thebluepocket://refreshWidget. Re-push a fresh snapshot, but leave
    // the user where they are -- it is not a navigation request. (On Android
    // the same URI is handled by busWidgetBackgroundCallback and never opens
    // the app.)
    if (uri.host == 'refreshwidget') {
      BusWidgetService.refreshFromStorage().catchError((
        Object e,
        StackTrace st,
      ) {
        debugPrint('widget refresh from deep link failed: $e\n$st');
      });
      return;
    }

    // iOS Quick Links widget routes portal taps here so they open inside the
    // app's SFSafariViewController rather than launching Safari directly.
    if (uri.host == 'openportal') {
      final portalId = uri.queryParameters['id'];
      if (portalId == null || portalId.isEmpty) return;
      final link = kPinnablePortalLinks
          .where((l) => l.id == portalId)
          .firstOrNull;
      if (link == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _currentLaunchStage() != LaunchStage.app) return;
        final l10n = ref.read(l10nProvider);
        unawaited(
          openExternalLink(
            context,
            l10n: l10n,
            rawUrl: link.url,
            title: link.title(l10n),
          ),
        );
      });
      return;
    }

    if (uri.host != 'opentransit') return;

    final routeId = uri.queryParameters['routeId'];

    if (routeId != null && routeId.isNotEmpty) {
      ref.read(pendingWidgetRouteProvider.notifier).set(routeId);
    }

    Navigator.of(context).popUntil((route) => route.isFirst);
    ref.read(activeTabProvider.notifier).setActiveTab(kTransitTabIndex);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_currentLaunchStage() != LaunchStage.app) return;
      _reconcilePinnedWidget();
      _rearmPeriodicRefresh();
      ref.read(reminderResyncProvider.notifier).request();
    }
  }

  Future<void> _rearmPeriodicRefresh() async {
    await ref.read(deferredBootstrapReadyProvider);
    if (!mounted) return;
    if (ref.read(pinnedRouteProvider).routeId == null) return;

    await BusWidgetService.schedulePeriodicRefresh();
  }

  Future<void> _reconcilePinnedWidget() async {
    await ref.read(deferredBootstrapReadyProvider);
    if (!mounted) return;
    final pinnedId = ref.read(pinnedRouteProvider).routeId;

    if (pinnedId == null) return;

    var stillPlaced = await BusWidgetService.hasPlacedWidget();

    // Launchers can briefly report no widgets right after a reboot or
    // launcher restart. Confirm once before dropping the user's pin.
    if (!stillPlaced) {
      await Future<void>.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      stillPlaced = await BusWidgetService.hasPlacedWidget();
    }

    if (!mounted) return;

    if (stillPlaced) {
      await BusWidgetService.markPlaced();
      return;
    }

    // The user may have unpinned or re-pinned during the wait.
    if (ref.read(pinnedRouteProvider).routeId != pinnedId) return;

    // A pin made without a widget is kept while the user adds one by hand.
    if (!await BusWidgetService.shouldDropPin()) return;
    if (!mounted || ref.read(pinnedRouteProvider).routeId != pinnedId) return;

    await ref.read(pinnedRouteProvider.notifier).unpin();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetClickSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currentIndex = ref.watch(activeTabProvider);
    final returnTab = ref.watch(mapReturnTabProvider);
    // Until the current terms are accepted the app is replaced by the first-run
    // flow, which also keeps MapScreen from initializing Mapbox before consent.
    final stage = resolveLaunchStage(
      acceptedVersion: ref.watch(consentProvider),
      currentVersion: kTermsVersion,
      languageConfirmed: ref.watch(languageConfirmedProvider),
      introSeen: ref.watch(introSeenProvider),
    );
    if (stage != LaunchStage.app) {
      _visitedTabs
        ..clear()
        ..add(kMapTabIndex);
      return OnboardingFlow(startAt: stage);
    }

    // Material navigation: back from a secondary tab returns to the start
    // destination (Map); only from Map does back leave the app. Routes pushed
    // above the shell (Settings sub-pages, sheets) handle back themselves,
    // because only the topmost route's PopScope is consulted.
    return _ConsentedServicesHost(
      onReconcilePinnedWidget: _reconcilePinnedWidget,
      child: IncomingTimetableFileHandler(
        child: TimetableOpenRequestHandler(
          child: PopScope(
            canPop: currentIndex == kMapTabIndex && returnTab == null,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              if (currentIndex == kMapTabIndex && returnTab != null) {
                ref.read(mapReturnTabProvider.notifier).clear();
                ref.read(activeTabProvider.notifier).setActiveTab(returnTab);
                return;
              }
              ref.read(activeTabProvider.notifier).setActiveTab(kMapTabIndex);
            },
            child: Scaffold(
              resizeToAvoidBottomInset: false,
              extendBody: true,
              backgroundColor: Colors.transparent,
              body: IndexedStack(
                index: currentIndex,
                children: _buildTabs(currentIndex),
              ),
              bottomNavigationBar: AppNavBar(
                currentIndex: currentIndex,
                // The map tab sits over a live platform view; see AppNavBar.
                blurBackdrop: currentIndex != kMapTabIndex,
                onSelected: (index) {
                  ref.read(mapReturnTabProvider.notifier).clear();
                  ref.read(activeTabProvider.notifier).setActiveTab(index);
                },
                items: [
                  AppNavItem(
                    icon: Icons.map_outlined,
                    selectedIcon: Icons.map,
                    label: l10n.nav_map,
                  ),
                  AppNavItem(
                    icon: Icons.directions_bus_outlined,
                    selectedIcon: Icons.directions_bus,
                    label: l10n.nav_transit,
                  ),
                  AppNavItem(
                    icon: Icons.school_outlined,
                    selectedIcon: Icons.school,
                    label: l10n.nav_hub,
                  ),
                  AppNavItem(
                    icon: Icons.settings_outlined,
                    selectedIcon: Icons.settings,
                    label: l10n.nav_settings,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hosts native side effects (Mapbox token, widget/reminder syncs, Workmanager
/// initialization, dynamic portal shortcuts) so none of them execute before
/// legal consent is accepted.
class _ConsentedServicesHost extends ConsumerStatefulWidget {
  final VoidCallback onReconcilePinnedWidget;
  final Widget child;

  const _ConsentedServicesHost({
    required this.onReconcilePinnedWidget,
    required this.child,
  });

  @override
  ConsumerState<_ConsentedServicesHost> createState() =>
      _ConsentedServicesHostState();
}

class _ConsentedServicesHostState
    extends ConsumerState<_ConsentedServicesHost> {
  @override
  void initState() {
    super.initState();
    if (Env.mapboxAccessToken.isNotEmpty) {
      MapboxOptions.setAccessToken(Env.mapboxAccessToken);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_startDeferredServices());
    });
  }

  Future<void> _startDeferredServices() async {
    await ref.read(deferredBootstrapReadyProvider);
    if (!mounted) return;

    // These only run side effects. A watching widget stops hearing providers
    // while a screen covers it, which would hold the syncs back, so listen
    // without that pause — only after deferred storage loads finish so
    // initial syncs never wipe persisted pins or reminders.
    ref
      ..listenManual(widgetSyncProvider, (_, _) {})
      ..listenManual(reminderSyncProvider, (_, _) {})
      ..listenManual<AppLanguage>(localeProvider, (previous, next) {
        if (previous != next) {
          unawaited(ref.read(hubLayoutProvider.notifier).publishToWidgets());
          unawaited(
            ref.read(portalShortcutsProvider.notifier).syncDefinitions(),
          );
        }
      });

    // Re-baseline SystemLocaleObserver after first-run or app-data reset.
    unawaited(
      ref
          .read(localeProvider.notifier)
          .followSystem(PlatformDispatcher.instance.locales),
    );
    widget.onReconcilePinnedWidget();
    unawaited(
      BusWidgetService.ensureWorkmanagerInitialized().then((_) async {
        if (!mounted) return;
        await ref.read(pinnedRouteProvider.notifier).syncPeriodicRefresh();
      }),
    );
    unawaited(ref.read(hubLayoutProvider.notifier).publishToWidgets());
    unawaited(
      ref.read(portalShortcutsProvider.notifier).load().then((_) async {
        if (!mounted) return;
        await ref.read(portalShortcutsProvider.notifier).syncDefinitions();
      }),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
