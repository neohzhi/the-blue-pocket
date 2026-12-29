import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/features/hub/shortcuts/portal_shortcut_icon.dart';
import 'package:the_blue_pocket/features/hub/shortcuts/portal_shortcut_service.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

/// How many portals the app icon's long-press menu offers (launchers show 4-5).
const int kDynamicShortcutCount = 4;

/// Bump when icon artwork or shortcut structure changes, to force a re-sync.
const int _syncVersion = 1;
const String _syncSignatureKey = 'portal_shortcuts_sync_signature';

final portalShortcutPlatformProvider = Provider<PortalShortcutPlatform>(
  (ref) => MethodChannelPortalShortcuts(),
);

typedef PortalSpecBuilder = Future<PortalShortcutSpec> Function(
  PortalLink link,
  AppLocalizations l10n,
);

/// Overridable in tests (the real builder rasterises an icon via dart:ui).
final portalSpecBuilderProvider = Provider<PortalSpecBuilder>(
  (ref) => buildPortalShortcutSpec,
);

enum PortalPinOutcome {
  /// The shortcut is now on the Home Screen.
  added,

  /// The prompt was shown but the user declined, or nothing was confirmed in time.
  dismissed,

  /// The launcher refused, or something went wrong before the prompt.
  failed,

  /// This platform/launcher can't pin shortcuts.
  unsupported,

  /// A request for this link is already waiting on the user.
  busy,
}

@immutable
class PortalShortcutsState {
  /// Whether [load] has completed at least once.
  final bool loaded;

  /// Whether this device can pin shortcuts at all. Gates every pin affordance.
  final bool supported;

  /// Link ids currently on a Home Screen.
  final Set<String> pinned;

  /// Link ids whose confirmation prompt is open.
  final Set<String> awaiting;

  const PortalShortcutsState({
    this.loaded = false,
    this.supported = false,
    this.pinned = const {},
    this.awaiting = const {},
  });

  PortalShortcutsState copyWith({
    bool? loaded,
    bool? supported,
    Set<String>? pinned,
    Set<String>? awaiting,
  }) => PortalShortcutsState(
    loaded: loaded ?? this.loaded,
    supported: supported ?? this.supported,
    pinned: pinned ?? this.pinned,
    awaiting: awaiting ?? this.awaiting,
  );
}

/// Owns the Home Screen shortcut state for the Student Hub.
///
/// Android gives no callback when the user accepts or declines the launcher's
/// "Add to Home screen" prompt, so a request is settled by observing the outcome:
/// poll the pinned list while the prompt is up, and re-check when the app returns to
/// the foreground. Same idea as the bus widget's pin button.
class PortalShortcutsNotifier extends Notifier<PortalShortcutsState>
    with WidgetsBindingObserver {
  /// Launchers can report a freshly pinned shortcut a moment late.
  @visibleForTesting
  static Duration lateReportDelay = const Duration(seconds: 1);

  @visibleForTesting
  static Duration pollInterval = const Duration(seconds: 1);

  /// Backstop for launchers whose prompt never moves the app out of the foreground.
  @visibleForTesting
  static Duration giveUpAfter = const Duration(seconds: 30);

  /// Debounce before pushing Hub layout edits to Android ShortcutManager.
  @visibleForTesting
  static Duration layoutSyncDebounce = const Duration(milliseconds: 500);

  final Map<String, Completer<PortalPinOutcome>> _pending = {};
  Timer? _poll;
  Timer? _giveUp;
  Timer? _layoutSyncTimer;
  Future<void>? _loadInFlight;
  bool _loadAgain = false;
  int _pinMutationVersion = 0;
  int _requestToken = 0;
  bool _leftForeground = false;
  bool _disposed = false;

  PortalShortcutPlatform get _platform =>
      ref.read(portalShortcutPlatformProvider);

  @override
  PortalShortcutsState build() {
    WidgetsBinding.instance.addObserver(this);
    // The app icon's long-press shortcuts mirror the user's Hub order and choices.
    ref.listen(hubLayoutProvider, (previous, next) {
      if (previous != next) _scheduleLayoutSync();
    });
    ref.onDispose(() {
      _disposed = true;
      WidgetsBinding.instance.removeObserver(this);
      _layoutSyncTimer?.cancel();
      _stopTimers();
      for (final c in _pending.values) {
        if (!c.isCompleted) c.complete(PortalPinOutcome.dismissed);
      }
      _pending.clear();
    });
    return const PortalShortcutsState();
  }

  void _scheduleLayoutSync() {
    _layoutSyncTimer?.cancel();
    _layoutSyncTimer = Timer(layoutSyncDebounce, () {
      if (!_disposed) unawaited(syncDefinitions());
    });
  }

  /// Reads platform support and what is already pinned. Safe to call repeatedly.
  Future<void> load() {
    if (_loadInFlight != null) {
      _loadAgain = true;
      return _loadInFlight!;
    }
    final run = () async {
      try {
        do {
          _loadAgain = false;
          final mutationBefore = _pinMutationVersion;
          final supported = await _platform.isPinSupported();
          final pinned = supported ? await _platform.pinnedIds() : <String>{};
          if (_disposed) return;
          // If a pin completed while load() was in flight, keep the newer pinned set
          // and loop once more to reconcile with the platform.
          if (mutationBefore != _pinMutationVersion) {
            _loadAgain = true;
            continue;
          }
          state = state.copyWith(
            loaded: true,
            supported: supported,
            pinned: pinned,
          );
        } while (_loadAgain && !_disposed);
      } finally {
        _loadInFlight = null;
      }
    }();
    _loadInFlight = run;
    return run;
  }

  /// Asks the launcher to pin [link]. Completes once the outcome is known.
  Future<PortalPinOutcome> requestPin(
    PortalLink link,
    AppLocalizations l10n,
  ) async {
    if (!state.supported) return PortalPinOutcome.unsupported;
    if (state.awaiting.isNotEmpty) return PortalPinOutcome.busy;

    final token = ++_requestToken;
    final completer = Completer<PortalPinOutcome>();
    _pending[link.id] = completer;

    // Marked before any await so a double tap can't start two requests and an
    // early inactive->resumed transition still sees _pending.
    state = state.copyWith(awaiting: {...state.awaiting, link.id});
    _leftForeground = false;

    try {
      final spec = await ref.read(portalSpecBuilderProvider)(link, l10n);
      final started = await _platform.requestPin(spec);
      if (!started) {
        _pending.remove(link.id);
        _clearAwaiting(link.id);
        return PortalPinOutcome.failed;
      }
    } catch (e, st) {
      debugPrint('requestPin(${link.id}) failed: $e\n$st');
      _pending.remove(link.id);
      _clearAwaiting(link.id);
      return PortalPinOutcome.failed;
    }

    if (_disposed) {
      _pending.remove(link.id);
      return PortalPinOutcome.dismissed;
    }

    if (completer.isCompleted) return completer.future;

    _poll ??= Timer.periodic(pollInterval, (_) => unawaited(_checkPinned()));
    _giveUp?.cancel();
    _giveUp = Timer(giveUpAfter, () {
      if (token == _requestToken) _finishAll(PortalPinOutcome.dismissed);
    });
    return completer.future;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_pending.isEmpty && this.state.awaiting.isEmpty) {
      // Idle: the user may have removed a shortcut from the Home Screen while the
      // app was in the background, so re-read what is still pinned.
      if (state == AppLifecycleState.resumed && this.state.supported) {
        unawaited(load());
      }
      return;
    }

    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _leftForeground = true;
      case AppLifecycleState.resumed:
        // Only a return *after* the prompt took over counts as "the user is done".
        if (_leftForeground) {
          _leftForeground = false;
          unawaited(_settleAfterReturn(_requestToken));
        }
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _settleAfterReturn(int token) async {
    await _checkPinned();
    if (_pending.isEmpty || _disposed || token != _requestToken) return;

    await Future<void>.delayed(lateReportDelay);
    if (_disposed || token != _requestToken) return;
    await _checkPinned();
    if (_disposed || token != _requestToken) return;

    // Back in the app and still not pinned: the user declined.
    _finishAll(PortalPinOutcome.dismissed);
  }

  Future<void> _checkPinned() async {
    if (_pending.isEmpty) {
      _stopTimers();
      return;
    }
    final Set<String> pinned;
    try {
      pinned = await _platform.pinnedIds();
    } catch (_) {
      return;
    }
    for (final id in _pending.keys.toList()) {
      if (pinned.contains(id)) _finish(id, PortalPinOutcome.added);
    }
  }

  void _finish(String id, PortalPinOutcome outcome) {
    final completer = _pending.remove(id);
    if (outcome == PortalPinOutcome.added) ++_pinMutationVersion;
    if (!_disposed) {
      state = state.copyWith(
        awaiting: {...state.awaiting}..remove(id),
        pinned: outcome == PortalPinOutcome.added
            ? {...state.pinned, id}
            : null,
      );
    }
    if (completer != null && !completer.isCompleted) {
      completer.complete(outcome);
    }
    if (_pending.isEmpty) _stopTimers();
  }

  void _finishAll(PortalPinOutcome outcome) {
    for (final id in _pending.keys.toList()) {
      _finish(id, outcome);
    }
  }

  void _clearAwaiting(String id) {
    if (_disposed) return;
    state = state.copyWith(awaiting: {...state.awaiting}..remove(id));
  }

  void _stopTimers() {
    _poll?.cancel();
    _poll = null;
    _giveUp?.cancel();
    _giveUp = null;
  }

  /// Refreshes existing shortcuts for the current language/URLs and publishes the
  /// app icon's long-press shortcuts. Cheap when nothing changed: the text fields are
  /// compared against the last successful sync before any icon is rendered.
  Future<void> syncDefinitions() async {
    // Layout, language and the first frame can all ask at once: run one at a time,
    // and once more afterwards if something asked while one was running.
    if (_syncing) {
      _syncAgain = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _syncAgain = false;
        await _syncOnce();
      } while (_syncAgain && !_disposed);
    } finally {
      _syncing = false;
    }
  }

  bool _syncing = false;
  bool _syncAgain = false;
  bool? _syncSupported;

  Future<void> _syncOnce() async {
    try {
      if (_disposed) return;
      final supported = _syncSupported ??= await _platform.isSyncSupported();
      if (!supported || _disposed) return;
      final l10n = ref.read(l10nProvider);
      final links = kPinnablePortalLinks;
      // Long-press shortcuts: the Hub's visible links, in the user's order.
      // Read hubLayoutProvider directly so a listener-triggered sync sees the
      // new layout immediately without depending on derived-provider order.
      final visible = ref.read(hubLayoutProvider).visible(kAcademicLinks);
      final dynamicIds = [
        for (final l in visible)
          if (links.contains(l)) l.id,
      ].take(kDynamicShortcutCount).toList();
      final disabledMessage = l10n.hub_shortcut_disabled_message;

      final signature = [
        '$_syncVersion',
        for (final l in links) '${l.id}|${l.title(l10n)}|${l.url}',
        'dynamic:${dynamicIds.join(',')}',
        disabledMessage,
      ].join('\n');

      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      if (prefs.getString(_syncSignatureKey) == signature) return;

      final build = ref.read(portalSpecBuilderProvider);
      final specs = [
        for (final l in links)
          if (!_disposed) await build(l, l10n),
      ];
      if (_disposed) return;

      final applied = await _platform.sync(
        specs: specs,
        dynamicIds: dynamicIds,
        disabledMessage: disabledMessage,
      );

      // Only remembered on success, so a rate-limited or failed sync retries next launch.
      if (applied && !_disposed) {
        await prefs.setString(_syncSignatureKey, signature);
      }
    } catch (e, st) {
      if (!_disposed) debugPrint('syncDefinitions failed: $e\n$st');
    }
  }
}

final portalShortcutsProvider =
    NotifierProvider<PortalShortcutsNotifier, PortalShortcutsState>(
      PortalShortcutsNotifier.new,
    );
