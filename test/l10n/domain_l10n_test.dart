import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/providers/transit_selection_provider.dart';
import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';
import 'package:the_blue_pocket/shared/campus/poi_category.dart';

void main() {
  group('domain l10n resolvers', () {
    test(
      'every domain enum and table resolves to non-empty text in all locales',
      () {
        for (final uiLang in AppLanguage.values) {
          final l10n = uiLang.l10n;
          final tag = uiLang.name;

          for (final lang in AppLanguage.values) {
            expect(
              lang.localizedName(l10n).trim(),
              isNotEmpty,
              reason: '$tag $lang',
            );
          }
          for (final category in PoiCategory.values) {
            expect(
              category.localizedLabel(l10n).trim(),
              isNotEmpty,
              reason: '$tag $category',
            );
          }
          for (final day in PoiDay.values) {
            expect(
              day.localizedLabel(l10n).trim(),
              isNotEmpty,
              reason: '$tag $day',
            );
          }
          for (final amenity in PoiAmenity.values) {
            expect(
              amenity.localizedLabel(l10n).trim(),
              isNotEmpty,
              reason: '$tag $amenity',
            );
          }
          for (final place in PlaceId.values) {
            expect(
              place.localizedName(l10n).trim(),
              isNotEmpty,
              reason: '$tag $place',
            );
          }
          for (final campus in campuses) {
            expect(
              campus.localizedName(l10n).trim(),
              isNotEmpty,
              reason: '$tag campus',
            );
          }
          for (final link in [...kAcademicLinks, ...kEmergencyLinks]) {
            expect(
              link.title(l10n).trim(),
              isNotEmpty,
              reason: '$tag ${link.id} title',
            );
            expect(
              link.subtitle(l10n).trim(),
              isNotEmpty,
              reason: '$tag ${link.id} subtitle',
            );
          }
          for (final route in allRoutes) {
            expect(
              route.localizedName(l10n).trim(),
              isNotEmpty,
              reason: '$tag ${route.id}',
            );
          }
          for (final zone in kTransitZones) {
            expect(
              transitZoneLabel(l10n, zone).trim(),
              isNotEmpty,
              reason: '$tag $zone',
            );
          }
          for (var d = DateTime.monday; d <= DateTime.sunday; d++) {
            expect(dayName(l10n, d).trim(), isNotEmpty, reason: '$tag day $d');
            expect(
              dayShortName(l10n, d).trim(),
              isNotEmpty,
              reason: '$tag dayShort $d',
            );
          }
        }
      },
    );
  });

  group('multi-placeholder argument order', () {
    test(
      'all 12 multi-placeholder methods place distinct markers in all locales',
      () {
        for (final lang in AppLanguage.values) {
          final l10n = lang.l10n;
          final tag = lang.name;

          expect(
            l10n.widget_duration_hours_minutes('<<HR>>', '<<MIN>>'),
            allOf(contains('<<HR>>'), contains('<<MIN>>')),
            reason: tag,
          );
          expect(
            l10n.widget_arrive_eta_in('<<TIME>>', '<<DUR>>'),
            allOf(contains('<<TIME>>'), contains('<<DUR>>')),
            reason: tag,
          );
          expect(
            l10n.widget_depart_eta_in('<<TIME>>', '<<DUR>>'),
            allOf(contains('<<TIME>>'), contains('<<DUR>>')),
            reason: tag,
          );
          expect(
            l10n.hubcustom_moved_announcement(
              '<<TITLE>>',
              '<<POS>>',
              '<<TOT>>',
            ),
            allOf(
              contains('<<TITLE>>'),
              contains('<<POS>>'),
              contains('<<TOT>>'),
            ),
            reason: tag,
          );
          expect(
            l10n.onboarding_step_of('<<CUR>>', '<<TOT>>'),
            allOf(contains('<<CUR>>'), contains('<<TOT>>')),
            reason: tag,
          );
          expect(
            l10n.timetable_picker_group_summary('<<CNT>>', '<<SUBJ>>'),
            allOf(contains('<<CNT>>'), contains('<<SUBJ>>')),
            reason: tag,
          );
          expect(
            l10n.reminder_body('<<ROOM>>', '<<TIME>>'),
            allOf(contains('<<ROOM>>'), contains('<<TIME>>')),
            reason: tag,
          );
          expect(
            l10n.timetable_conflict('<<SUBJ>>', '<<TIME>>'),
            allOf(contains('<<SUBJ>>'), contains('<<TIME>>')),
            reason: tag,
          );
          expect(
            l10n.timetable_changes_compare('<<FIELD>>', '<<MINE>>', '<<OFF>>'),
            allOf(
              contains('<<FIELD>>'),
              contains('<<MINE>>'),
              contains('<<OFF>>'),
            ),
            reason: tag,
          );
          expect(
            l10n.timetable_changes_action_for('<<ACT>>', '<<NAME>>'),
            allOf(contains('<<ACT>>'), contains('<<NAME>>')),
            reason: tag,
          );
          expect(
            l10n.timetable_import_confirm_body(
              '<<ADD>>',
              '<<CHG>>',
              '<<GRP>>',
              '<<SEM>>',
            ),
            allOf(
              contains('<<ADD>>'),
              contains('<<CHG>>'),
              contains('<<GRP>>'),
              contains('<<SEM>>'),
            ),
            reason: tag,
          );
          expect(
            l10n.timetable_semester_label('<<LVL>>', '<<NUM>>'),
            allOf(contains('<<LVL>>'), contains('<<NUM>>')),
            reason: tag,
          );
        }

        // Guard exact English slot order for the two previously swapped traps.
        expect(
          AppLanguage.en.l10n.timetable_changes_compare('Day', 'Tue', 'Mon'),
          'Day: official Mon, yours Tue',
        );
        expect(
          AppLanguage.en.l10n.timetable_import_confirm_body(
            '2',
            '1',
            'G1',
            'Sem 1',
          ),
          'G1 · Sem 1\nChanges: 1. Added classes: 2.',
        );
      },
    );
  });

  group('BusWidgetService headless localization', () {
    const homeWidgetChannel = MethodChannel('home_widget');
    late Map<String, Object?> widgetStore;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      widgetStore = {};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(homeWidgetChannel, (call) async {
            switch (call.method) {
              case 'setAppGroupId':
              case 'updateWidget':
                return true;
              case 'saveWidgetData':
                final args = call.arguments as Map<Object?, Object?>;
                widgetStore[args['id'] as String] = args['data'];
                return true;
              case 'getWidgetData':
                final args = call.arguments as Map<Object?, Object?>;
                return widgetStore[args['id'] as String];
              default:
                return null;
            }
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(homeWidgetChannel, null);
    });

    test('unpinned refresh without a saved choice follows the phone', () async {
      final dispatcher = TestWidgetsFlutterBinding.instance.platformDispatcher;
      addTearDown(dispatcher.clearLocalesTestValue);
      dispatcher.localesTestValue = const [Locale('ms', 'MY')];

      for (final saved in <Map<String, Object>>[
        {},
        {BusWidgetService.prefsLanguageKey: 'not_a_language'},
      ]) {
        widgetStore.clear();
        SharedPreferences.setMockInitialValues(saved);
        await BusWidgetService.refreshFromStorage();
        expect(widgetStore[BusWidgetService.kHasPin], 'false');
        expect(
          widgetStore[BusWidgetService.kEmptyTitle],
          AppLanguage.ms.l10n.widget_empty_title,
        );
        expect(
          widgetStore[BusWidgetService.kEmptyBody],
          AppLanguage.ms.l10n.widget_empty_body,
        );
      }
    });

    test('unsupported phone language leaves the native fallback', () async {
      final dispatcher = TestWidgetsFlutterBinding.instance.platformDispatcher;
      addTearDown(dispatcher.clearLocalesTestValue);
      dispatcher.localesTestValue = const [Locale('fr', 'FR')];
      SharedPreferences.setMockInitialValues({});

      await BusWidgetService.refreshFromStorage();
      expect(widgetStore[BusWidgetService.kEmptyTitle], '');
      expect(widgetStore[BusWidgetService.kEmptyBody], '');
    });

    test(
      'refreshFromStorage clears with localized copy when language is saved',
      () async {
        SharedPreferences.setMockInitialValues({
          BusWidgetService.prefsLanguageKey: 'ms',
        });
        await BusWidgetService.refreshFromStorage();
        expect(widgetStore[BusWidgetService.kHasPin], 'false');
        expect(
          widgetStore[BusWidgetService.kEmptyTitle],
          AppLanguage.ms.l10n.widget_empty_title,
        );
        expect(
          widgetStore[BusWidgetService.kEmptyBody],
          AppLanguage.ms.l10n.widget_empty_body,
        );
      },
    );

    test('refreshFromStorage writes exact native template tokens for every language', () async {
      final routeId = allRoutes.first.id;
      for (final lang in AppLanguage.values) {
        widgetStore.clear();
        SharedPreferences.setMockInitialValues({
          BusWidgetService.prefsRouteIdKey: routeId,
          BusWidgetService.prefsLanguageKey: lang.name,
        });
        await BusWidgetService.refreshFromStorage();

        expect(widgetStore[BusWidgetService.kHasPin], 'true');
        expect(
          widgetStore[BusWidgetService.kRouteName],
          allRoutes.first.localizedName(lang.l10n),
        );
        expect(
          widgetStore[BusWidgetService.kServiceStartsTemplate],
          contains('{time}'),
        );
        expect(
          widgetStore[BusWidgetService.kServiceEndedTemplate],
          contains('{time}'),
        );
        expect(
          widgetStore[BusWidgetService.kArriveEtaNowTemplate],
          contains('{time}'),
        );
        expect(
          widgetStore[BusWidgetService.kArriveEtaInTemplate],
          allOf(contains('{time}'), contains('{duration}')),
        );
        expect(
          widgetStore[BusWidgetService.kDepartEtaNowTemplate],
          contains('{time}'),
        );
        expect(
          widgetStore[BusWidgetService.kDepartEtaInTemplate],
          allOf(contains('{time}'), contains('{duration}')),
        );
        expect(
          widgetStore[BusWidgetService.kDurationMinutesTemplate],
          contains('{min}'),
        );
        expect(
          widgetStore[BusWidgetService.kDurationHoursTemplate],
          contains('{hr}'),
        );
        expect(
          widgetStore[BusWidgetService.kDurationHoursMinutesTemplate],
          allOf(contains('{hr}'), contains('{min}')),
        );
      }
    });
  });
}
