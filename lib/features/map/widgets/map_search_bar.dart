import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/features/map/services/poi_search.dart';
import 'package:the_blue_pocket/features/map/widgets/quick_chip.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';
import 'package:the_blue_pocket/shared/campus/campus_provider.dart';
import 'package:the_blue_pocket/shared/campus/poi_category.dart';

typedef _SearchResult = ({PoiMarker poi, int campusIndex, Campus campus});

class MapSearchBar extends ConsumerStatefulWidget {
  final List<Campus> campuses;
  final ValueChanged<int> onCampusSelected;
  final Map<int, List<PoiMarker>> allCampusPois;
  final void Function(PoiMarker poi, int campusIndex) onPoiSelected;

  const MapSearchBar({
    super.key,
    required this.campuses,
    required this.onCampusSelected,
    required this.allCampusPois,
    required this.onPoiSelected,
  });

  @override
  ConsumerState<MapSearchBar> createState() => _MapSearchBarState();
}

class _MapSearchBarState extends ConsumerState<MapSearchBar> {
  final TextEditingController _searchController = TextEditingController();

  final FocusNode _focusNode = FocusNode();

  static const _searchDebounce = Duration(milliseconds: 100);

  Timer? _searchDebounceTimer;
  late PoiSearchIndex _searchIndex;

  List<_SearchResult> _filteredPois = [];

  /// The exact query that produced [_filteredPois]. Highlighting and the
  /// "show results" decision use this, never the live text field, so the rows
  /// on screen always agree with what is highlighted in them while the
  /// debounce timer is still pending.
  String _resultsQuery = '';

  /// Live "is there text in the field" flag, for the clear button only.
  bool _hasText = false;

  bool _isSearching = false;

  /// Screen-reader result summaries are spoken once typing settles, not on
  /// every keystroke.
  static const _announceDelay = Duration(milliseconds: 600);

  Timer? _announceTimer;
  String? _lastAnnouncement;

  @override
  void initState() {
    super.initState();

    _searchIndex = PoiSearchIndex(widget.allCampusPois);
    _searchController.addListener(_onSearchChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant MapSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.allCampusPois, widget.allCampusPois)) {
      _searchIndex = PoiSearchIndex(widget.allCampusPois);
    }
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _announceTimer?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text;

    final hasText = query.isNotEmpty;
    if (hasText != _hasText) setState(() => _hasText = hasText);

    _searchDebounceTimer?.cancel();

    // The controller also notifies for cursor / selection moves. If the text
    // is what the visible results were built from, there is nothing to redo.
    if (query == _resultsQuery) return;

    if (normalizeSearchText(query).isEmpty) {
      _runSearch(query);
      return;
    }

    _searchDebounceTimer = Timer(_searchDebounce, () {
      if (mounted) _runSearch(query);
    });
  }

  void _runSearch(String query) {
    final hits = _searchIndex.search(
      query,
      currentCampusIndex: ref.read(campusProvider),
    );

    setState(() {
      _resultsQuery = query;
      _filteredPois = [
        for (final hit in hits)
          (
            poi: hit.poi,
            campusIndex: hit.campusIndex,
            campus: widget.campuses[hit.campusIndex],
          ),
      ];
    });

    _scheduleResultsAnnouncement();
  }

  /// Tells screen-reader users what the list now holds ("3 results" / "no
  /// results"), since a list that changes silently is invisible to them. Waits
  /// for typing to settle and skips repeats of the same message.
  void _scheduleResultsAnnouncement() {
    _announceTimer?.cancel();

    if (normalizeSearchText(_resultsQuery).isEmpty) {
      _lastAnnouncement = null;
      return;
    }

    _announceTimer = Timer(_announceDelay, () {
      if (!mounted || !_isSearching) return;
      if (!MediaQuery.supportsAnnounceOf(context)) return;

      final t = ref.read(localeProvider.notifier).t;
      final count = _filteredPois.length;
      final message = switch (count) {
        0 => t('map_search_no_results'),
        1 => t('map_search_result_one'),
        _ => t('map_search_results_count', {'count': '$count'}),
      };

      if (message == _lastAnnouncement) return;
      _lastAnnouncement = message;

      SemanticsService.sendAnnouncement(
        View.of(context),
        message,
        Directionality.of(context),
      );
    });
  }

  /// Clears the query and keeps the caret in the field so the user can retype
  /// straight away (a screen-reader activation or a lost focus would otherwise
  /// leave them having to find and tap the field again).
  void _onClearPressed() {
    _searchController.clear();
    _focusNode.requestFocus();
  }

  void _selectResult(_SearchResult result) {
    _focusNode.unfocus();
    _searchController.clear();
    widget.onPoiSelected(result.poi, result.campusIndex);
  }

  void _onSubmitted(String _) {
    if (_filteredPois.isEmpty) return;
    _selectResult(_filteredPois.first);
  }

  void _onFocusChanged() {
    if (_isSearching != _focusNode.hasFocus) {
      setState(() {
        _isSearching = _focusNode.hasFocus;
      });
    }
  }

  Widget _buildHighlightedText(String text, String query, TextStyle baseStyle) {
    final ranges = searchHighlightRanges(text, query);
    if (ranges.isEmpty) {
      return Text(
        text,
        style: baseStyle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }

    final boldStyle = baseStyle.copyWith(fontWeight: FontWeight.bold);
    final spans = <TextSpan>[];
    var cursor = 0;
    for (final range in ranges) {
      if (range.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, range.start)));
      }
      spans.add(
        TextSpan(
          text: text.substring(range.start, range.end),
          style: boldStyle,
        ),
      );
      cursor = range.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Future<void> _showCampusPicker() async {
    _focusNode.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();

    final scheme = Theme.of(context).colorScheme;

    await showGlassModalBottomSheet(
      context: context,
      maxHeightRatio: 0.6,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ref.read(localeProvider.notifier).t('map_switch_campus'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.campuses.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final isSelected = i == ref.read(campusProvider);

                    final campusName = ref
                        .read(localeProvider.notifier)
                        .t(widget.campuses[i].nameKey);

                    return MergeSemantics(
                      child: Semantics(
                        button: true,
                        selected: isSelected,
                        label: campusName,
                        onTap: () {
                          widget.onCampusSelected(i);
                          Navigator.pop(context);
                        },
                        child: InkWell(
                          onTap: () {
                            widget.onCampusSelected(i);
                            Navigator.pop(context);
                          },
                          excludeFromSemantics: true,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? scheme.primaryContainer.withValues(
                                      alpha: 0.4,
                                    )
                                  : scheme.surfaceContainerHighest.withValues(
                                      alpha: 0.3,
                                    ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? scheme.primary
                                    : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                ExcludeSemantics(
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? scheme.primary
                                          : scheme.onSurface.withValues(
                                              alpha: 0.08,
                                            ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.school_rounded,
                                      size: 18,
                                      color: isSelected
                                          ? scheme.onPrimary
                                          : scheme.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: ExcludeSemantics(
                                    child: Text(
                                      campusName,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? scheme.onPrimaryContainer
                                            : scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  ExcludeSemantics(
                                    child: Icon(
                                      Icons.check_circle_rounded,
                                      color: scheme.primary,
                                      size: 22,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (mounted) {
      _focusNode.unfocus();
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  void _onChipSelected(String key) {
    final localizedLabel = ref.read(localeProvider.notifier).t(key);

    _searchController.text = localizedLabel;

    _searchDebounceTimer?.cancel();
    _runSearch(localizedLabel);
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = ref.watch(translationProvider);
    final selectedCampusIndex = ref.watch(campusProvider);

    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Results are shown for the query that produced them, not the live text.
    final showResults = _isSearching && _resultsQuery.isNotEmpty;

    // Brand blue is only 3.6:1 on the dark card (below the 4.5:1 needed for
    // small text); lift it toward the text colour in dark mode (~6.7:1).
    final currentCampusColor = isDark
        ? Color.lerp(scheme.primary, scheme.onSurface, 0.45)!
        : scheme.primary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassCard(
          borderRadius: 28,
          enableBlur: false,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 6, right: 4),
                child: MergeSemantics(
                  child: Semantics(
                    button: true,
                    label:
                        '${t('map_switch_campus')}: '
                        '${t(widget.campuses[selectedCampusIndex].nameKey)}',
                    onTap: _showCampusPicker,
                    child: InkWell(
                      onTap: _showCampusPicker,
                      excludeFromSemantics: true,
                      borderRadius: BorderRadius.circular(24),
                      // The pill itself is ~34dp tall; the tappable area is
                      // padded out to the 48dp minimum touch target.
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Center(
                          widthFactor: 1,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: ExcludeSemantics(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.location_on_rounded,
                                    size: 16,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 90,
                                    ),
                                    child: Text(
                                      t(
                                        widget
                                            .campuses[selectedCampusIndex]
                                            .nameKey,
                                      ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: scheme.primary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_drop_down_rounded,
                                    size: 18,
                                    color: scheme.primary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _focusNode,
                  textInputAction: TextInputAction.search,
                  autocorrect: false,
                  enableSuggestions: false,
                  onSubmitted: _onSubmitted,
                  style: TextStyle(fontSize: 14, color: scheme.onSurface),
                  decoration: InputDecoration(
                    hintText: t('map_search_hint'),
                    hintStyle: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              if (_hasText)
                IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 20),
                  color: scheme.onSurfaceVariant,
                  tooltip: t('map_search_clear'),
                  onPressed: _onClearPressed,
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Icon(
                    Icons.search_rounded,
                    size: 22,
                    color: scheme.primary,
                  ),
                ),
            ],
          ),
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 200),
          crossFadeState: _isSearching
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  for (final category in PoiCategory.values) ...[
                    if (category != PoiCategory.values.first)
                      const SizedBox(width: 8),
                    QuickChip(
                      labelKey: category.labelKey,
                      icon: category.icon,
                      onTap: _onChipSelected,
                    ),
                  ],
                ],
              ),
            ),
          ),
          secondChild: const SizedBox(width: double.infinity, height: 0),
        ),
        if (showResults) ...[
          const SizedBox(height: 8),
          GlassCard(
            borderRadius: 20,
            enableBlur: false,
            padding: EdgeInsets.zero,
            child: Container(
              constraints: const BoxConstraints(maxHeight: 260),
              child: _filteredPois.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 28,
                        horizontal: 16,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 28,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            t('map_search_no_results'),
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: _filteredPois.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: scheme.outlineVariant.withValues(alpha: 0.2),
                      ),
                      itemBuilder: (context, index) {
                        final result = _filteredPois[index];

                        final label = t(result.poi.labelKey);
                        final campusName = t(result.campus.nameKey);
                        final categoryName = t(result.poi.category.labelKey)
                            .toUpperCase();

                        final isCurrentCampus =
                            result.campusIndex == selectedCampusIndex;

                        return ListTile(
                          // Two-line rows at the default density, with an
                          // explicit floor so they can never drop under the
                          // 48dp minimum touch target.
                          dense: true,
                          minTileHeight: 56,
                          leading: Icon(
                            result.poi.category.icon,
                            color: scheme.primary,
                            size: 22,
                          ),
                          title: _buildHighlightedText(
                            label,
                            _resultsQuery,
                            (textTheme.bodyMedium ??
                                    const TextStyle(fontSize: 14))
                                .copyWith(
                                  fontWeight: FontWeight.w400,
                                  color: scheme.onSurface,
                                ),
                          ),
                          subtitle: Text(
                            isCurrentCampus
                                ? '$categoryName • '
                                      '$campusName '
                                      '${t('map_search_current_suffix')}'
                                : '$categoryName • '
                                      '$campusName',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style:
                                (textTheme.bodySmall ??
                                        const TextStyle(fontSize: 12))
                                    .copyWith(
                                      color: isCurrentCampus
                                          ? currentCampusColor
                                          : scheme.onSurfaceVariant,
                                      fontWeight: isCurrentCampus
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      letterSpacing: 0.4,
                                    ),
                          ),
                          onTap: () => _selectResult(result),
                        );
                      },
                    ),
            ),
          ),
        ],
      ],
    );
  }
}
