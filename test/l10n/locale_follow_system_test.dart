import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/l10n/system_locale_observer.dart';

const _appKey = 'unimap_app_language';
const _systemKey = 'unimap_system_language';

void main() {
  late ProviderContainer container;

  /// A notifier over fake storage that already holds [stored].
  LocaleNotifier notifier(Map<String, Object> stored) {
    SharedPreferences.setMockInitialValues(stored);
    container = ProviderContainer();
    addTearDown(container.dispose);
    return container.read(localeProvider.notifier);
  }

  Future<String?> read(String key) async =>
      (await SharedPreferences.getInstance()).getString(key);

  AppLanguage current() => container.read(localeProvider);
  AppLanguage? currentOverride() => container.read(localeOverrideProvider);

  test('the first look only records the phone language', () async {
    // Also what an upgrade from a version that never recorded it looks like:
    // the language the person chose must survive.
    final locale = notifier({});
    await locale.setLanguage(AppLanguage.ta);
    await locale.followSystem(const [Locale('ms')]);

    expect(current(), AppLanguage.ta);
    expect(currentOverride(), AppLanguage.ta);
    expect(await read(_systemKey), 'ms');
    expect(await read(_appKey), 'ta');
  });

  test(
    'a language picked in the app stands while the phone is unchanged',
    () async {
      final locale = notifier({_systemKey: 'ms'});
      await locale.setLanguage(AppLanguage.ta);
      await locale.followSystem(const [Locale('ms', 'MY')]);

      expect(current(), AppLanguage.ta);
    },
  );

  test('a changed phone language is followed and remembered', () async {
    final locale = notifier({_systemKey: 'ms'});
    await locale.setLanguage(AppLanguage.ta);
    await locale.followSystem(const [Locale('zh', 'TW')]);

    expect(current(), AppLanguage.zhHant);
    expect(await read(_appKey), 'zhHant');
    expect(await read(_systemKey), 'zhHant');
  });

  test('a phone language the app lacks leaves the choice alone', () async {
    final locale = notifier({_systemKey: 'ms'});
    await locale.setLanguage(AppLanguage.ta);
    await locale.followSystem(const [Locale('fr')]);

    expect(current(), AppLanguage.ta);
    expect(await read(_systemKey), 'none');
  });

  test(
    'leaving an unsupported language for a supported one is a change',
    () async {
      final locale = notifier({_systemKey: 'ms'});
      await locale.setLanguage(AppLanguage.ta);
      await locale.followSystem(const [Locale('fr')]);
      // Back to the language the phone had before: still a change to follow.
      await locale.followSystem(const [Locale('ms')]);

      expect(current(), AppLanguage.ms);
    },
  );

  test(
    'uses the first supported language in the phone preference order',
    () async {
      final locale = notifier({_systemKey: 'en'});
      await locale.followSystem(const [Locale('fr'), Locale('ta', 'IN')]);

      expect(current(), AppLanguage.ta);
    },
  );

  test('load() follows a language changed while the app was closed', () async {
    final locale = notifier({_appKey: 'ta', _systemKey: 'ms'});
    await locale.load(systemLocales: const [Locale('en', 'US')]);

    expect(current(), AppLanguage.en);
  });

  test('load() keeps the saved language when the phone is unchanged', () async {
    final locale = notifier({_appKey: 'ta', _systemKey: 'en'});
    await locale.load(systemLocales: const [Locale('en', 'US')]);

    expect(current(), AppLanguage.ta);
    expect(currentOverride(), AppLanguage.ta);
  });

  group('corrupt storage guard', () {
    for (final entry in <String, Object>{
      'invalid tag': 'xx_INVALID',
      'empty string': '',
      'removed language': 'ja',
      'wrong stored type (int)': 999,
      'wrong stored type (bool)': true,
    }.entries) {
      test(
        'load() falls back silently to System Default for ${entry.key}',
        () async {
          final locale = notifier({_appKey: entry.value});
          await locale.load(systemLocales: const [Locale('zh', 'MY')]);

          expect(currentOverride(), isNull);
          expect(current(), AppLanguage.zh);
        },
      );
    }
  });

  group('System Default & live OS locale tracking', () {
    test('setSystemDefault clears override and tracks didChangeLocales dynamically', () async {
      final locale = notifier({_appKey: 'ta', _systemKey: 'en'});
      await locale.load(systemLocales: const [Locale('en', 'MY')]);
      expect(current(), AppLanguage.ta);
      expect(currentOverride(), AppLanguage.ta);

      await locale.setSystemDefault(systemLocales: const [Locale('ms', 'SG')]);
      expect(currentOverride(), isNull);
      expect(current(), AppLanguage.ms);
      expect(await read(_appKey), isNull);

      // Simulate live OS locale changes via WidgetsBindingObserver.
      final observer = SystemLocaleObserver(locale.followSystem);
      observer.didChangeLocales(const [Locale('zh', 'SG')]);
      await Future<void>.delayed(Duration.zero);
      expect(current(), AppLanguage.zh);
      expect(currentOverride(), isNull);

      observer.didChangeLocales(const [Locale('zh', 'HK')]);
      await Future<void>.delayed(Duration.zero);
      expect(current(), AppLanguage.zhHant);

      observer.didChangeLocales(const [Locale('fr', 'FR')]);
      await Future<void>.delayed(Duration.zero);
      expect(current(), AppLanguage.en);
    });

    test('switching from System Default (en) to explicit English persists override', () async {
      final locale = notifier({});
      await locale.load(systemLocales: const [Locale('en', 'GB')]);
      expect(currentOverride(), isNull);
      expect(current(), AppLanguage.en);

      await locale.setLanguage(AppLanguage.en);
      expect(currentOverride(), AppLanguage.en);
      expect(current(), AppLanguage.en);
      expect(await read(_appKey), 'en');
    });
  });
}
