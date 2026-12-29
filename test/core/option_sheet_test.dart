import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/theme/app_theme.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/features/settings/widgets/language_selector.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

import '../support/harness.dart';

const _days = [
  SheetOption(value: 1, label: 'Monday'),
  SheetOption(value: 2, label: 'Tuesday'),
  SheetOption(value: 3, label: 'Wednesday'),
];

/// Pumps a button that opens the sheet and hands whatever it resolves to to
/// [onResult].
Future<void> _pumpLauncher(
  WidgetTester tester, {
  required void Function(int?) onResult,
  List<SheetOption<int>> options = _days,
  double textScale = 1.0,
}) => pumpApp(
  tester,
  Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () async => onResult(
            await showOptionSheet<int>(
              context,
              title: 'Day',
              selected: 2,
              options: options,
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  ),
  textScale: textScale,
);

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  group('showOptionSheet', () {
    testWidgets('lists every option and returns the one tapped', (
      tester,
    ) async {
      int? result;
      await _pumpLauncher(tester, onResult: (v) => result = v);
      await _open(tester);

      for (final label in ['Day', 'Monday', 'Tuesday', 'Wednesday']) {
        expect(find.text(label), findsOneWidget);
      }

      await tester.tap(find.text('Wednesday'));
      await tester.pumpAndSettle();

      expect(result, 3);
      expect(find.text('Wednesday'), findsNothing, reason: 'sheet closed');
    });

    testWidgets('dismissing without choosing resolves to null', (tester) async {
      var finished = false;
      int? result = 99;
      await _pumpLauncher(
        tester,
        onResult: (v) {
          finished = true;
          result = v;
        },
      );
      await _open(tester);

      // Tap the scrim, well clear of the bottom-aligned sheet.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(finished, isTrue);
      expect(result, isNull);
    });

    testWidgets('screen readers get a radio group with the current choice', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpLauncher(tester, onResult: (_) {});
      await _open(tester);

      expect(
        tester.getSemantics(find.bySemanticsLabel('Tuesday')),
        isSemantics(
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Monday')),
        isSemantics(
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('a subtitle is read together with its label', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpLauncher(
        tester,
        onResult: (_) {},
        options: const [
          SheetOption(value: 1, label: 'Malay', subtitle: 'Bahasa Melayu'),
        ],
      );
      await _open(tester);

      expect(find.text('Bahasa Melayu'), findsOneWidget);
      expect(find.bySemanticsLabel('Malay, Bahasa Melayu'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('stays usable at 200% text on a small phone', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpLauncher(tester, onResult: (_) {}, textScale: 2.0);
      await _open(tester);

      expect(tester.takeException(), isNull, reason: 'no overflow');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  testWidgets('the language picker is built on the shared sheet', (
    tester,
  ) async {
    LanguageChoice? result;
    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async => result = await showLanguagePickerSheet(
                context,
                l10n: AppLanguage.en.l10n,
                selectedOverride: AppLanguage.en,
                resolvedLanguage: AppLanguage.en,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await _open(tester);

    final systemLabel = AppLanguage.en.l10n.settings_language_system;
    expect(find.text(systemLabel), findsOneWidget);
    final sheetScrollable = find.byType(Scrollable).last;
    Finder tileFor(String label) =>
        find.byWidgetPredicate((w) => w is OptionTile && w.label == label);

    for (final language in AppLanguage.values) {
      await tester.scrollUntilVisible(
        tileFor(language.label),
        100,
        scrollable: sheetScrollable,
      );
      expect(tileFor(language.label), findsOneWidget);
    }

    await tester.scrollUntilVisible(
      tileFor(AppLanguage.ms.label),
      -100,
      scrollable: sheetScrollable,
    );
    await tester.tap(tileFor(AppLanguage.ms.label));
    await tester.pumpAndSettle();

    expect(result, const LanguageChoice.explicit(AppLanguage.ms));

    await _open(tester);
    await tester.tap(tileFor(systemLabel));
    await tester.pumpAndSettle();

    expect(result, const LanguageChoice.systemDefault());
  });

  // Text colours of the sheet, against what they sit on, in both themes.
  // Selected rows are tinted with 15% of the primary colour.
  for (final (name, theme, bases) in [
    (
      'light',
      buildAppTheme(
        brightness: Brightness.light,
        primary: UniMapColors.primaryBlue,
        secondary: UniMapColors.accentGoldMuted,
        surface: UniMapColors.surfaceLight,
      ),
      [UniMapColors.surfaceLight, Colors.white],
    ),
    (
      'dark',
      buildAppTheme(
        brightness: Brightness.dark,
        primary: UniMapColors.primaryBlueLight,
        secondary: UniMapColors.accentGold,
        surface: UniMapColors.surfaceDark,
      ),
      [UniMapColors.surfaceDark, UniMapColors.surfaceDarkCard],
    ),
  ]) {
    test('sheet colours are readable in the $name theme', () {
      final scheme = theme.colorScheme;
      for (final base in bases) {
        final selectedFill = Color.alphaBlend(
          scheme.primary.withValues(alpha: 0.15),
          base,
        );
        expect(
          contrastRatio(scheme.onSurfaceVariant, base),
          greaterThanOrEqualTo(4.5),
          reason: 'heading on $base',
        );
        expect(
          contrastRatio(scheme.primaryText, base),
          greaterThanOrEqualTo(4.5),
          reason: 'group header on $base',
        );
        expect(
          contrastRatio(scheme.primaryText, selectedFill),
          greaterThanOrEqualTo(4.5),
          reason: 'selected label on $selectedFill',
        );
        expect(
          contrastRatio(scheme.onSurface, base),
          greaterThanOrEqualTo(4.5),
          reason: 'unselected label on $base',
        );
        expect(
          contrastRatio(scheme.primary, selectedFill),
          greaterThanOrEqualTo(3.0),
          reason: 'check icon (non-text, 3:1) on $selectedFill',
        );
      }
    });
  }
}
