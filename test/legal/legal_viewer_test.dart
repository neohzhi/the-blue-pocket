import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:the_blue_pocket/core/config/app_constants.dart';
import 'package:the_blue_pocket/features/legal/legal_content.dart';
import 'package:the_blue_pocket/features/legal/legal_document.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';

import '../support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => initializeDateFormatting());

  group('lays out without overflow', () {
    for (final doc in [kPrivacyPolicy, kTermsOfService]) {
      for (final scale in kTextScales) {
        testWidgets('${doc.title} at ${scale}x', (tester) async {
          await pumpApp(
            tester,
            LegalDocumentScreen(document: doc),
            textScale: scale,
            size: const Size(360, 640),
          );
          await scrollThrough(tester, steps: 12);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  testWidgets('section titles are exposed as headings', (tester) async {
    await pumpApp(tester, const LegalDocumentScreen(document: kPrivacyPolicy));
    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.header == true,
      ),
      findsWidgets,
    );
  });

  testWidgets('the text can be selected', (tester) async {
    await pumpApp(tester, const LegalDocumentScreen(document: kPrivacyPolicy));
    expect(find.byType(SelectionArea), findsOneWidget);
  });

  group('actions', () {
    late List<String> clipboard;

    setUp(() => clipboard = []);

    void captureClipboard(WidgetTester tester) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
    }

    testWidgets('copy puts the whole document on the clipboard', (
      tester,
    ) async {
      captureClipboard(tester);
      await pumpApp(
        tester,
        const LegalDocumentScreen(document: kPrivacyPolicy),
        language: AppLanguage.en,
      );

      await tester.tap(find.byIcon(Icons.copy_rounded));
      await tester.pump();

      expect(clipboard, hasLength(1));
      expect(clipboard.single, startsWith(kPrivacyPolicy.title));
      expect(
        clipboard.single,
        contains(
          'Last Updated: ${formatLegalLastUpdated(kLegalLastUpdatedDate)}',
        ),
      );
      expect(find.text('Copied to clipboard'), findsOneWidget);
    });

    testWidgets('email falls back to copying the address with no mail app', (
      tester,
    ) async {
      captureClipboard(tester);
      await pumpApp(
        tester,
        LegalDocumentScreen(
          document: kPrivacyPolicy,
          launchEmail: (_) async => false,
        ),
      );

      await tester.tap(find.byIcon(Icons.mail_outline_rounded));
      await tester.pump();
      await tester.pump();

      expect(clipboard, contains(kSupportEmail));
    });

    testWidgets('localizes last updated date in non-English locales', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const LegalDocumentScreen(document: kPrivacyPolicy),
        language: AppLanguage.zh,
      );
      final expectedDate = formatLegalLastUpdated(
        kLegalLastUpdatedDate,
        locale: AppLanguage.zh.locale,
      );
      expect(find.text('最后更新：$expectedDate'), findsOneWidget);
      expect(find.textContaining('December 10, 2026'), findsNothing);
    });

    testWidgets('the action buttons are at least 48x48', (tester) async {
      await pumpApp(
        tester,
        const LegalDocumentScreen(document: kPrivacyPolicy),
      );
      for (final icon in [Icons.copy_rounded, Icons.mail_outline_rounded]) {
        final size = tester.getSize(
          find.ancestor(
            of: find.byIcon(icon),
            matching: find.byType(IconButton),
          ),
        );
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    });
  });
}
