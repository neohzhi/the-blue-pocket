import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/map/widgets/poi_detail_sheet.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/shared/campus/pois/kangar_pois.dart';
import 'package:the_blue_pocket/shared/campus/pois/pauh_putra_pois.dart';
import 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';
import 'package:the_blue_pocket/shared/campus/pois/unicity_pois.dart';

import '../../support/harness.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await ensureTranslationsLoaded();
  });

  final allWithHours = [...kangarCityPois, ...pauhPutraPois, ...unicityPois]
      .where((p) => p.operatingHours != null && p.operatingHours!.isNotEmpty)
      .toList();

  final cafePfi2 = pauhPutraPois.firstWhere(
    (p) => p.labelKey == 'place_cafeteria_pfi_2',
  );

  group('PoiHours.formatTimeRange', () {
    for (final language in AppLanguage.values) {
      testWidgets('formats 24h hours without AM/PM for ${language.name}', (
        tester,
      ) async {
        final formatted = <String>[];
        await pumpApp(
          tester,
          Builder(
            builder: (context) {
              return MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(alwaysUse24HourFormat: true),
                child: Builder(
                  builder: (inner) {
                    for (final poi in allWithHours) {
                      for (final hours in poi.operatingHours!) {
                        formatted.add(hours.formatTimeRange(inner));
                      }
                    }
                    return const SizedBox.shrink();
                  },
                ),
              );
            },
          ),
          language: language,
        );

        expect(formatted, isNotEmpty);
        for (final value in formatted) {
          expect(value, isNot(contains('AM')));
          expect(value, isNot(contains('PM')));
          expect(value, contains('–'));
        }
      });
    }

    testWidgets('preserves approximate markers on cafeteria PFI 2', (
      tester,
    ) async {
      String? rendered;
      await pumpApp(
        tester,
        Builder(
          builder: (context) {
            rendered = cafePfi2.operatingHours!.first.formatTimeRange(context);
            return const SizedBox.shrink();
          },
        ),
      );

      expect(rendered, startsWith('~ '));
      expect(rendered, endsWith(' ~'));
    });
  });

  group('PoiDetailSheet lays out without overflow on a small phone', () {
    for (final brightness in Brightness.values) {
      for (final language in AppLanguage.values) {
        for (final scale in kTextScales) {
          testWidgets('${brightness.name} ${language.name} at ${scale}x', (
            tester,
          ) async {
            await pumpApp(
              tester,
              Theme(
                data: ThemeData(brightness: brightness, useMaterial3: true),
                child: Scaffold(
                  body: PoiDetailSheet(poi: cafePfi2, onOpenInMaps: () {}),
                ),
              ),
              language: language,
              textScale: scale,
            );

            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
}
