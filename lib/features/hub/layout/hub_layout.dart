import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';

/// Storage format version. Anything else is ignored and the default layout is used.
const int kHubLayoutVersion = 1;

/// The user's choice of which academic portals the Student Hub shows, and in what
/// order. Pure data: no Flutter widgets, no storage, so it is easy to test.
///
/// It stores only what the user changed. Links the user never ordered keep their
/// default position at the end, so a link added by an app update appears without
/// any migration, and a link removed by one is dropped silently.
@immutable
class HubLayout {
  /// Link ids in the user's order. May be partial or contain stale ids.
  final List<String> order;

  /// Ids of links that are shown by default which the user switched off.
  final Set<String> hidden;

  /// Ids of links that are hidden by default ([PortalLink.defaultHidden]) which
  /// the user switched on.
  final Set<String> shown;

  const HubLayout({
    this.order = const [],
    this.hidden = const {},
    this.shown = const {},
  });

  bool get isDefault => order.isEmpty && hidden.isEmpty && shown.isEmpty;

  /// Whether [link] is currently off in the Hub, taking its default into account.
  bool isHidden(PortalLink link) =>
      link.defaultHidden ? !shown.contains(link.id) : hidden.contains(link.id);

  /// Every link in [all], user order first, then any the user never placed.
  List<PortalLink> ordered(List<PortalLink> all) {
    final byId = {for (final l in all) l.id: l};
    final seen = <String>{};
    return [
      for (final id in order)
        if (byId[id] != null && seen.add(id)) byId[id]!,
      for (final l in all)
        if (seen.add(l.id)) l,
    ];
  }

  /// What the Hub shows. Never empty: if the stored data hides everything (which the
  /// UI never allows, so only a corrupted store could), the links that are shown by
  /// default are used instead.
  List<PortalLink> visible(List<PortalLink> all) {
    final shownLinks = [
      for (final l in ordered(all))
        if (!isHidden(l)) l,
    ];
    if (shownLinks.isNotEmpty) return shownLinks;
    final defaults = [
      for (final l in ordered(all))
        if (!l.defaultHidden) l,
    ];
    return defaults.isEmpty ? ordered(all) : defaults;
  }

  /// Moves [id] to [newIndex] within the full ordered list.
  HubLayout moved(List<PortalLink> all, String id, int newIndex) {
    final ids = [for (final l in ordered(all)) l.id];
    final from = ids.indexOf(id);
    if (from < 0) return this;
    final to = newIndex.clamp(0, ids.length - 1);
    if (to == from) return this;
    ids
      ..removeAt(from)
      ..insert(to, id);
    final defaultIds = [for (final l in all) l.id];
    final isDefaultOrder =
        ids.length == defaultIds.length &&
        [for (var i = 0; i < ids.length; i++) ids[i] == defaultIds[i]]
            .every((match) => match);
    return HubLayout(
      order: isDefaultOrder ? const [] : ids,
      hidden: hidden,
      shown: shown,
    );
  }

  /// Shows or hides [id]. Hiding the last visible link is refused (returns this).
  HubLayout withVisible(List<PortalLink> all, String id, bool visible) {
    final index = all.indexWhere((l) => l.id == id);
    if (index < 0) return this;
    final link = all[index];

    final nextHidden = {...hidden};
    final nextShown = {...shown};
    if (visible) {
      if (link.defaultHidden) {
        nextShown.add(id);
      } else {
        nextHidden.remove(id);
      }
    } else {
      final stillShown = [
        for (final l in all)
          if (l.id != id && !isHidden(l)) l,
      ];
      if (stillShown.isEmpty) return this;
      if (link.defaultHidden) {
        nextShown.remove(id);
      } else {
        nextHidden.add(id);
      }
    }
    return HubLayout(order: order, hidden: nextHidden, shown: nextShown);
  }

  String toJson() => jsonEncode({
    'v': kHubLayoutVersion,
    'order': order,
    'hidden': hidden.toList()..sort(),
    'shown': shown.toList()..sort(),
  });

  /// Tolerant reader: anything unexpected yields the default layout rather than an
  /// exception, so bad stored data can never stop the Hub from showing.
  factory HubLayout.fromJson(String? source) {
    if (source == null || source.isEmpty) return const HubLayout();
    try {
      final data = jsonDecode(source);
      if (data is! Map || data['v'] != kHubLayoutVersion) {
        return const HubLayout();
      }
      List<String> strings(Object? value) =>
          value is List ? value.whereType<String>().toList() : const [];
      return HubLayout(
        order: strings(data['order']),
        hidden: strings(data['hidden']).toSet(),
        shown: strings(data['shown']).toSet(),
      );
    } on FormatException {
      return const HubLayout();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is HubLayout &&
      listEquals(order, other.order) &&
      setEquals(hidden, other.hidden) &&
      setEquals(shown, other.shown);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(order),
    Object.hashAllUnordered(hidden),
    Object.hashAllUnordered(shown),
  );
}
