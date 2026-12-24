import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/hub/hub_screen.dart';
import 'package:the_blue_pocket/features/hub/providers/portal_shortcuts_provider.dart';

import '../support/harness.dart';
import 'portal_shortcuts_provider_test.dart' show FakePortalShortcutPlatform;

void main() {
  testWidgets(
    'Hub stays a plain list of links, even where shortcuts are supported',
    (tester) async {
      final platform = FakePortalShortcutPlatform()..supported = true;

      await pumpApp(
        tester,
        const HubScreen(),
        overrides: [portalShortcutPlatformProvider.overrideWithValue(platform)],
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(HubScreen)),
      );
      await container.read(portalShortcutsProvider.notifier).load();
      await tester.pump();

      // Shortcuts and widgets are added from Settings > Widgets & Shortcuts only.
      expect(find.byIcon(Icons.add_to_home_screen), findsNothing);
      expect(find.byIcon(Icons.open_in_new), findsWidgets);
    },
  );
}
