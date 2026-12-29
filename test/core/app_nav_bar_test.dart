import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/core/widgets/app_nav_bar.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../support/harness.dart';

List<AppNavItem> _items(AppLanguage language) {
  String t(String key) => appTranslations[language]![key]!;

  return [
    AppNavItem(
      icon: Icons.map_outlined,
      selectedIcon: Icons.map,
      label: t('nav_map'),
    ),
    AppNavItem(
      icon: Icons.directions_bus_outlined,
      selectedIcon: Icons.directions_bus,
      label: t('nav_transit'),
    ),
    AppNavItem(
      icon: Icons.school_outlined,
      selectedIcon: Icons.school,
      label: t('nav_hub'),
    ),
    AppNavItem(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      label: t('nav_settings'),
    ),
  ];
}

Widget _bar(AppLanguage language, {ValueChanged<int>? onSelected}) {
  return Scaffold(
    bottomNavigationBar: AppNavBar(
      items: _items(language),
      currentIndex: 0,
      onSelected: onSelected ?? (_) {},
    ),
  );
}

NavigationDestinationLabelBehavior _labelBehavior(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).labelBehavior!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ensureTranslationsLoaded);

  group('lays out without overflow', () {
    for (final language in AppLanguage.values) {
      for (final scale in kTextScales) {
        testWidgets('${language.name} at ${scale}x on a small phone', (
          tester,
        ) async {
          await pumpApp(
            tester,
            _bar(language),
            language: language,
            textScale: scale,
          );

          expect(tester.takeException(), isNull);
          expect(find.byType(NavigationBar), findsOneWidget);
        });
      }
    }
  });

  group('label scale cap', () {
    // flutter_test draws every glyph as a square of the font size, so these
    // widths are exact: "Settings" is 8 glyphs of 11.5 at the label scale, plus
    // 12 of side padding, giving 132 / 118 / 104 at caps 1.3 / 1.15 / 1.0.
    const labels = ['Map', 'Settings'];

    Future<double?> capFor(WidgetTester tester, double tabWidth) async {
      double? result;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: DefaultTextStyle(
              style: const TextStyle(fontFamily: 'Ahem'),
              child: Builder(
                builder: (context) {
                  result = AppNavBar.labelScaleCap(context, labels, tabWidth);
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );

      return result;
    }

    testWidgets('uses the full cap when there is room', (tester) async {
      expect(await capFor(tester, 140), AppNavBar.maxLabelScale);
    });

    testWidgets('steps down before giving up', (tester) async {
      // "Settings" is 8 glyphs * 11.5 + 6 padding = 98 at 1.0x, 125.6 at 1.3x.
      final cap = await capFor(tester, 115);
      expect(cap, isNotNull);
      expect(cap!, greaterThanOrEqualTo(1.0));
      expect(cap, lessThan(AppNavBar.maxLabelScale));
    });

    testWidgets('is null when even normal size does not fit', (tester) async {
      expect(await capFor(tester, 90), isNull);
    });
  });

  testWidgets('wide screen keeps visible labels at 200% text', (tester) async {
    await pumpApp(
      tester,
      _bar(AppLanguage.en),
      textScale: 2.0,
      size: const Size(1200, 800),
    );

    expect(
      _labelBehavior(tester),
      NavigationDestinationLabelBehavior.alwaysShow,
    );
    expect(find.text('Campus Map'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('goes icon-only when labels cannot fit, keeping names', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      // 320 wide gives each tab ~70; "Student Hub" never fits that.
      await pumpApp(tester, _bar(AppLanguage.en), textScale: 2.0);

      expect(
        _labelBehavior(tester),
        NavigationDestinationLabelBehavior.alwaysHide,
      );

      final labels = ['Campus Map', 'Transit', 'Student Hub', 'Settings'];
      final destinations = find.byType(NavigationDestination);
      expect(destinations, findsNWidgets(labels.length));

      for (var i = 0; i < labels.length; i++) {
        final label = labels[i];
        expect(
          find.byWidgetPredicate(
            (w) => w is NavigationDestination && w.tooltip == label,
          ),
          findsOneWidget,
        );

        // NavigationBar already retains label semantics via FadeTransition;
        // verify the accessible name is present once and not duplicated.
        final node = tester.getSemantics(destinations.at(i));
        expect(node.label, '$label\nTab ${i + 1} of 4');

        // Minimum 48x48dp touch target preserved in icon-only mode.
        final rect = tester.getRect(destinations.at(i));
        expect(rect.width, greaterThanOrEqualTo(48));
        expect(rect.height, greaterThanOrEqualTo(48));
      }
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('handles RTL, bold text, and bottom SafeArea inset cleanly', (
    tester,
  ) async {
    int? selected;
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 780),
          textScaler: TextScaler.linear(2.0),
          boldText: true,
          padding: EdgeInsets.only(top: 44, bottom: 34),
          viewPadding: EdgeInsets.only(top: 44, bottom: 34),
        ),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
          home: Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: AppNavBar(
              items: _items(AppLanguage.en),
              currentIndex: 0,
              onSelected: (i) => selected = i,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    final barRect = tester.getRect(find.byType(AppNavBar));
    final destinations = find.byType(NavigationDestination);
    final firstRect = tester.getRect(destinations.at(0));
    final lastRect = tester.getRect(destinations.at(3));

    // RTL places the first destination on the right and the last on the left.
    expect(firstRect.left, greaterThan(lastRect.left));
    // Bottom gesture-bar inset (34dp) plus floating margin keeps tabs clear.
    expect(barRect.bottom - firstRect.bottom, greaterThanOrEqualTo(34));
    // Top status-bar padding (44dp) must not be added inside the bottom bar.
    expect(firstRect.top - barRect.top, lessThan(20));

    await tester.tap(destinations.at(2));
    await tester.pump();
    expect(selected, 2);
  });

  testWidgets('every tab stays tappable in icon-only mode', (tester) async {
    int? selected;

    await pumpApp(
      tester,
      _bar(AppLanguage.en, onSelected: (i) => selected = i),
      textScale: 2.0,
    );

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();

    expect(selected, 3);
  });
}
