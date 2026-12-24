import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';

// flutter_test renders every glyph as a square of the font size ("Ahem"), so
// widths below are exact: width = glyph count x font size x text scale.
const TextStyle _ahem = TextStyle(fontFamily: 'Ahem', fontSize: 10);

Future<BuildContext> _context(
  WidgetTester tester, {
  double scale = 1.0,
  bool disableAnimations = false,
}) async {
  late BuildContext captured;

  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        textScaler: TextScaler.linear(scale),
        disableAnimations: disableAnimations,
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: DefaultTextStyle(
          style: const TextStyle(fontFamily: 'Ahem'),
          child: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    ),
  );

  return captured;
}

void main() {
  group('measureTextWidth', () {
    testWidgets('follows the text scale', (tester) async {
      final at1 = await _context(tester);
      expect(measureTextWidth(at1, 'ABCDE', _ahem), 50);

      final at2 = await _context(tester, scale: 2.0);
      expect(measureTextWidth(at2, 'ABCDE', _ahem), 100);
    });

    testWidgets('an explicit scaler overrides the ambient one', (tester) async {
      final context = await _context(tester, scale: 2.0);

      expect(
        measureTextWidth(context, 'ABCDE', _ahem, scaler: TextScaler.noScaling),
        50,
      );
    });
  });

  group('textFitsLines', () {
    testWidgets('fits at 1.0 but not at 2.0 in the same width', (tester) async {
      final at1 = await _context(tester);
      expect(textFitsLines(at1, 'ABCDE', _ahem, 60), isTrue);

      final at2 = await _context(tester, scale: 2.0);
      expect(textFitsLines(at2, 'ABCDE', _ahem, 60), isFalse);
    });

    testWidgets('counts wrapped lines against maxLines', (tester) async {
      final context = await _context(tester);

      // 5 + 1 + 5 glyphs: one line needs 110, two lines fit in 60.
      expect(textFitsLines(context, 'ABCDE FGHIJ', _ahem, 60), isFalse);
      expect(
        textFitsLines(context, 'ABCDE FGHIJ', _ahem, 60, maxLines: 2),
        isTrue,
      );
    });

    testWidgets('no room means no fit', (tester) async {
      final context = await _context(tester);

      expect(textFitsLines(context, 'A', _ahem, 0), isFalse);
      expect(textFitsLines(context, 'A', _ahem, double.infinity), isTrue);
    });
  });

  group('allProbesFit', () {
    testWidgets('every probe must fit, chrome included', (tester) async {
      final context = await _context(tester);
      const probes = [
        FitProbe('ABCDE', _ahem, chrome: 20),
        FitProbe('ABC', _ahem, chrome: 20),
      ];

      expect(allProbesFit(context, probes, 70), isTrue);
      expect(allProbesFit(context, probes, 69), isFalse);
    });
  });

  group('measureLineHeight', () {
    testWidgets('grows with the text scale', (tester) async {
      final heightAt1 = measureLineHeight(await _context(tester), _ahem);
      final heightAt2 = measureLineHeight(
        await _context(tester, scale: 2.0),
        _ahem,
      );

      expect(heightAt2, greaterThan(heightAt1));
    });
  });

  testWidgets('prefersReducedMotion mirrors MediaQuery', (tester) async {
    expect(prefersReducedMotion(await _context(tester)), isFalse);
    expect(
      prefersReducedMotion(await _context(tester, disableAnimations: true)),
      isTrue,
    );
  });
}
