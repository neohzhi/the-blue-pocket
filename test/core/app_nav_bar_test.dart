import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/app_theme.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/app_nav_bar.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

import '../support/harness.dart';

List<AppNavItem> _items(AppLanguage language) {
  final l10n = language.l10n;

  return [
    AppNavItem(
      icon: Icons.map_outlined,
      selectedIcon: Icons.map,
      label: l10n.nav_map,
    ),
    AppNavItem(
      icon: Icons.directions_bus_outlined,
      selectedIcon: Icons.directions_bus,
      label: l10n.nav_transit,
    ),
    AppNavItem(
      icon: Icons.school_outlined,
      selectedIcon: Icons.school,
      label: l10n.nav_hub,
    ),
    AppNavItem(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      label: l10n.nav_settings,
    ),
  ];
}

Widget _bar(
  AppLanguage language, {
  int currentIndex = 0,
  ValueChanged<int>? onSelected,
  bool blurBackdrop = true,
  Widget? body,
}) {
  return Scaffold(
    body: body,
    bottomNavigationBar: AppNavBar(
      items: _items(language),
      currentIndex: currentIndex,
      blurBackdrop: blurBackdrop,
      onSelected: onSelected ?? (_) {},
    ),
  );
}

Future<void> _pumpThemedBar(
  WidgetTester tester, {
  required List<AppNavItem> items,
  int currentIndex = 0,
  ValueChanged<int>? onSelected,
  bool blurBackdrop = true,
  ThemeData? theme,
  Size size = const Size(360, 780),
  double textScale = 1.0,
  bool boldText = false,
  TextDirection textDirection = TextDirection.ltr,
  EdgeInsets padding = EdgeInsets.zero,
  EdgeInsets? viewPadding,
  EdgeInsets viewInsets = EdgeInsets.zero,
  Widget? body,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final effectiveTheme =
      theme ??
      buildAppTheme(
        brightness: Brightness.light,
        primary: UniMapColors.primaryBlue,
        secondary: UniMapColors.accentGoldMuted,
        surface: UniMapColors.surfaceLight,
      );

  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
        boldText: boldText,
        padding: padding,
        viewPadding: viewPadding ?? padding,
        viewInsets: viewInsets,
      ),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: effectiveTheme,
        builder: (context, child) =>
            Directionality(textDirection: textDirection, child: child!),
        home: ColoredBox(
          color: effectiveTheme.colorScheme.surface,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: body ?? const SizedBox.expand(),
            bottomNavigationBar: AppNavBar(
              items: items,
              currentIndex: currentIndex,
              blurBackdrop: blurBackdrop,
              onSelected: onSelected ?? (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _expectCleanSingleLineAndBounds(
  WidgetTester tester,
  List<AppNavItem> items,
) {
  expect(tester.takeException(), isNull);

  final barFinder = find.byType(NavigationBar);
  expect(barFinder, findsOneWidget);
  final barWidget = tester.widget<NavigationBar>(barFinder);
  expect(
    barWidget.labelBehavior,
    NavigationDestinationLabelBehavior.alwaysShow,
  );
  final barRect = tester.getRect(barFinder);

  final destFinder = find.byType(NavigationDestination);
  expect(destFinder, findsNWidgets(items.length));

  for (var i = 0; i < items.length; i++) {
    final item = items[i];
    final singleDestFinder = destFinder.at(i);
    final destRect = tester.getRect(singleDestFinder);

    // Minimum 48x48 logical px tap target.
    expect(
      destRect.width,
      greaterThanOrEqualTo(48.0),
      reason: 'Tab "${item.label}" width ${destRect.width} < 48dp',
    );
    expect(
      destRect.height,
      greaterThanOrEqualTo(48.0),
      reason: 'Tab "${item.label}" height ${destRect.height} < 48dp',
    );

    // Full-label tooltip preserved.
    final destWidget = tester.widget<NavigationDestination>(singleDestFinder);
    expect(destWidget.tooltip, item.tooltip ?? item.label);

    // Label stays visible on strictly one ellipsized line inside bounds.
    final textFinder = find.descendant(
      of: singleDestFinder,
      matching: find.text(item.label),
    );
    expect(textFinder, findsOneWidget);

    final renderParagraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: textFinder, matching: find.byType(RichText)),
    );
    expect(renderParagraph.maxLines, 1);
    expect(renderParagraph.overflow, TextOverflow.ellipsis);
    expect(renderParagraph.softWrap, isFalse);

    final labelRect = tester.getRect(textFinder);
    expect(
      labelRect.top,
      greaterThanOrEqualTo(barRect.top - 0.5),
      reason: 'Label "${item.label}" clipped above NavigationBar',
    );
    expect(
      labelRect.bottom,
      lessThanOrEqualTo(barRect.bottom + 0.5),
      reason: 'Label "${item.label}" clipped below NavigationBar',
    );
    expect(
      labelRect.left,
      greaterThanOrEqualTo(destRect.left - 0.5),
      reason: 'Label "${item.label}" overflowed left of destination',
    );
    expect(
      labelRect.right,
      lessThanOrEqualTo(destRect.right + 0.5),
      reason: 'Label "${item.label}" overflowed right of destination',
    );

    final iconFinder = find.descendant(
      of: singleDestFinder,
      matching: find.byType(Icon),
    );
    expect(iconFinder, findsOneWidget);
    final iconRect = tester.getRect(iconFinder);
    expect(iconRect.top, greaterThanOrEqualTo(barRect.top - 0.5));
    expect(iconRect.bottom, lessThanOrEqualTo(barRect.bottom + 0.5));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('all locales keep labels visible without overflow', () {
    for (final language in AppLanguage.values) {
      for (final width in const [320.0, 360.0]) {
        for (final scale in const [1.0, 1.5, 2.0]) {
          testWidgets('${language.name} at ${width.toInt()}dp and ${scale}x', (
            tester,
          ) async {
            final items = _items(language);
            await pumpApp(
              tester,
              _bar(language),
              language: language,
              textScale: scale,
              size: Size(width, 640),
            );

            _expectCleanSingleLineAndBounds(tester, items);
          });
        }
      }
    }
  });

  group('computeLabelScaleCap', () {
    // flutter_test draws every Ahem glyph as a square of fontSize * scale.
    const style = TextStyle(
      fontFamily: 'Ahem',
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
    );
    const labels = ['Map', 'Settings'];

    Future<double> capFor(
      WidgetTester tester, {
      required double maxLabelWidth,
      double userScale = 2.0,
    }) async {
      late double result;

      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(userScale)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (context) {
                result = AppNavBar.computeLabelScaleCap(
                  context: context,
                  labels: labels,
                  maxLabelWidth: maxLabelWidth,
                  style: style,
                );
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      return result;
    }

    testWidgets('uses the full 1.3x cap when width permits', (tester) async {
      // "Settings" = 8 * 11.5 * 1.3 = 119.6 -> fits in 130dp.
      expect(await capFor(tester, maxLabelWidth: 130), AppNavBar.maxLabelScale);
    });

    testWidgets('steps down smoothly between 1.0x and 1.3x', (tester) async {
      // 8 * 11.5 * 1.0 = 92dp, 8 * 11.5 * 1.3 = 119.6dp -> fits in 108dp.
      final cap = await capFor(tester, maxLabelWidth: 108);
      expect(cap, greaterThan(AppNavBar.minLabelScale));
      expect(cap, lessThan(AppNavBar.maxLabelScale));
    });

    testWidgets('clamps at 1.0x floor when even normal size overflows', (
      tester,
    ) async {
      // 8 * 11.5 = 92dp > 60dp -> stays at 1.0x (never hides labels).
      expect(await capFor(tester, maxLabelWidth: 60), AppNavBar.minLabelScale);
    });
  });

  testWidgets('does not disable text scaling globally outside nav bar', (
    tester,
  ) async {
    late TextScaler bodyScaler;
    late TextScaler navLabelScaler;
    final items = _items(AppLanguage.en);

    await pumpApp(
      tester,
      _bar(
        AppLanguage.en,
        body: Builder(
          builder: (context) {
            bodyScaler = MediaQuery.textScalerOf(context);
            return const Text('Body content');
          },
        ),
      ),
      textScale: 2.0,
      size: const Size(320, 640),
    );

    navLabelScaler = MediaQuery.textScalerOf(
      tester.element(find.text(items.first.label)),
    );

    expect(bodyScaler.scale(16), 32.0);
    expect(navLabelScaler.scale(10), lessThanOrEqualTo(13.001));
    _expectCleanSingleLineAndBounds(tester, items);
  });

  testWidgets('Tamil keeps visible ellipsized labels and intact semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      int? selected;
      final items = _items(AppLanguage.ta);

      await pumpApp(
        tester,
        _bar(AppLanguage.ta, onSelected: (i) => selected = i),
        language: AppLanguage.ta,
        textScale: 2.0,
        size: const Size(320, 640),
      );

      _expectCleanSingleLineAndBounds(tester, items);

      final destinations = find.byType(NavigationDestination);
      final materialL10n = MaterialLocalizations.of(
        tester.element(destinations.first),
      );
      for (var i = 0; i < items.length; i++) {
        final node = tester.getSemantics(destinations.at(i));
        final expectedTab = materialL10n.tabLabel(
          tabIndex: i + 1,
          tabCount: items.length,
        );
        expect(node.label, '${items[i].label}\n$expectedTab');
      }

      await tester.tap(destinations.at(3));
      await tester.pump();
      expect(selected, 3);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('extra-long labels at 320dp, 2.0x, bold text keep semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      int? selected;
      const longItems = [
        AppNavItem(
          icon: Icons.map_outlined,
          selectedIcon: Icons.map,
          label: 'Interactive Campus Map',
        ),
        AppNavItem(
          icon: Icons.directions_bus_outlined,
          selectedIcon: Icons.directions_bus,
          label: 'University Bus Transit',
        ),
        AppNavItem(
          icon: Icons.school_outlined,
          selectedIcon: Icons.school,
          label: 'Student Services Hub',
        ),
        AppNavItem(
          icon: Icons.settings_outlined,
          selectedIcon: Icons.settings,
          label: 'Application Settings',
        ),
      ];

      await _pumpThemedBar(
        tester,
        items: longItems,
        size: const Size(320, 640),
        textScale: 2.0,
        boldText: true,
        onSelected: (i) => selected = i,
      );

      _expectCleanSingleLineAndBounds(tester, longItems);

      final destinations = find.byType(NavigationDestination);
      for (var i = 0; i < longItems.length; i++) {
        final node = tester.getSemantics(destinations.at(i));
        expect(node.label, '${longItems[i].label}\nTab ${i + 1} of 4');
      }

      await tester.tap(destinations.at(2));
      await tester.pump();
      expect(selected, 2);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('handles RTL, bold text, and bottom SafeArea inset cleanly', (
    tester,
  ) async {
    int? selected;
    final items = _items(AppLanguage.en);

    await _pumpThemedBar(
      tester,
      items: items,
      size: const Size(360, 780),
      textScale: 2.0,
      boldText: true,
      textDirection: TextDirection.rtl,
      padding: const EdgeInsets.only(top: 44, bottom: 34),
      onSelected: (i) => selected = i,
    );

    _expectCleanSingleLineAndBounds(tester, items);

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

  testWidgets('maintains bottom viewPadding when keyboard consumes padding', (
    tester,
  ) async {
    final items = _items(AppLanguage.en);

    await _pumpThemedBar(
      tester,
      items: items,
      size: const Size(360, 780),
      textScale: 1.5,
      padding: const EdgeInsets.only(top: 44, bottom: 0),
      viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
      viewInsets: const EdgeInsets.only(bottom: 280),
    );

    _expectCleanSingleLineAndBounds(tester, items);

    final barRect = tester.getRect(find.byType(AppNavBar));
    final firstRect = tester.getRect(find.byType(NavigationDestination).first);
    expect(barRect.bottom - firstRect.bottom, greaterThanOrEqualTo(34));
  });

  testWidgets('expands height smoothly when label line height requires room', (
    tester,
  ) async {
    final items = _items(AppLanguage.zh);
    final baseTheme = buildAppTheme(
      brightness: Brightness.light,
      primary: UniMapColors.primaryBlue,
      secondary: UniMapColors.accentGoldMuted,
      surface: UniMapColors.surfaceLight,
    );
    final tallLabelTheme = baseTheme.copyWith(
      navigationBarTheme: baseTheme.navigationBarTheme.copyWith(
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 20, height: 1.8, fontWeight: FontWeight.w700),
        ),
      ),
    );

    await _pumpThemedBar(
      tester,
      items: items,
      size: const Size(412, 800),
      textScale: 1.5,
      theme: tallLabelTheme,
    );

    _expectCleanSingleLineAndBounds(tester, items);
    final barHeight = tester.getRect(find.byType(NavigationBar)).height;
    expect(barHeight, greaterThan(AppNavBar.baseHeight));
  });

  for (final themeEntry in {
    'light': buildAppTheme(
      brightness: Brightness.light,
      primary: UniMapColors.primaryBlue,
      secondary: UniMapColors.accentGoldMuted,
      surface: UniMapColors.surfaceLight,
    ),
    'dark': buildAppTheme(
      brightness: Brightness.dark,
      primary: UniMapColors.primaryBlueLight,
      secondary: UniMapColors.accentGold,
      surface: UniMapColors.surfaceDark,
    ),
  }.entries) {
    for (final blurBackdrop in const [true, false]) {
      testWidgets(
        '${themeEntry.key} theme (blurBackdrop: $blurBackdrop) meets a11y guidelines at 320dp',
        (tester) async {
          final handle = tester.ensureSemantics();
          try {
            final items = _items(AppLanguage.en);
            await _pumpThemedBar(
              tester,
              items: items,
              size: const Size(320, 640),
              textScale: 1.5,
              blurBackdrop: blurBackdrop,
              theme: themeEntry.value,
            );

            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          } finally {
            handle.dispose();
          }
        },
      );
    }

    for (final language in const [AppLanguage.ms, AppLanguage.ta]) {
      testWidgets(
        '${themeEntry.key} theme ${language.name} meets a11y guidelines at 320dp and 2.0x',
        (tester) async {
          final handle = tester.ensureSemantics();
          try {
            final items = _items(language);
            await _pumpThemedBar(
              tester,
              items: items,
              size: const Size(320, 640),
              textScale: 2.0,
              theme: themeEntry.value,
            );

            _expectCleanSingleLineAndBounds(tester, items);
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          } finally {
            handle.dispose();
          }
        },
      );
    }
  }
}
