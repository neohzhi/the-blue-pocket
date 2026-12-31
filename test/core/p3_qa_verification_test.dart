import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show Position;
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/theme/app_theme.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/about/about_screen.dart';
import 'package:the_blue_pocket/features/hub/customize/customize_hub_links_screen.dart';
import 'package:the_blue_pocket/features/legal/legal_model.dart';
import 'package:the_blue_pocket/features/legal/legal_screen.dart';
import 'package:the_blue_pocket/features/map/widgets/map_search_bar.dart';
import 'package:the_blue_pocket/features/map/widgets/poi_detail_sheet.dart';
import 'package:the_blue_pocket/features/map/widgets/quick_chip.dart';
import 'package:the_blue_pocket/features/onboarding/intro_slides.dart';
import 'package:the_blue_pocket/features/onboarding/language_step.dart';
import 'package:the_blue_pocket/features/settings/settings_screen.dart';
import 'package:the_blue_pocket/features/timetable/reminder_settings_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_picker_screen.dart';
import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/widgets/schedule_section.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';
import 'package:the_blue_pocket/shared/campus/poi_category.dart';

import '../support/harness.dart';

Color _compositeOver(Color foreground, Color background) =>
    Color.alphaBlend(foreground, background);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Radial-blob & GlassCard contrast', () {
    for (final mode in ['light', 'dark']) {
      final isDark = mode == 'dark';
      final base = isDark
          ? UniMapColors.surfaceDark
          : UniMapColors.surfaceLight;
      final theme = buildAppTheme(
        brightness: isDark ? Brightness.dark : Brightness.light,
        primary: isDark
            ? UniMapColors.primaryBlueLight
            : UniMapColors.primaryBlue,
        secondary: isDark
            ? UniMapColors.accentGold
            : UniMapColors.accentGoldMuted,
        surface: base,
      );
      final scheme = theme.colorScheme;

      // Peak radial-blob tints from GlassBackdrop.
      final blobSurfaces = <String, Color>{
        'base': base,
        'blue blob peak': _compositeOver(
          UniMapColors.primaryBlue.withValues(alpha: isDark ? 0.28 : 0.14),
          base,
        ),
        'gold blob peak': _compositeOver(
          UniMapColors.accentGold.withValues(alpha: isDark ? 0.12 : 0.09),
          base,
        ),
        'navy blob peak': _compositeOver(
          UniMapColors.primaryNavy.withValues(alpha: isDark ? 0.20 : 0.08),
          base,
        ),
      };

      // GlassCard default fills: translucent (blur on) and opaque (blur off).
      final cardFills = <String, Color>{
        'translucent GlassCard': isDark
            ? UniMapColors.surfaceDarkCard.withValues(alpha: 0.65)
            : Colors.white.withValues(alpha: 0.78),
        'opaque GlassCard': isDark
            ? UniMapColors.surfaceDarkCard
            : Colors.white,
      };

      test('$mode mode meets WCAG AA over every blob peak', () {
        for (final blob in blobSurfaces.entries) {
          for (final card in cardFills.entries) {
            final effectiveBg = _compositeOver(card.value, blob.value);
            final label = '$mode ${card.key} over ${blob.key}';
            expect(
              contrastRatio(scheme.onSurface, effectiveBg),
              greaterThanOrEqualTo(4.5),
              reason: 'onSurface on $label',
            );
            expect(
              contrastRatio(scheme.onSurfaceVariant, effectiveBg),
              greaterThanOrEqualTo(4.5),
              reason: 'onSurfaceVariant on $label',
            );
            expect(
              contrastRatio(scheme.primaryText, effectiveBg),
              greaterThanOrEqualTo(4.5),
              reason: 'primaryText on $label',
            );
            expect(
              contrastRatio(scheme.primary, effectiveBg),
              greaterThanOrEqualTo(3.0),
              reason: 'primary icon on $label',
            );
          }
        }
      });
    }
  });

  group('P2 UI craft & semantics checks', () {
    testWidgets('LanguageStep Continue button omits forward arrow icon', (
      tester,
    ) async {
      await pumpApp(tester, LanguageStep(onContinue: () {}));
      expect(find.text('Continue'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
    });

    testWidgets('IntroSlides Next button omits forward arrow icon', (
      tester,
    ) async {
      await pumpApp(
        tester,
        IntroSlides(onFinished: () {}, onSkip: () {}),
        size: const Size(360, 640),
      );
      expect(find.text('Next'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
    });

    testWidgets('RowIconBadge renders a plain icon without circular badge', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const Scaffold(
          body: RowIconBadge(icon: Icons.map_outlined, color: Colors.blue),
        ),
      );
      expect(find.byIcon(Icons.map_outlined), findsOneWidget);
      final circleContainers = find.descendant(
        of: find.byType(RowIconBadge),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).shape == BoxShape.circle,
        ),
      );
      expect(circleContainers, findsNothing);
    });

    testWidgets(
      'MapSearchBar results use sentence-case category without bullet chain',
      (tester) async {
        await pumpApp(
          tester,
          Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: MapSearchBar(
                campuses: campuses,
                onCampusSelected: (_) {},
                allCampusPois: campusPois,
                onPoiSelected: (_, _) {},
              ),
            ),
          ),
          size: const Size(360, 640),
        );

        await tester.tap(find.byType(QuickChip).first);
        await tester.pumpAndSettle();

        expect(find.byType(ListTile), findsWidgets);
        expect(find.textContaining(' • '), findsNothing);
        expect(find.text('ACADEMIC'), findsNothing);
        expect(find.text('Academic'), findsWidgets);
        for (final text in tester.widgetList<Text>(
          find.descendant(
            of: find.byType(ListTile),
            matching: find.byType(Text),
          ),
        )) {
          expect(text.style?.letterSpacing, isNot(0.4));
        }
      },
    );

    testWidgets(
      'PoiDetailSheet marks place name as header and renders amenity chips',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          final poi = PoiMarker(
            PlaceId.cafeteriaPfi2,
            Position(100.35, 6.46),
            PoiCategory.food,
            description: const [
              PoiAmenity.halal,
              PoiAmenity.dineIn,
              PoiAmenity.aircon,
            ],
          );

          await pumpApp(
            tester,
            Scaffold(
              body: PoiDetailSheet(poi: poi, onOpenInMaps: () {}),
            ),
          );

          final nameFinder = find.text('Cafeteria PFI 2');
          expect(nameFinder, findsOneWidget);
          final headerSemantics = find.ancestor(
            of: nameFinder,
            matching: find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.header == true,
            ),
          );
          expect(headerSemantics, findsOneWidget);

          expect(find.textContaining(' • '), findsNothing);
          expect(find.text('Halal'), findsOneWidget);
          expect(find.text('Dine-in'), findsOneWidget);
          expect(find.text('Air conditioned'), findsOneWidget);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'ScheduleSection labels departed in-progress bus as Last departed',
      (tester) async {
        final route = allRoutes.firstWhere((r) => r.id == 'pauh_putra_uniciti');
        // 23:00 MYT departure (15:00 UTC), 80 min duration.
        final enRoute = DateTime.utc(2026, 12, 9, 15, 20);
        await pumpApp(
          tester,
          SingleChildScrollView(child: ScheduleSection(route: route)),
          at: enRoute,
        );

        expect(find.text('Last departed'), findsOneWidget);
        expect(find.text('Current Bus'), findsNothing);
      },
    );
  });

  group('P3 scoped initializeDateFormatting', () {
    test(
      'initializes only the 5 app locales and formats all languages',
      () async {
        expect(kAppDateFormattingLocales, hasLength(5));
        for (final tag in kAppDateFormattingLocales) {
          await initializeDateFormatting(tag);
          expect(DateFormat.localeExists(tag), isTrue, reason: tag);
        }

        final date = DateTime(2026, 12, 10);
        final english = formatLegalLastUpdated(
          date,
          locale: AppLanguage.en.locale,
        );
        for (final lang in AppLanguage.values) {
          expect(kAppDateFormattingLocales, contains(intlDateLocaleFor(lang)));
          final formatted = formatLegalLastUpdated(date, locale: lang.locale);
          expect(formatted, isNotEmpty);
          if (lang != AppLanguage.en) {
            expect(
              formatted,
              isNot(english),
              reason: '${lang.name} fell back to English date format',
            );
          }
        }
      },
    );
  });

  group('Landscape & keyboard layout', () {
    testWidgets(
      'MapSearchBar handles landscape with keyboard without overflow',
      (tester) async {
        await pumpApp(
          tester,
          MediaQuery(
            data: const MediaQueryData(
              size: Size(640, 320),
              viewInsets: EdgeInsets.only(bottom: 160),
            ),
            child: Scaffold(
              resizeToAvoidBottomInset: false,
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: MapSearchBar(
                  campuses: campuses,
                  onCampusSelected: (_) {},
                  allCampusPois: campusPois,
                  onPoiSelected: (_, _) {},
                ),
              ),
            ),
          ),
          size: const Size(640, 320),
        );

        await tester.tap(find.byType(QuickChip).first);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final summaryBar = find.textContaining(
          RegExp(r'\d+ results?|1 result'),
        );
        expect(summaryBar, findsOneWidget);
        await tester.tap(summaryBar);
        await tester.pumpAndSettle();
        expect(find.byType(ListTile), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'TimetablePickerScreen handles landscape with keyboard cleanly',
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
  });

  testWidgets(
    'GlassScaffold inside outer Scaffold avoids nesting and anchors SnackBar',
    (tester) async {
      late BuildContext innerContext;
      await pumpApp(
        tester,
        Scaffold(
          body: GlassScaffold(
            appBar: AppBar(title: const Text('Tab')),
            body: Builder(
              builder: (context) {
                innerContext = context;
                return const Center(child: Text('Body'));
              },
            ),
          ),
        ),
      );

      expect(find.byType(Scaffold), findsOneWidget);
      ScaffoldMessenger.of(innerContext)
          .showSnackBar(const SnackBar(content: Text('Anchored cleanly')));
      await tester.pumpAndSettle();

      expect(find.text('Anchored cleanly'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  group('Unaudited screens 320dp 2.0x light/dark smoke & semantics audit', () {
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
  });
}
