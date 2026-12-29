import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/features/map/services/poi_search.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';

void main() {
  test('every POI across all campuses resolves in all languages and is searchable', () {
    final index = PoiSearchIndex(campusPois);

    for (final language in AppLanguage.values) {
      final l10n = language.l10n;
      for (final entry in campusPois.entries) {
        for (final poi in entry.value) {
          final label = poi.localizedLabel(l10n);
          expect(
            label.trim(),
            isNotEmpty,
            reason: 'Empty label for ${poi.place} in ${language.name}',
          );
          final hits = index.search(label, currentCampusIndex: entry.key);
          expect(
            hits.any((h) => h.poi.place == poi.place),
            isTrue,
            reason:
                'POI not searchable by name: ${poi.place} ("$label") in ${language.name}',
          );
        }
      }
    }
  });

  test('every PlaceId resolves to a non-empty string in every language', () {
    for (final language in AppLanguage.values) {
      final l10n = language.l10n;
      for (final place in PlaceId.values) {
        expect(
          place.localizedName(l10n).trim(),
          isNotEmpty,
          reason: 'Empty label for $place in ${language.name}',
        );
      }
    }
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
