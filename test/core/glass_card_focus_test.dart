import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('Enter and Space activate a focused GlassCard', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        GlassCard(
          enableBlur: false,
          onTap: () => taps++,
          semanticLabel: 'Open',
          child: const Text('card'),
        ),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(taps, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(taps, 2);
  });

  testWidgets('a disabled GlassCard is skipped by Tab and ignores Enter', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        GlassCard(
          enableBlur: false,
          enabled: false,
          onTap: () => taps++,
          child: const Text('card'),
        ),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(taps, 0);
  });

  testWidgets('a GlassCard without onTap is not focusable', (tester) async {
    await tester.pumpWidget(
      _host(const GlassCard(enableBlur: false, child: Text('card'))),
    );

    expect(
      find.descendant(
        of: find.byType(GlassCard),
        matching: find.byType(FocusableActionDetector),
      ),
      findsNothing,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    final focusContext = FocusManager.instance.primaryFocus?.context;
    expect(
      focusContext == null ||
          focusContext.findAncestorWidgetOfExactType<GlassCard>() == null,
      isTrue,
    );
  });

  testWidgets('focus ring appears on keyboard focus only', (tester) async {
    await tester.pumpWidget(
      _host(
        GlassCard(
          enableBlur: false,
          onTap: () {},
          child: const SizedBox(width: 80, height: 40),
        ),
      ),
    );
    final ring = find.descendant(
      of: find.byType(GlassCard),
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).border is Border &&
            ((w.decoration as BoxDecoration).border! as Border).top.width == 2,
      ),
    );
    expect(ring, findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(ring, findsOneWidget);
  });

  testWidgets('exposes exactly one focusable button node to semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        GlassCard(
          enableBlur: false,
          onTap: () {},
          semanticLabel: 'Open',
          child: const Text('card'),
        ),
      ),
    );

    expect(
      tester.getSemantics(find.byType(GlassCard)),
      matchesSemantics(
        label: 'Open\ncard',
        isButton: true,
        isEnabled: true,
        isFocusable: true,
        hasEnabledState: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('shows pressed overlay under Reduce Motion', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: Center(
              child: GlassCard(
                enableBlur: false,
                onTap: () {},
                child: const SizedBox(width: 80, height: 40),
              ),
            ),
          ),
        ),
      ),
    );

    final overlay = find.descendant(
      of: find.byType(GlassCard),
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).border == null &&
            (w.decoration as BoxDecoration).color != null,
      ),
    );
    expect(overlay, findsNothing);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassCard)),
    );
    await tester.pump();
    expect(overlay, findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(overlay, findsNothing);
  });

  testWidgets('haptic feedback is opt-in', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(
      _host(
        GlassCard(enableBlur: false, onTap: () {}, child: const Text('quiet')),
      ),
    );
    await tester.tap(find.text('quiet'));
    await tester.pump();
    expect(calls.where((m) => m == 'HapticFeedback.vibrate'), isEmpty);

    await tester.pumpWidget(
      _host(
        GlassCard(
          enableBlur: false,
          haptic: true,
          onTap: () {},
          child: const Text('tactile'),
        ),
      ),
    );
    await tester.tap(find.text('tactile'));
    await tester.pump();
    expect(calls.where((m) => m == 'HapticFeedback.vibrate'), hasLength(1));
  });
}
