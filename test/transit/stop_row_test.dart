import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/app_theme.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/features/transit/widgets/stop_row.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/place_id.dart';
import 'package:the_blue_pocket/shared/navigation/active_tab_provider.dart';

import '../support/harness.dart';

void main() {
  testWidgets(
    'tapping a single-pin stop jumps directly to Map with return tab set',
    (tester) async {
      const stop = RouteStop(PlaceId.fktm, 0);
      await pumpApp(
        tester,
        Scaffold(
          body: StopRow(
            stop: stop,
            isFirst: true,
            isLast: true,
            stopTime: const TimeOfDay(hour: 8, minute: 0),
            hasPassed: false,
            formatTime: (_) => '8:00 AM',
          ),
        ),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(StopRow)),
      );
      await tester.tap(find.byType(StopRow));
      await tester.pumpAndSettle();

      expect(find.text('View on map?'), findsNothing);
      expect(container.read(activeTabProvider), kMapTabIndex);
      expect(container.read(mapReturnTabProvider), kTransitTabIndex);
    },
  );

  for (final (mode, theme) in [
    (
      'light',
      buildAppTheme(
        brightness: Brightness.light,
        primary: UniMapColors.primaryBlue,
        secondary: UniMapColors.accentGoldMuted,
        surface: UniMapColors.surfaceLight,
      ),
    ),
    (
      'dark',
      buildAppTheme(
        brightness: Brightness.dark,
        primary: UniMapColors.primaryBlueLight,
        secondary: UniMapColors.accentGold,
        surface: UniMapColors.surfaceDark,
      ),
    ),
  ]) {
    testWidgets(
      'passed stop meets contrast and announces Passed in $mode theme',
      (tester) async {
        final handle = tester.ensureSemantics();
        const stop = RouteStop(PlaceId.fktm, 0);
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: theme,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: kSupportedLocales,
              home: Scaffold(
                backgroundColor: theme.colorScheme.surface,
                body: StopRow(
                  stop: stop,
                  isFirst: true,
                  isLast: false,
                  stopTime: const TimeOfDay(hour: 8, minute: 0),
                  hasPassed: true,
                  formatTime: (_) => '8:00 AM',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel(RegExp('Passed')), findsOneWidget);
        final departureText = tester.widget<Text>(find.text('Departure point'));
        expect(departureText.style?.color, theme.colorScheme.onSurfaceVariant);
        expect(
          contrastRatio(
            theme.colorScheme.onSurfaceVariant,
            mode == 'dark' ? UniMapColors.surfaceDarkCard : Colors.white,
          ),
          greaterThanOrEqualTo(4.5),
        );
        handle.dispose();
      },
    );
  }
}
