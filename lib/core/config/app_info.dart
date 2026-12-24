import 'package:package_info_plus/package_info_plus.dart';

/// Loads platform package info once at startup and exposes it synchronously.
/// Call [AppInfo.load] before `runApp()`.
class AppInfo {
  AppInfo._();

  static PackageInfo? _info;

  /// Loads platform package info. Failures are swallowed on purpose: this runs
  /// before `runApp` and [version] has a fallback, so a flaky platform call
  /// must not keep the app off-screen.
  static Future<void> load() async {
    try {
      _info = await PackageInfo.fromPlatform();
    } catch (_) {
      _info = null;
    }
  }

  /// Version string, e.g. "1.0.0+3" (version + build number). A placeholder
  /// until [load] completes.
  static String get version {
    final info = _info;
    if (info == null) return '1.0.0';
    return info.buildNumber.isNotEmpty
        ? '${info.version}+${info.buildNumber}'
        : info.version;
  }
}
