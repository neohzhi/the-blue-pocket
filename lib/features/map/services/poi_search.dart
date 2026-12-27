import 'dart:ui' show TextRange;

import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/shared/campus/poi_category.dart';
import 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';

typedef PoiSearchHit = ({PoiMarker poi, int campusIndex});

final RegExp _nonWord = RegExp(r'[^\p{L}\p{N}\p{M}]+', unicode: true);
final RegExp _combiningMark = RegExp(r'\p{M}', unicode: true);

int _extendPastCombiningMarks(String text, int index) {
  var end = index;
  while (end < text.length && _combiningMark.hasMatch(text[end])) {
    end++;
  }
  return end;
}

/// Lower-cases [input] and turns every run of punctuation or whitespace into a
/// single space, so "PFI-1 / KKTAR" and "pfi 1 kktar" compare equal.
String normalizeSearchText(String input) =>
    input.toLowerCase().replaceAll(_nonWord, ' ').trim();

class _Entry {
  _Entry({
    required this.poi,
    required this.campusIndex,
    required this.order,
    required this.names,
    required this.categories,
  });

  final PoiMarker poi;
  final int campusIndex;
  final int order;
  final List<_Name> names;
  final List<_Name> categories;
}

class _Name {
  _Name(this.normalized)
    : words = normalized.split(' '),
      compact = normalized.replaceAll(' ', '');

  final String normalized;
  final List<String> words;
  final String compact;
}

/// In-memory search over every campus' pins. Names and categories are indexed
/// in all supported languages once, so a query finds a place whichever
/// language it is typed in ("dewan", "hall" and "大礼堂" find the same pin).
class PoiSearchIndex {
  PoiSearchIndex(Map<int, List<PoiMarker>> poisByCampus) {
    var order = 0;
    for (final entry in poisByCampus.entries) {
      for (final poi in entry.value) {
        _entries.add(
          _Entry(
            poi: poi,
            campusIndex: entry.key,
            order: order++,
            names: _namesFor(poi.labelKey),
            categories: [
              ..._namesFor(poi.category.labelKey),
              _Name(normalizeSearchText(poi.category.name)),
            ],
          ),
        );
      }
    }
  }

  final List<_Entry> _entries = [];

  static List<_Name> _namesFor(String key) {
    final seen = <String>{};
    final names = <_Name>[];
    for (final table in appTranslations.values) {
      final text = table[key];
      if (text == null) continue;
      final normalized = normalizeSearchText(text);
      if (normalized.isNotEmpty && seen.add(normalized)) {
        names.add(_Name(normalized));
      }
    }
    if (names.isEmpty) {
      final normalized = normalizeSearchText(key);
      if (normalized.isNotEmpty) {
        names.add(_Name(normalized));
      }
    }
    return names;
  }

  /// Hits for [query], the current campus first, then best match first.
  List<PoiSearchHit> search(String query, {required int currentCampusIndex}) {
    final normalized = normalizeSearchText(query);
    if (normalized.isEmpty) return const [];

    final tokens = normalized.split(' ');
    final compactQuery = normalized.replaceAll(' ', '');

    final scored = <({_Entry entry, int score})>[];
    for (final entry in _entries) {
      var best = 0;
      for (final name in entry.names) {
        final score = _scoreName(name, normalized, tokens, compactQuery);
        if (score > best) best = score;
      }
      if (best == 0) {
        for (final category in entry.categories) {
          if (_matchesAllTokens(category, tokens) > 0) {
            best = 1;
            break;
          }
        }
      }
      if (best > 0) scored.add((entry: entry, score: best));
    }

    scored.sort((a, b) {
      final aHere = a.entry.campusIndex == currentCampusIndex ? 0 : 1;
      final bHere = b.entry.campusIndex == currentCampusIndex ? 0 : 1;
      if (aHere != bHere) return aHere - bHere;
      if (a.score != b.score) return b.score - a.score;
      return a.entry.order - b.entry.order;
    });

    return [
      for (final s in scored)
        (poi: s.entry.poi, campusIndex: s.entry.campusIndex),
    ];
  }

  static int _tokenScore(_Name name, String token) {
    if (name.words.any((word) => word.startsWith(token))) return 3;
    if (token.length > 1 && name.normalized.contains(token)) return 1;
    return 0;
  }

  static int _matchesAllTokens(_Name name, List<String> tokens) {
    var total = 0;
    for (final token in tokens) {
      final score = _tokenScore(name, token);
      if (score == 0) return 0;
      total += score;
    }
    return total;
  }

  static int _scoreName(
    _Name name,
    String normalizedQuery,
    List<String> tokens,
    String compactQuery,
  ) {
    var score = _matchesAllTokens(name, tokens);
    if (score > 0) {
      if (name.normalized == normalizedQuery) {
        score += 20;
      } else if (name.normalized.startsWith(normalizedQuery)) {
        score += 6;
      }
      return score;
    }
    if (compactQuery.length > 1 && name.compact.contains(compactQuery)) {
      return 1;
    }
    return 0;
  }
}

/// Character ranges of [text] to emphasise for [query]: each typed word where
/// it appears, or the whole run when the query matches across spaces or
/// punctuation ("pfi1" in "PFI 1"). Empty when the match came from another
/// language or a category name.
List<TextRange> searchHighlightRanges(String text, String query) {
  final normalized = normalizeSearchText(query);
  if (normalized.isEmpty) return const [];

  final lower = text.toLowerCase();
  if (lower.length != text.length) return const [];

  final tokens = normalized.split(' ');
  final ranges = <TextRange>[];
  var matchedTokens = 0;
  for (final token in tokens) {
    final start = _findWordStart(lower, token);
    if (start != -1) {
      matchedTokens++;
      final end = _extendPastCombiningMarks(lower, start + token.length);
      ranges.add(TextRange(start: start, end: end));
    }
  }

  if (matchedTokens < tokens.length) {
    final compactQuery = normalized.replaceAll(' ', '');
    final indices = <int>[];
    final compact = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      if (!_nonWord.hasMatch(lower[i])) {
        indices.add(i);
        compact.write(lower[i]);
      }
    }
    final at = compact.toString().indexOf(compactQuery);
    if (at != -1) {
      final end = _extendPastCombiningMarks(
        lower,
        indices[at + compactQuery.length - 1] + 1,
      );
      ranges
        ..clear()
        ..add(TextRange(start: indices[at], end: end));
    }
  }

  if (ranges.isEmpty) return const [];

  ranges.sort((a, b) => a.start - b.start);
  final merged = <TextRange>[ranges.first];
  for (final range in ranges.skip(1)) {
    final last = merged.last;
    if (range.start <= last.end) {
      merged[merged.length - 1] = TextRange(
        start: last.start,
        end: range.end > last.end ? range.end : last.end,
      );
    } else {
      merged.add(range);
    }
  }
  return merged;
}

int _findWordStart(String lower, String token) {
  var from = 0;
  var firstAnywhere = -1;
  while (true) {
    final at = lower.indexOf(token, from);
    if (at == -1) break;
    firstAnywhere = firstAnywhere == -1 ? at : firstAnywhere;
    if (at == 0 || _nonWord.hasMatch(lower[at - 1])) return at;
    from = at + 1;
  }
  return token.length > 1 ? firstAnywhere : -1;
}
