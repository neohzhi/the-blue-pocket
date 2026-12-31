import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/features/map/map_constants.dart';
import 'package:the_blue_pocket/features/map/services/poi_search.dart';
import 'package:the_blue_pocket/features/map/widgets/quick_chip.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';
import 'package:the_blue_pocket/shared/campus/campus_provider.dart';
import 'package:the_blue_pocket/shared/campus/poi_category.dart';

typedef _SearchResult = ({PoiMarker poi, int campusIndex, Campus campus});

class MapSearchBar extends ConsumerStatefulWidget {
  final List<Campus> campuses;
  final ValueChanged<int> onCampusSelected;
  final Map<int, List<PoiMarker>> allCampusPois;
  final void Function(PoiMarker poi, int campusIndex) onPoiSelected;

  /// Reports the rendered height of the idle search bar + quick chips header so
  /// the map can position selected POIs accurately at any text scale.
  final ValueChanged<double>? onHeaderHeightChanged;

  const MapSearchBar({
    super.key,
    required this.campuses,
    required this.onCampusSelected,
    required this.allCampusPois,
    required this.onPoiSelected,
    this.onHeaderHeightChanged,
  });

  @override
  ConsumerState<MapSearchBar> createState() => MapSearchBarState();
}

class MapSearchBarState extends ConsumerState<MapSearchBar> {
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

  /// Keyboard focus inside the search TextField.
  bool _isFocused = false;

  /// Category-chip browsing active without summoning the soft keyboard.
  bool _isBrowsing = false;

  bool get _isSearching => _isFocused || _isBrowsing;

  bool _suppressSearchListener = false;

  /// Real measured height of the search bar card (replaces hard-coded offsets).
  double _searchBarHeight = kSearchBarCollapsedHeight;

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

  /// Dismisses focus and closes category-chip browsing results when the user
  /// taps the map canvas outside the search bar.
  void dismissSearch() {
    if (_isBrowsing) {
      _exitSearch();
    } else if (_focusNode.hasFocus) {
      _focusNode.unfocus();
    }
  }

  void _exitSearch() {
    _searchDebounceTimer?.cancel();
    _announceTimer?.cancel();
    _lastAnnouncement = null;
    _suppressSearchListener = true;
    try {
      _searchController.clear();
    } finally {
      _suppressSearchListener = false;
    }
    _focusNode.unfocus();
    if (!mounted) return;
    setState(() {
      _isFocused = false;
      _isBrowsing = false;
      _hasText = false;
      _resultsQuery = '';
      _filteredPois = [];
    });
  }

  void _onSearchChanged() {
    if (_suppressSearchListener) return;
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

      final l10n = ref.read(l10nProvider);
      final count = _filteredPois.length;
      final message = switch (count) {
        0 => l10n.map_search_no_results,
        1 => l10n.map_search_result_one,
        _ => l10n.map_search_results_count('$count'),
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

  /// Clears the query. When the field is focused, keeps the caret ready for
  /// retyping; when browsing via a category chip without the keyboard, exits
  /// search so quick chips reappear without popping the keyboard open.
  void _onClearPressed() {
    if (_isBrowsing && !_isFocused) {
      _exitSearch();
      return;
    }
    _searchController.clear();
    _focusNode.requestFocus();
  }

  void _selectResult(_SearchResult result) {
    _exitSearch();
    widget.onPoiSelected(result.poi, result.campusIndex);
  }

  void _onSubmitted(String _) {
    _searchDebounceTimer?.cancel();
    final query = _searchController.text;
    if (query != _resultsQuery) _runSearch(query);
    if (_filteredPois.isEmpty) return;
    _selectResult(_filteredPois.first);
  }

  void _onFocusChanged() {
    final hasFocus = _focusNode.hasFocus;
    if (_isFocused == hasFocus) return;
    setState(() {
      _isFocused = hasFocus;
      if (hasFocus) _isBrowsing = false;
    });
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

    final l10n = ref.read(l10nProvider);

    final picked = await showOptionSheet<int>(
      context,
      title: l10n.map_switch_campus,
      selected: ref.read(campusProvider),
      options: [
        for (var i = 0; i < widget.campuses.length; i++)
          SheetOption(value: i, label: widget.campuses[i].localizedName(l10n)),
      ],
    );
    if (!mounted) return;
    if (picked != null) widget.onCampusSelected(picked);

    _focusNode.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _onChipSelected(PoiCategory category) {
    final localizedLabel = category.localizedLabel(ref.read(l10nProvider));
    _searchDebounceTimer?.cancel();
    if (_focusNode.hasFocus) _focusNode.unfocus();
    _suppressSearchListener = true;
    try {
      _searchController.text = localizedLabel;
    } finally {
      _suppressSearchListener = false;
    }
    _hasText = localizedLabel.isNotEmpty;
    _isBrowsing = true;
    _isFocused = false;
    _runSearch(localizedLabel);
  }

  Widget _buildCampusPill(
    BuildContext context, {
    required AppLocalizations l10n,
    required ColorScheme scheme,
    required int selectedCampusIndex,
    required double maxWidth,
  }) {
    final campusName = widget.campuses[selectedCampusIndex].localizedName(l10n);
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: '${l10n.map_switch_campus}: $campusName',
        onTap: _showCampusPicker,
        child: InkWell(
          onTap: _showCampusPicker,
          excludeFromSemantics: true,
          borderRadius: BorderRadius.circular(24),
          // The pill itself is ~34dp tall; the tappable area is padded out to
          // the 48dp minimum touch target.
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
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: Text(
                          campusName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: scheme.primaryText,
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
    );
  }

  Widget _buildInputField({
    required AppLocalizations l10n,
    required ColorScheme scheme,
  }) {
    return Expanded(
      child: TextField(
        controller: _searchController,
        focusNode: _focusNode,
        textInputAction: TextInputAction.search,
        autocorrect: false,
        enableSuggestions: false,
        onSubmitted: _onSubmitted,
        style: TextStyle(fontSize: 14, color: scheme.onSurface),
        decoration: InputDecoration(
          hintText: l10n.map_search_hint,
          hintStyle: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildTrailingAction({
    required AppLocalizations l10n,
    required ColorScheme scheme,
  }) {
    if (_hasText) {
      return IconButton(
        icon: const Icon(Icons.clear_rounded, size: 20),
        color: scheme.onSurfaceVariant,
        tooltip: l10n.map_search_clear,
        onPressed: _onClearPressed,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Icon(Icons.search_rounded, size: 22, color: scheme.primary),
    );
  }

  Widget _buildResultTile(
    BuildContext context,
    _SearchResult result, {
    required AppLocalizations l10n,
    required ColorScheme scheme,
    required TextTheme textTheme,
    required int selectedCampusIndex,
    required Color currentCampusColor,
    VoidCallback? onTapOverride,
  }) {
    final label = result.poi.localizedLabel(l10n);
    final campusName = result.campus.localizedName(l10n);
    final categoryName = result.poi.category.localizedLabel(l10n);
    final isCurrentCampus = result.campusIndex == selectedCampusIndex;
    final smallStyle = (textTheme.bodySmall ?? const TextStyle(fontSize: 12))
        .copyWith(letterSpacing: 0);

    return ListTile(
      // Two-line rows at the default density, with an explicit floor so they
      // can never drop under the 48dp minimum touch target.
      dense: true,
      minTileHeight: 56,
      leading: Icon(result.poi.category.icon, color: scheme.primary, size: 22),
      title: _buildHighlightedText(
        label,
        _resultsQuery,
        (textTheme.bodyMedium ?? const TextStyle(fontSize: 14)).copyWith(
          fontWeight: FontWeight.w400,
          color: scheme.onSurface,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                categoryName,
                style: smallStyle.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              isCurrentCampus
                  ? '$campusName ${l10n.map_search_current_suffix}'
                  : campusName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: smallStyle.copyWith(
                color: isCurrentCampus
                    ? currentCampusColor
                    : scheme.onSurfaceVariant,
                fontWeight: isCurrentCampus
                    ? FontWeight.w600
                    : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
      onTap: onTapOverride ?? () => _selectResult(result),
    );
  }

  Future<void> _openResultsSheet({
    required AppLocalizations l10n,
    required ColorScheme scheme,
    required TextTheme textTheme,
    required int selectedCampusIndex,
    required Color currentCampusColor,
  }) async {
    _focusNode.unfocus();
    final results = List<_SearchResult>.from(_filteredPois);
    await showGlassModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => Material(
        type: MaterialType.transparency,
        child: ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 6),
          itemCount: results.length,
          separatorBuilder: (_, _) => Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.2),
          ),
          itemBuilder: (ctx, index) {
            final result = results[index];
            return _buildResultTile(
              ctx,
              result,
              l10n: l10n,
              scheme: scheme,
              textTheme: textTheme,
              selectedCampusIndex: selectedCampusIndex,
              currentCampusColor: currentCampusColor,
              onTapOverride: () {
                Navigator.of(sheetCtx).pop();
                _selectResult(result);
              },
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(campusProvider, (prev, next) {
      if (prev != next && _resultsQuery.isNotEmpty) {
        _runSearch(_resultsQuery);
      }
    });
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final selectedCampusIndex = ref.watch(campusProvider);
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reducedMotion = prefersReducedMotion(context);
    final scaledPillWidth = MediaQuery.textScalerOf(context)
        .scale(90)
        .clamp(90.0, 150.0);

    // Results are shown for the query that produced them, not the live text.
    final showResults =
        _isSearching && normalizeSearchText(_resultsQuery).isNotEmpty;

    // Brand blue is only 3.6:1 on the dark card (below the 4.5:1 needed for
    // small text); lift it toward the text colour in dark mode (~6.7:1).
    final currentCampusColor = isDark
        ? Color.lerp(scheme.primary, scheme.onSurface, 0.45)!
        : scheme.primary;

    final searchHeader = SizeReporter(
      onSizeChanged: (size) {
        if (!_isSearching) {
          widget.onHeaderHeightChanged?.call(size.height);
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizeReporter(
            onSizeChanged: (size) {
              if ((size.height - _searchBarHeight).abs() > 0.5 && mounted) {
                setState(() => _searchBarHeight = size.height);
              }
            },
            child: GlassCard(
              borderRadius: 28,
              enableBlur: false,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final stacked =
                      !_isSearching &&
                      constraints.maxWidth < 360 &&
                      MediaQuery.textScalerOf(context).scale(14) >= 20;

                  if (_isSearching) {
                    return Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.adaptive.arrow_back),
                          color: scheme.onSurfaceVariant,
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          onPressed: _exitSearch,
                        ),
                        _buildInputField(l10n: l10n, scheme: scheme),
                        _buildTrailingAction(l10n: l10n, scheme: scheme),
                      ],
                    );
                  }

                  if (stacked) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: _buildCampusPill(
                              context,
                              l10n: l10n,
                              scheme: scheme,
                              selectedCampusIndex: selectedCampusIndex,
                              maxWidth: (constraints.maxWidth - 72).clamp(
                                90.0,
                                double.infinity,
                              ),
                            ),
                          ),
                        ),
                        Divider(
                          height: 1,
                          indent: 12,
                          endIndent: 12,
                          color: scheme.outlineVariant.withValues(alpha: 0.25),
                        ),
                        Row(
                          children: [
                            const SizedBox(width: 8),
                            _buildInputField(l10n: l10n, scheme: scheme),
                            _buildTrailingAction(l10n: l10n, scheme: scheme),
                          ],
                        ),
                      ],
                    );
                  }

                  final pillMaxWidth = math.min(
                    scaledPillWidth,
                    constraints.maxWidth * 0.42,
                  );

                  return Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 6, right: 4),
                        child: _buildCampusPill(
                          context,
                          l10n: l10n,
                          scheme: scheme,
                          selectedCampusIndex: selectedCampusIndex,
                          maxWidth: pillMaxWidth,
                        ),
                      ),
                      _buildInputField(l10n: l10n, scheme: scheme),
                      _buildTrailingAction(l10n: l10n, scheme: scheme),
                    ],
                  );
                },
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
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
                        label: category.localizedLabel(l10n),
                        icon: category.icon,
                        onTap: () => _onChipSelected(category),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            secondChild: const SizedBox(width: double.infinity, height: 0),
          ),
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        searchHeader,
        if (showResults)
          Builder(
            builder: (context) {
              final media = MediaQuery.of(context);
              final topOccupied =
                  media.viewPadding.top +
                  kSearchBarTopOffset +
                  _searchBarHeight +
                  16.0;
              final availableHeight =
                  media.size.height - media.viewInsets.bottom - topOccupied;

              // Never hide results silently when the keyboard or large text
              // leaves little room: show a compact summary bar that opens a
              // scrollable modal sheet.
              if (availableHeight < 96.0) {
                if (_filteredPois.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: GlassCard(
                      borderRadius: 16,
                      enableBlur: false,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n.map_search_no_results,
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final count = _filteredPois.length;
                final countLabel = count == 1
                    ? l10n.map_search_result_one
                    : l10n.map_search_results_count('$count');

                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: GlassCard(
                    borderRadius: 16,
                    enableBlur: false,
                    padding: EdgeInsets.zero,
                    semanticLabel: countLabel,
                    onTap: () => _openResultsSheet(
                      l10n: l10n,
                      scheme: scheme,
                      textTheme: textTheme,
                      selectedCampusIndex: selectedCampusIndex,
                      currentCampusColor: currentCampusColor,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.place_outlined,
                              size: 20,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                countLabel,
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.expand_more_rounded,
                              size: 20,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }

              final resultsMaxHeight = availableHeight.isFinite
                  ? availableHeight.clamp(96.0, 260.0)
                  : 260.0;

              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: GlassCard(
                  borderRadius: 20,
                  enableBlur: false,
                  padding: EdgeInsets.zero,
                  child: Container(
                    constraints: BoxConstraints(maxHeight: resultsMaxHeight),
                    child: _filteredPois.isEmpty
                        ? SingleChildScrollView(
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
                                  l10n.map_search_no_results,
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
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.2,
                              ),
                            ),
                            itemBuilder: (context, index) => _buildResultTile(
                              context,
                              _filteredPois[index],
                              l10n: l10n,
                              scheme: scheme,
                              textTheme: textTheme,
                              selectedCampusIndex: selectedCampusIndex,
                              currentCampusColor: currentCampusColor,
                            ),
                          ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
