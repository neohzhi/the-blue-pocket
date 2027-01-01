import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/theme/app_theme.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';

import '../support/harness.dart';

Color _compositeOver(Color foreground, Color background) =>
    Color.alphaBlend(foreground, background);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GlassCard over GlassBackdrop radial blobs contrast', () {
    for (final mode in ['light', 'dark']) {
      final isDark = mode == 'dark';
      final base = isDark
          ? UniMapColors.surfaceDark
          : UniMapColors.surfaceLight;
      final theme = buildAppTheme(
        brightness: isDark ? Brightness.dark : Brightness.light,
        primary: isDark
            ? UniMapColors.primaryBlueLight
            : UniMapColors.primaryBlue,
        secondary: isDark
            ? UniMapColors.accentGold
            : UniMapColors.accentGoldMuted,
        surface: base,
      );
      final scheme = theme.colorScheme;

      // Peak radial-blob tints from GlassBackdrop.
      final blobSurfaces = <String, Color>{
        'base': base,
        'blue blob peak': _compositeOver(
          UniMapColors.primaryBlue.withValues(alpha: isDark ? 0.28 : 0.14),
          base,
        ),
        'gold blob peak': _compositeOver(
          UniMapColors.accentGold.withValues(alpha: isDark ? 0.12 : 0.09),
          base,
        ),
        'navy blob peak': _compositeOver(
          UniMapColors.primaryNavy.withValues(alpha: isDark ? 0.20 : 0.08),
          base,
        ),
      };

      // GlassCard default fills: translucent (blur on) and opaque (blur off).
      final cardFills = <String, Color>{
        'translucent GlassCard': isDark
            ? UniMapColors.surfaceDarkCard.withValues(alpha: 0.65)
            : Colors.white.withValues(alpha: 0.78),
        'opaque GlassCard': isDark
            ? UniMapColors.surfaceDarkCard
            : Colors.white,
      };

      test('$mode mode meets WCAG AA over every blob peak', () {
        for (final blob in blobSurfaces.entries) {
          for (final card in cardFills.entries) {
            final effectiveBg = _compositeOver(card.value, blob.value);
            final label = '$mode ${card.key} over ${blob.key}';
            expect(
              contrastRatio(scheme.onSurface, effectiveBg),
              greaterThanOrEqualTo(4.5),
              reason: 'onSurface on $label',
            );
            expect(
              contrastRatio(scheme.onSurfaceVariant, effectiveBg),
              greaterThanOrEqualTo(4.5),
              reason: 'onSurfaceVariant on $label',
            );
            expect(
              contrastRatio(scheme.primaryText, effectiveBg),
              greaterThanOrEqualTo(4.5),
              reason: 'primaryText on $label',
            );
            expect(
              contrastRatio(scheme.primary, effectiveBg),
              greaterThanOrEqualTo(3.0),
              reason: 'primary icon on $label',
            );
          }
        }
      });
    }
  });

  testWidgets(
    'GlassScaffold inside outer Scaffold avoids nesting and anchors SnackBar',
    (tester) async {
      late BuildContext innerContext;
      await pumpApp(
        tester,
        Scaffold(
          body: GlassScaffold(
            appBar: AppBar(title: const Text('Tab')),
            body: Builder(
              builder: (context) {
                innerContext = context;
                return const Center(child: Text('Body'));
              },
            ),
          ),
        ),
      );

      expect(find.byType(Scaffold), findsOneWidget);
      ScaffoldMessenger.of(innerContext)
          .showSnackBar(const SnackBar(content: Text('Anchored cleanly')));
      await tester.pumpAndSettle();

      expect(find.text('Anchored cleanly'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('RowIconBadge renders a plain icon without a circular badge', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const Scaffold(
        body: RowIconBadge(icon: Icons.map_outlined, color: Colors.blue),
      ),
    );
    expect(find.byIcon(Icons.map_outlined), findsOneWidget);
    final circleContainers = find.descendant(
      of: find.byType(RowIconBadge),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).shape == BoxShape.circle,
      ),
    );
    expect(circleContainers, findsNothing);
  });
}
