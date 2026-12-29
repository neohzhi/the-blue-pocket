import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/core/theme/app_theme.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/core/widgets/pill_bar.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/widgets/class_tile.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

ThemeData _lightTheme() => buildAppTheme(
  brightness: Brightness.light,
  primary: UniMapColors.primaryBlue,
  secondary: UniMapColors.accentGoldMuted,
  surface: UniMapColors.surfaceLight,
);

ThemeData _darkTheme() => buildAppTheme(
  brightness: Brightness.dark,
  primary: UniMapColors.primaryBlueLight,
  secondary: UniMapColors.accentGold,
  surface: UniMapColors.surfaceDark,
);

Future<void> _expectA11yGuidelines(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  try {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  } finally {
    handle.dispose();
  }
}

void main() {
  for (final (name, theme) in [
    ('light', _lightTheme()),
    ('dark', _darkTheme()),
  ]) {
    testWidgets('PillBar meets a11y guidelines in $name theme', (tester) async {
      var selected = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            backgroundColor: theme.colorScheme.surface,
            body: Center(
              child: PillBar<int>(
                selected: selected,
                onSelected: (v) => selected = v,
                options: const [
                  PillOption(value: 1, label: 'Mon', tooltip: 'Monday'),
                  PillOption(value: 2, label: 'Tue', tooltip: 'Tuesday'),
                ],
              ),
            ),
          ),
        ),
      );

      await _expectA11yGuidelines(tester);
      expect(find.bySemanticsLabel('Monday'), findsOneWidget);
      await tester.tap(find.text('Tue'));
      expect(selected, 2);
    });

    testWidgets(
      'showGlassConfirmDialog meets a11y guidelines at 2x text scale ($name)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
              child: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: FilledButton(
                      onPressed: () => showGlassConfirmDialog(
                        context,
                        title: 'Reset timetable changes?',
                        body: 'This will restore the official schedule.',
                        confirmLabel: 'Reset',
                        cancelLabel: 'Cancel',
                        destructive: true,
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await _expectA11yGuidelines(tester);
      },
    );
  }

  testWidgets('ClassTile meets a11y guidelines', (tester) async {
    const entry = ClassEntry(
      key: '1',
      day: 1,
      start: 480,
      end: 590,
      code: 'EKT101',
      name: 'Circuit Theory',
      kind: ClassKind.lecture,
      room: 'DK1',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: _darkTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: kSupportedLocales,
        home: Scaffold(
          backgroundColor: UniMapColors.surfaceDark,
          body: Center(
            child: ClassTile(
              entry: entry,
              highlighted: true,
              notes: const ['In progress'],
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await _expectA11yGuidelines(tester);
  });
}
