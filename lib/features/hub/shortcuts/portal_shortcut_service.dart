import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One portal link as the native side needs it to build an Android shortcut.
@immutable
class PortalShortcutSpec {
  final String id;
  final String label;
  final String longLabel;
  final String url;

  /// Full-bleed square PNG; the launcher masks it to the user's icon shape.
  final Uint8List iconPng;

  const PortalShortcutSpec({
    required this.id,
    required this.label,
    required this.longLabel,
    required this.url,
    required this.iconPng,
  });

  Map<String, Object> toMap() => {
    'id': id,
    'label': label,
    'longLabel': longLabel,
    'url': url,
    'iconPng': iconPng,
  };
}

/// Platform seam for Home Screen shortcuts, so state logic is testable with a fake.
abstract class PortalShortcutPlatform {
  /// True only where the platform can show its own "Add to Home screen" prompt.
  Future<bool> isPinSupported();

  /// True where dynamic/pinned shortcut definitions can be synced (Android API 26+).
  /// Distinct from [isPinSupported], which may be false on launchers that still
  /// support long-press dynamic shortcuts.
  Future<bool> isSyncSupported();

  /// Hands the request to the launcher, which asks the user to confirm. True means
  /// the prompt was requested, not that the user accepted it.
  Future<bool> requestPin(PortalShortcutSpec spec);

  /// Ids of this app's portal shortcuts that are currently on a Home Screen.
  Future<Set<String>> pinnedIds();

  /// Refreshes existing shortcuts (language / URL changes), disables pinned ones no
  /// longer offered, and publishes the first [dynamicIds] as long-press shortcuts.
  /// Returns false if nothing could be applied.
  Future<bool> sync({
    required List<PortalShortcutSpec> specs,
    required List<String> dynamicIds,
    required String disabledMessage,
  });
}

/// Android implementation (see `PortalShortcuts.kt`). Everywhere else, and on any
/// channel error, it reports "unsupported / nothing happened" rather than throwing.
class MethodChannelPortalShortcuts implements PortalShortcutPlatform {
  static const MethodChannel _channel = MethodChannel(
    'com.thebluepocket.app/portal_shortcuts',
  );

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<T> _call<T>(String method, T fallback, [Object? args]) async {
    if (!_isAndroid) return fallback;
    try {
      return await _channel.invokeMethod<T>(method, args) ?? fallback;
    } on PlatformException catch (e) {
      debugPrint('Portal shortcut "$method" failed: ${e.code} ${e.message}');
      return fallback;
    } on MissingPluginException {
      return fallback;
    }
  }

  @override
  Future<bool> isPinSupported() => _call<bool>('isPinSupported', false);

  @override
  Future<bool> isSyncSupported() => _call<bool>('isSyncSupported', false);

  @override
  Future<bool> requestPin(PortalShortcutSpec spec) =>
      _call<bool>('requestPin', false, spec.toMap());

  @override
  Future<Set<String>> pinnedIds() async {
    final ids = await _call<List<Object?>>('pinnedIds', const []);
    return ids.whereType<String>().toSet();
  }

  @override
  Future<bool> sync({
    required List<PortalShortcutSpec> specs,
    required List<String> dynamicIds,
    required String disabledMessage,
  }) => _call<bool>('sync', false, {
    'items': [for (final s in specs) s.toMap()],
    'dynamicIds': dynamicIds,
    'disabledMessage': disabledMessage,
  });
}
