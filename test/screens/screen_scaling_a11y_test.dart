import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/app_theme.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/features/about/about_screen.dart';
import 'package:the_blue_pocket/features/hub/customize/customize_hub_links_screen.dart';
import 'package:the_blue_pocket/features/legal/legal_screen.dart';
import 'package:the_blue_pocket/features/settings/settings_screen.dart';
import 'package:the_blue_pocket/features/timetable/reminder_settings_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_picker_screen.dart';

import '../support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'TimetablePickerScreen lays out cleanly in landscape with keyboard',
    (tester) async {
      await pumpApp(
        tester,
        const MediaQuery(
          data: MediaQueryData(
            size: Size(640, 320),
            viewInsets: EdgeInsets.only(bottom: 140),
          ),
          child: TimetablePickerScreen(),
        ),
        size: const Size(640, 320),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  group(
    'screens lay out cleanly at 320dp and 2.0x text scale with semantics',
    () {
      final screens = <String, Widget Function()>{
        'SettingsScreen': () => const SettingsScreen(),
        'ReminderSettingsScreen': () => const ReminderSettingsScreen(),
        'TimetablePickerScreen': () => const TimetablePickerScreen(),
        'CustomizeHubLinksScreen': () => const CustomizeHubLinksScreen(),
        'AboutScreen': () => const AboutScreen(),
        'LegalScreen': () => const LegalScreen(),
      };

      for (final entry in screens.entries) {
        for (final mode in ['light', 'dark']) {
          final isDark = mode == 'dark';
          testWidgets('${entry.key} ($mode) at 320dp 2.0x', (tester) async {
            final handle = tester.ensureSemantics();
            try {
              final theme = buildAppTheme(
                brightness: isDark ? Brightness.dark : Brightness.light,
                primary: isDark
                    ? UniMapColors.primaryBlueLight
                    : UniMapColors.primaryBlue,
                secondary: isDark
                    ? UniMapColors.accentGold
                    : UniMapColors.accentGoldMuted,
                surface: isDark
                    ? UniMapColors.surfaceDark
                    : UniMapColors.surfaceLight,
              );
              await pumpApp(
                tester,
                Theme(data: theme, child: entry.value()),
                textScale: 2.0,
                size: const Size(320, 640),
              );
              await scrollThrough(tester);
              expect(tester.takeException(), isNull);
            } finally {
              handle.dispose();
            }
          });
        }
      }
    },
  );
}
