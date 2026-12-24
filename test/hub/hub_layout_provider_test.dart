import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';

void main() {
  late ProviderContainer container;

  HubLayoutNotifier notifier() => container.read(hubLayoutProvider.notifier);
  List<String> visibleIds() => [
    for (final l in container.read(visibleAcademicLinksProvider)) l.id,
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  test('starts as the default Hub', () async {
    await notifier().load();
    expect(visibleIds(), [
      for (final l in kAcademicLinks)
        if (!l.defaultHidden) l.id,
    ]);
  });

  test('a change reaches the Hub and survives a restart', () async {
    await notifier().move('library', 0);
    await notifier().setVisible('osi', false);

    expect(visibleIds().first, 'library');
    expect(visibleIds(), isNot(contains('osi')));

    // "Restart": a fresh container reading the same storage.
    final restarted = ProviderContainer();
    addTearDown(restarted.dispose);
    await restarted.read(hubLayoutProvider.notifier).load();

    expect(
      restarted.read(hubLayoutProvider),
      container.read(hubLayoutProvider),
    );
  });

  test('resetting restores the default and clears what was stored', () async {
    await notifier().move('library', 0);
    await notifier().reset();

    expect(container.read(hubLayoutProvider).isDefault, isTrue);
    expect(
      (await SharedPreferences.getInstance()).getString('hub_layout'),
      isNull,
    );
  });

  test(
    'hidden links stay in the full list used by Widgets & Shortcuts',
    () async {
      await notifier().setVisible('osi', false);

      final all = [
        for (final l in container.read(orderedAcademicLinksProvider)) l.id,
      ];
      expect(all, contains('osi'));
      expect(visibleIds(), isNot(contains('osi')));
    },
  );

  test('garbage in storage falls back to the default Hub', () async {
    SharedPreferences.setMockInitialValues({'hub_layout': '{{{'});
    await notifier().load();
    expect(container.read(hubLayoutProvider).isDefault, isTrue);
  });
}
