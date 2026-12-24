import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/core/theme/theme_provider.dart';
import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/portal_shortcuts_provider.dart';
import 'package:the_blue_pocket/features/hub/shortcuts/portal_shortcut_service.dart';
import 'package:the_blue_pocket/features/onboarding/providers/intro_seen_provider.dart';
import 'package:the_blue_pocket/features/onboarding/providers/language_confirmed_provider.dart';
import 'package:the_blue_pocket/features/settings/app_data_reset.dart';
import 'package:the_blue_pocket/features/settings/settings_screen.dart';
import 'package:the_blue_pocket/features/timetable/providers/incoming_file_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/campus_provider.dart';
import 'package:the_blue_pocket/shared/navigation/map_focus_provider.dart';
import 'package:the_blue_pocket/shared/navigation/widget_deeplink_provider.dart';

import '../support/harness.dart';

class _NoShortcuts implements PortalShortcutPlatform {
  @override
  Future<bool> isPinSupported() async => false;
  @override
  Future<bool> isSyncSupported() async => false;
  @override
  Future<bool> requestPin(PortalShortcutSpec spec) async => false;
  @override
  Future<Set<String>> pinnedIds() async => <String>{};
  @override
  Future<bool> sync({
    required List<PortalShortcutSpec> specs,
    required List<String> dynamicIds,
    required String disabledMessage,
  }) async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ensureTranslationsLoaded);

  Future<ProviderContainer> loadedContainer() async {
    SharedPreferences.setMockInitialValues({
      ConsentNotifier.acceptedVersionKey: kTermsVersion,
      ConsentNotifier.acceptedAtKey: '2026-11-15T09:30:00.000Z',
      IntroSeenNotifier.key: true,
      'language_confirmed': true,
      'theme_mode': 'dark',
      'campus_index': 1,
      'unimap_app_language': 'ms',
      'timetable_semester': '2026-27-s1-bachelor',
      'timetable_programme': 'UR6523002',
      'timetable_group': 'ur6523002-y1g1',
      'timetable_reminders_enabled': true,
      'timetable_reminder_lead': 30,
      'timetable_reminders_paused_through': '2026-12-30',
      'timetable_edits':
          '{"selection":"s|p|g","edits":{},"hidden":["A|1|480"],"added":[]}',
    });
    final container = ProviderContainer(
      overrides: [
        portalShortcutPlatformProvider.overrideWithValue(_NoShortcuts()),
      ],
    );
    addTearDown(container.dispose);
    await Future.wait([
      container.read(consentProvider.notifier).load(),
      container.read(languageConfirmedProvider.notifier).load(),
      container.read(introSeenProvider.notifier).load(),
      container.read(themeProvider.notifier).load(),
      container.read(campusProvider.notifier).load(),
      container.read(localeProvider.notifier).load(),
      container.read(timetableSelectionProvider.notifier).load(),
      container.read(reminderPrefsProvider.notifier).load(),
      container.read(timetableOverridesProvider.notifier).load(),
    ]);
    return container;
  }

  test('loaded state is what the test starts from', () async {
    final container = await loadedContainer();
    expect(container.read(consentProvider), kTermsVersion);
    expect(container.read(themeProvider), ThemeMode.dark);
    expect(container.read(campusProvider), 1);
    expect(container.read(localeProvider), AppLanguage.ms);
    expect(
      container.read(timetableSelectionProvider)?.groupId,
      'ur6523002-y1g1',
    );
    expect(container.read(reminderPrefsProvider).leadMinutes, 30);
    expect(
      container.read(reminderPrefsProvider).pausedThrough,
      DateTime.utc(2026, 12, 30),
    );
    expect(container.read(timetableOverridesProvider).hidden, {'A|1|480'});
  });

  test(
    'reset erases storage and returns every setting to its default',
    () async {
      final container = await loadedContainer();

      final done = await resetAppData(container);

      expect(done, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);

      expect(
        container.read(consentProvider),
        0,
        reason: 'consent is cleared so the gate shows again',
      );
      expect(container.read(languageConfirmedProvider), isFalse);
      expect(container.read(introSeenProvider), isFalse);
      expect(container.read(themeProvider), ThemeMode.system);
      expect(container.read(campusProvider), 0);
      expect(container.read(localeProvider), AppLanguage.en);
      expect(container.read(timetableSelectionProvider), isNull);
      expect(container.read(reminderPrefsProvider).enabled, isFalse);
      expect(container.read(reminderPrefsProvider).pausedThrough, isNull);
      expect(container.read(timetableOverridesProvider).isEmpty, isTrue);
      expect(container.read(mapFocusProvider), isNull);
      expect(container.read(pendingWidgetRouteProvider), isNull);
      expect(container.read(incomingTimetableFileProvider), isNull);
      expect(container.read(timetableOpenRequestProvider), 0);
    },
  );

  test('nothing writes defaults back after a reset', () async {
    final container = await loadedContainer();
    await resetAppData(container);

    // Read everything again, as the first-run screens do.
    container
      ..read(themeProvider)
      ..read(campusProvider)
      ..read(consentProvider);
    await Future<void>.delayed(Duration.zero);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  testWidgets('Settings asks first, and Cancel changes nothing', (
    tester,
  ) async {
    await pumpApp(tester, const SettingsScreen(), size: const Size(360, 900));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(ConsentNotifier.acceptedVersionKey, kTermsVersion);

    await tester.scrollUntilVisible(
      find.text('Reset app data'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Reset app data'));
    await tester.pumpAndSettle();
    expect(find.text('Reset app data?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(prefs.getInt(ConsentNotifier.acceptedVersionKey), kTermsVersion);
  });

  testWidgets('Settings has Replay intro', (tester) async {
    await pumpApp(tester, const SettingsScreen(), size: const Size(360, 900));
    await tester.scrollUntilVisible(
      find.text('Replay intro'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Replay intro'), findsOneWidget);
  });
}
