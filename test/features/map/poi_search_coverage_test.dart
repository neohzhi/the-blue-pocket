import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/features/map/services/poi_search.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';

void main() {
  setUpAll(ensureTranslationsLoaded);

  test('every POI across all campuses has an ARB key and is searchable', () {
    final index = PoiSearchIndex(campusPois);
    final en = appTranslations[AppLanguage.en]!;

    for (final entry in campusPois.entries) {
      for (final poi in entry.value) {
        final label = en[poi.labelKey];
        expect(label, isNotNull, reason: 'Missing ARB key: ${poi.labelKey}');
        final hits = index.search(label!, currentCampusIndex: entry.key);
        expect(
          hits.any((h) => h.poi.labelKey == poi.labelKey),
          isTrue,
          reason: 'POI not searchable by name: ${poi.labelKey} ("$label")',
        );
      }
    }
  });

  test('PoiSearchIndex falls back to normalized key when missing from ARB', () {
    final index = PoiSearchIndex({
      0: [
        PoiMarker(
          'Unlisted Test Cafe',
          campusPois[0]!.first.position,
          campusPois[0]!.first.category,
        ),
      ],
    });
    expect(index.search('Unlisted', currentCampusIndex: 0), hasLength(1));
  });
}
