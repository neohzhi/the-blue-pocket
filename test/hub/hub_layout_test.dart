import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/layout/hub_layout.dart';

List<String> ids(List<PortalLink> links) => [for (final l in links) l.id];

void main() {
  const all = kAcademicLinks;
  final defaultOrder = ids(all);
  // What a fresh install shows: everything except links hidden by default.
  final defaultVisible = ids([
    for (final l in all)
      if (!l.defaultHidden) l,
  ]);

  test('the default layout shows the default links in the default order', () {
    const layout = HubLayout();
    expect(layout.isDefault, isTrue);
    expect(ids(layout.ordered(all)), defaultOrder);
    expect(ids(layout.visible(all)), defaultVisible);
  });

  test('links hidden by default stay out of the Hub until switched on', () {
    final hiddenByDefault = [
      for (final l in all)
        if (l.defaultHidden) l.id,
    ];
    expect(hiddenByDefault, isNotEmpty);
    final id = hiddenByDefault.first;

    const layout = HubLayout();
    expect(ids(layout.visible(all)), isNot(contains(id)));
    expect(ids(layout.ordered(all)), contains(id));

    final on = layout.withVisible(all, id, true);
    expect(ids(on.visible(all)), contains(id));
    expect(on.isDefault, isFalse);
    expect(HubLayout.fromJson(on.toJson()), on);

    // Switching it back off returns to the untouched default layout.
    expect(on.withVisible(all, id, false), layout);
  });

  test('moving a link reorders the full list', () {
    final layout = const HubLayout().moved(all, 'library', 0);
    expect(ids(layout.ordered(all)).first, 'library');
    expect(ids(layout.ordered(all)).length, all.length);

    final toEnd = layout.moved(all, 'library', 999);
    expect(ids(toEnd.ordered(all)).last, 'library');
  });

  test('moving to the same place, or an unknown link, changes nothing', () {
    const layout = HubLayout();
    expect(layout.moved(all, all.first.id, 0), layout);
    expect(layout.moved(all, 'nope', 0), layout);
  });

  test(
    'links added or removed by an app update merge in without migration',
    () {
      // "ghost" no longer exists; everything not listed keeps its default place after.
      const stored = HubLayout(order: ['library', 'ghost', 'osi']);
      final result = ids(stored.ordered(all));

      expect(result.take(2), ['library', 'osi']);
      expect(result, isNot(contains('ghost')));
      expect(result.toSet(), defaultOrder.toSet());
    },
  );

  test('a repeated id in storage is only used once', () {
    final result = ids(const HubLayout(order: ['osi', 'osi']).ordered(all));
    expect(result.where((id) => id == 'osi').length, 1);
  });

  test('hidden links drop out of the Hub but stay in the full list', () {
    final layout = const HubLayout().withVisible(all, 'osi', false);
    expect(ids(layout.visible(all)), isNot(contains('osi')));
    expect(ids(layout.ordered(all)), contains('osi'));
    expect(
      ids(layout.withVisible(all, 'osi', true).visible(all)),
      defaultVisible,
    );
  });

  test('the last visible link can never be hidden', () {
    var layout = const HubLayout();
    for (final link in all.skip(1)) {
      layout = layout.withVisible(all, link.id, false);
    }
    expect(ids(layout.visible(all)), [all.first.id]);
    expect(layout.withVisible(all, all.first.id, false), layout);
  });

  test('corrupt data that hides everything still shows everything', () {
    final layout = HubLayout(hidden: defaultOrder.toSet());
    expect(ids(layout.visible(all)), defaultVisible);
  });

  test('JSON round-trips', () {
    final layout = const HubLayout()
        .moved(all, 'library', 0)
        .withVisible(all, 'osi', false);
    expect(HubLayout.fromJson(layout.toJson()), layout);
  });

  test('unreadable or unknown-version data falls back to the default', () {
    for (final bad in [
      null,
      '',
      'not json',
      '[]',
      '{"v":2,"order":["osi"]}',
      '{"v":1,"order":"x","hidden":5}',
    ]) {
      expect(HubLayout.fromJson(bad).isDefault, isTrue, reason: '$bad');
    }
  });

  test('moving a link away and back normalizes order to default', () {
    final moved = const HubLayout().moved(all, all.first.id, 1);
    expect(moved.isDefault, isFalse);
    final back = moved.moved(all, all.first.id, 0);
    expect(back.order, isEmpty);
    expect(back.isDefault, isTrue);
  });
}
