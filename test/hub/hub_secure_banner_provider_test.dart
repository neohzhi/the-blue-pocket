import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/hub/hub_screen.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_secure_banner_provider.dart';
import 'package:the_blue_pocket/features/hub/widgets/secure_banner.dart';

import '../support/harness.dart';

void main() {
  test(
    'HubSecureBannerNotifier defaults visible, loads and persists dismissal',
    () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(hubSecureBannerProvider), isTrue);

      await container.read(hubSecureBannerProvider.notifier).load();
      expect(container.read(hubSecureBannerProvider), isTrue);

      await container.read(hubSecureBannerProvider.notifier).dismiss();
      expect(container.read(hubSecureBannerProvider), isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(HubSecureBannerNotifier.prefsKey), isTrue);

      // A fresh container loading from storage starts dismissed.
      final reloaded = ProviderContainer();
      addTearDown(reloaded.dispose);
      await reloaded.read(hubSecureBannerProvider.notifier).load();
      expect(reloaded.read(hubSecureBannerProvider), isFalse);
    },
  );

  testWidgets('HubScreen renders SecureBanner on frame 1 when not dismissed', (
    tester,
  ) async {
    await pumpApp(tester, const HubScreen());

    expect(find.byType(SecureBanner), findsOneWidget);
  });

  testWidgets(
    'HubScreen hides SecureBanner on frame 1 when preloaded dismissed',
    (tester) async {
      await pumpApp(
        tester,
        const HubScreen(),
        overrides: [
          hubSecureBannerProvider.overrideWith(_DismissedBannerNotifier.new),
        ],
      );

      expect(find.byType(SecureBanner), findsNothing);
    },
  );
}

class _DismissedBannerNotifier extends HubSecureBannerNotifier {
  @override
  bool build() => false;
}
