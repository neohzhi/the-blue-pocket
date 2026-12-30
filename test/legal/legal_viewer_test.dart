import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:the_blue_pocket/core/config/app_constants.dart';
import 'package:the_blue_pocket/features/legal/legal_content.dart';
import 'package:the_blue_pocket/features/legal/legal_document.dart';
import 'package:the_blue_pocket/features/legal/localized_legal_content.dart';
import 'package:the_blue_pocket/features/legal/privacy_policy_screen.dart';
import 'package:the_blue_pocket/features/legal/terms_of_service_screen.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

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
      expect(
        find.textContaining(formatLegalLastUpdated(kLegalLastUpdatedDate)),
        findsNothing,
      );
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

    testWidgets(
      'copy puts localized document text on clipboard in non-English locale',
      (tester) async {
        captureClipboard(tester);
        final msL10n = AppLanguage.ms.l10n;
        await pumpApp(
          tester,
          const PrivacyPolicyScreen(),
          language: AppLanguage.ms,
        );

        await tester.tap(find.byIcon(Icons.copy_rounded));
        await tester.pump();

        expect(clipboard, hasLength(1));
        expect(
          clipboard.single,
          startsWith(localizedPrivacyPolicy(msL10n).title),
        );
        expect(
          clipboard.single,
          contains(localizedPrivacyPolicy(msL10n).intro),
        );
      },
    );
  });

  group('localized screens', () {
    for (final lang in AppLanguage.values) {
      for (final dark in [false, true]) {
        testWidgets(
          'PrivacyPolicyScreen and TermsOfServiceScreen render localized '
          'copy in ${lang.name} (${dark ? 'dark' : 'light'}) at 2.0x text',
          (tester) async {
            tester.view.physicalSize = const Size(360, 640);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.reset);

            final l10n = lang.l10n;
            final theme = ThemeData(
              useMaterial3: true,
              brightness: dark ? Brightness.dark : Brightness.light,
            );

            for (final (screen, expected) in [
              (const PrivacyPolicyScreen(), localizedPrivacyPolicy(l10n)),
              (const TermsOfServiceScreen(), localizedTermsOfService(l10n)),
            ]) {
              await tester.pumpWidget(
                ProviderScope(
                  child: MaterialApp(
                    theme: theme,
                    locale: lang.locale,
                    supportedLocales: kSupportedLocales,
                    localizationsDelegates: const [
                      AppLocalizations.delegate,
                      GlobalMaterialLocalizations.delegate,
                      GlobalWidgetsLocalizations.delegate,
                      GlobalCupertinoLocalizations.delegate,
                    ],
                    localeListResolutionCallback: resolveAppLocaleList,
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: const TextScaler.linear(2.0)),
                      child: child!,
                    ),
                    home: screen,
                  ),
                ),
              );
              await tester.pumpAndSettle();

              expect(tester.takeException(), isNull);
              expect(find.text(expected.title), findsOneWidget);
              expect(find.text(expected.intro), findsOneWidget);
            }
          },
        );
      }
    }

    testWidgets(
      'updates legal copy and date live when locale changes mid-session',
      (tester) async {
        final localeNotifier = ValueNotifier<Locale>(const Locale('en'));
        addTearDown(localeNotifier.dispose);

        await tester.pumpWidget(
          ProviderScope(
            child: ValueListenableBuilder<Locale>(
              valueListenable: localeNotifier,
              builder: (_, locale, _) => MaterialApp(
                locale: locale,
                supportedLocales: kSupportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                localeListResolutionCallback: resolveAppLocaleList,
                home: const TermsOfServiceScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(kTermsOfService.title), findsOneWidget);

        localeNotifier.value = AppLanguage.zhHant.locale;
        await tester.pumpAndSettle();
        final zhHantL10n = AppLanguage.zhHant.l10n;
        expect(
          find.text(localizedTermsOfService(zhHantL10n).title),
          findsOneWidget,
        );
        expect(
          find.text(
            zhHantL10n.legal_last_updated(
              formatLegalLastUpdated(
                kLegalLastUpdatedDate,
                locale: AppLanguage.zhHant.locale,
              ),
            ),
          ),
          findsOneWidget,
        );

        localeNotifier.value = AppLanguage.zh.locale;
        await tester.pumpAndSettle();
        final zhL10n = AppLanguage.zh.l10n;
        expect(
          find.text(localizedTermsOfService(zhL10n).title),
          findsOneWidget,
        );
        expect(
          find.text(localizedTermsOfService(zhHantL10n).title),
          findsNothing,
        );
      },
    );
  });
}
