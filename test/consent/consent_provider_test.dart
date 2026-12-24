import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> containerWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(consentProvider.notifier).load();
    return container;
  }

  test('starts as not accepted', () async {
    final container = await containerWith({});
    expect(container.read(consentProvider), 0);
  });

  test('loads a stored version', () async {
    final container = await containerWith({
      ConsentNotifier.acceptedVersionKey: kTermsVersion,
    });
    expect(container.read(consentProvider), kTermsVersion);
  });

  test(
    'accept stores the version and a UTC timestamp, then updates state',
    () async {
      final container = await containerWith({});
      final at = DateTime.utc(2026, 11, 15, 9, 30);

      final saved = await container
          .read(consentProvider.notifier)
          .accept(at: at);

      expect(saved, isTrue);
      expect(container.read(consentProvider), kTermsVersion);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(ConsentNotifier.acceptedVersionKey), kTermsVersion);
      expect(
        prefs.getString(ConsentNotifier.acceptedAtKey),
        at.toIso8601String(),
      );
    },
  );

  test(
    'accepting never replaces other stored settings with defaults',
    () async {
      final container = await containerWith({
        'theme_mode': 'dark',
        'campus_index': 1,
        'unimap_app_language': 'ms',
        'language_confirmed': true,
      });

      await container.read(consentProvider.notifier).accept();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('theme_mode'), 'dark');
      expect(prefs.getInt('campus_index'), 1);
      expect(prefs.getString('unimap_app_language'), 'ms');
      expect(prefs.getBool('language_confirmed'), isTrue);
    },
  );

  test('a version below the current one is not consent', () async {
    final container = await containerWith({
      ConsentNotifier.acceptedVersionKey: kTermsVersion - 1,
    });
    expect(container.read(consentProvider) >= kTermsVersion, isFalse);
  });
}
