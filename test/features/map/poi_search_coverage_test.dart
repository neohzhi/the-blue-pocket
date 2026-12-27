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

  test('normalizeSearchText preserves Tamil combining marks', () {
    expect(normalizeSearchText('நூலகம்'), 'நூலகம்');
    expect(normalizeSearchText('சேவைகள்'), 'சேவைகள்');
    expect(normalizeSearchText('கல்வி'), 'கல்வி');
  });

  test('searchHighlightRanges does not split Tamil grapheme clusters', () {
    const word = 'நூலகம்';
    final ranges = searchHighlightRanges(word, 'நூ');
    expect(ranges, hasLength(1));
    expect(ranges.single.textInside(word), 'நூ');

    // Query with bare base consonant must extend past trailing combining mark.
    final baseRanges = searchHighlightRanges(word, 'ந');
    expect(baseRanges, hasLength(1));
    expect(baseRanges.single.textInside(word), 'நூ');
  });

  test(
    'searchHighlightRanges falls back to compact match for partial tokens',
    () {
      final ranges = searchHighlightRanges('PFI1', 'pfi 1');
      expect(ranges, hasLength(1));
      expect(ranges.single.textInside('PFI1'), 'PFI1');
    },
  );
}
