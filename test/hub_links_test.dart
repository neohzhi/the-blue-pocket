import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/shortcuts/portal_url_policy.dart';

void main() {
  final all = [...kAcademicLinks, ...kEmergencyLinks];

  test('link ids are unique and launcher-safe', () {
    // Launchers store these ids inside pinned shortcuts: never rename or reuse one.
    final ids = all.map((l) => l.id).toList();
    expect(ids.toSet().length, ids.length, reason: 'duplicate link id');

    final safe = RegExp(r'^[a-z0-9_]{1,40}$');
    for (final id in ids) {
      expect(safe.hasMatch(id), isTrue, reason: '"$id" is not [a-z0-9_]{1,40}');
    }
  });

  test('every academic link can be pinned', () {
    // If this fails you added a non-UniMAP academic link. Pinning it also needs
    // PortalUrlPolicy.kt and portal_url_policy.dart widened on purpose.
    for (final link in kAcademicLinks) {
      expect(isPinnablePortalUrl(link.url), isTrue, reason: link.url);
    }
    expect(kPinnablePortalLinks.length, kAcademicLinks.length);
  });

  test('emergency and social links are never pinnable', () {
    for (final link in kEmergencyLinks) {
      expect(isPinnablePortalUrl(link.url), isFalse, reason: link.url);
    }
    for (final link in kSocialLinks) {
      expect(isPinnablePortalUrl(link.url), isFalse, reason: link.url);
    }
  });

  test('URL policy accepts only https on the UniMAP domain', () {
    for (final url in [
      'https://urlearn.unimap.edu.my/',
      'https://UNIMAP.edu.my',
      'https://urlearn.unimap.edu.my:443/',
    ]) {
      expect(isPinnablePortalUrl(url), isTrue, reason: url);
    }

    for (final url in [
      '',
      'not a url',
      'tel:999',
      'javascript:alert(1)',
      'http://urlearn.unimap.edu.my/',
      'https://evil.example/',
      'https://unimap.edu.my.evil.example/',
      'https://notunimap.edu.my/',
      'https://unimap.edu.my@evil.example/',
      'https://@unimap.edu.my/',
      'https://evil.com%2f.unimap.edu.my/',
      'https://.unimap.edu.my/',
      'https://a..unimap.edu.my/',
      'https://urlearn.unimap.edu.my:8443/',
      'https://urlearn.unimap.edu.my/has space',
      'https://urlearn.unimap.edu.my/?q=[bad]',
      'https://${'a' * 2048}.unimap.edu.my/',
    ]) {
      expect(isPinnablePortalUrl(url), isFalse, reason: url);
    }
  });
  test(
    'the iOS Quick Links widget lists the same portals, in the same order',
    () {
      // The Swift widget can't read Dart, so it keeps its own copy of the list. This
      // fails when the two drift apart; update ios/BusWidget/BusWidgetBundle.swift.
      final swift = File('ios/BusWidget/BusWidgetBundle.swift')
          .readAsStringSync();
      final rows = RegExp(r'\("([a-z_]+)",\s*"[A-Za-z.]+",\s*"(https://[^"]+)"')
          .allMatches(swift)
          .map((m) => (m.group(1)!, m.group(2)!))
          .toList();

      expect(rows, [for (final l in kAcademicLinks) (l.id, l.url)]);
    },
  );

  test('the iOS widget hides the same portals as the Hub by default', () {
    final swift = File('ios/BusWidget/BusWidgetBundle.swift')
        .readAsStringSync();
    final match = RegExp(r'defaultHiddenIds:\s*Set<String>\s*=\s*\[([^\]]*)\]')
        .firstMatch(swift);
    expect(
      match,
      isNotNull,
      reason: 'defaultHiddenIds not found in the Swift widget',
    );

    final swiftIds = RegExp(r'"([a-z0-9_]+)"')
        .allMatches(match!.group(1)!)
        .map((m) => m.group(1)!)
        .toSet();
    expect(swiftIds, {
      for (final l in kAcademicLinks)
        if (l.defaultHidden) l.id,
    });
  });

  test(
    'the iOS widget titles match the app translations in every language',
    () {
      // Same idea as the URL check above: the Swift list keeps its own copy of the
      // titles (en, ms, zh, zh_Hant, ta, in that order), so a rename in an .arb file
      // must be mirrored in ios/BusWidget/BusWidgetBundle.swift.
      const locales = ['en', 'ms', 'zh', 'zh_Hant', 'ta'];
      final arb = {
        for (final l in locales)
          l: jsonDecode(
            File('assets/l10n/app_$l.arb').readAsStringSync(),
          ) as Map<String, dynamic>,
      };

      final swift = File('ios/BusWidget/BusWidgetBundle.swift')
          .readAsStringSync();
      final row = RegExp(
        r'\("([a-z_]+)",\s*"[A-Za-z.]+",\s*"https://[^"]+",\s*'
        r'"([^"]*)",\s*"([^"]*)",\s*"([^"]*)",\s*"([^"]*)",\s*"([^"]*)"\)',
      );
      final rows = row.allMatches(swift).toList();
      expect(rows.length, kAcademicLinks.length);

      for (final m in rows) {
        final id = m.group(1)!;
        for (var i = 0; i < locales.length; i++) {
          expect(
            m.group(i + 2),
            arb[locales[i]]!['hub_link_${id}_title'],
            reason: '$id title (${locales[i]}) differs from its .arb file',
          );
        }
      }
    },
  );

  test('the iOS widget reads the keys the app publishes under', () {
    // Both sides name the shared-storage keys separately; a typo on either side
    // would silently drop the app-language titles. Update both together.
    final dart = File(
      'lib/features/widgets_shortcuts/services/quick_links_widget_service.dart',
    ).readAsStringSync();
    final swift = File('ios/BusWidget/BusWidgetBundle.swift')
        .readAsStringSync();

    String dartKey(String name) =>
        RegExp("static const String $name = '([a-z_]+)';")
            .firstMatch(dart)!
            .group(1)!;
    String swiftKey(String name) =>
        RegExp('static let $name = "([a-z_]+)"').firstMatch(swift)!.group(1)!;

    expect(swiftKey('layoutKey'), dartKey('_layoutKey'));
    expect(swiftKey('titlesKey'), dartKey('_titlesKey'));
    expect(swiftKey('nameKey'), dartKey('_nameKey'));
  });
}
