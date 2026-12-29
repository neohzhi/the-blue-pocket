// Shared harness for the text-scale / locale / small-phone widget tests.
//
// Imports into lib/ are relative so the tests do not depend on the package
// name; switch them to `package:<your_package>/...` if you prefer (and silence
// avoid_relative_lib_imports otherwise).
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_localizations.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

/// WCAG contrast ratio between two opaque colours (1 to 21).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
}

/// A small Android phone in logical pixels.
const Size kSmallPhone = Size(320, 640);

/// Default, the common "large" setting, and the WCAG 1.4.4 200% mark.
const List<double> kTextScales = [1.0, 1.3, 2.0];

/// Wednesday 10:00 in campus time (UTC+8).
final DateTime kWednesdayMorning = DateTime.utc(2026, 10, 7, 2, 0);

/// Friday 12:00 in campus time: the Friday-break notice is showing.
final DateTime kFridayNoon = DateTime.utc(2026, 10, 9, 4, 0);

class _FixedLocale extends LocaleNotifier {
  final AppLanguage _language;

  _FixedLocale(this._language);

  @override
  AppLanguage build() => _language;
}

class _FixedLocaleOverride extends LocaleOverrideNotifier {
  final AppLanguage? _override;

  _FixedLocaleOverride(this._override);

  @override
  AppLanguage? build() => _override;
}

/// Pumps [home] in an app configured like the real one (language, Material
/// localizations) at the given text scale and window size.
///
/// The campus clock is fixed so nothing keeps a timer running after the test.
Future<void> pumpApp(
  WidgetTester tester,
  Widget home, {
  AppLanguage language = AppLanguage.en,
  bool systemDefault = false,
  double textScale = 1.0,
  bool reduceMotion = false,
  Size size = kSmallPhone,
  DateTime? at,
  List<Override> overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues({});

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final instant = at ?? kWednesdayMorning;

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        localeProvider.overrideWith(() => _FixedLocale(language)),
        localeOverrideProvider.overrideWith(
          () => _FixedLocaleOverride(systemDefault ? null : language),
        ),
        currentTimeProvider.overrideWith((ref) => Stream.value(instant)),
        ...overrides,
      ],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: ref.watch(localeProvider).locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: kSupportedLocales,
          localeListResolutionCallback: resolveAppLocaleList,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reduceMotion,
            ),
            child: child!,
          ),
          home: home,
        ),
      ),
    ),
  );

  // Let entrance animations and the notice bar's start delay run their course.
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(seconds: 2));
}

/// Scrolls the first [ListView] to the bottom in steps so every lazily built
/// row is laid out at least once (overflow errors only fire for built rows).
Future<void> scrollThrough(WidgetTester tester, {int steps = 6}) async {
  final list = find.byType(ListView);
  if (list.evaluate().isEmpty) return;

  for (var i = 0; i < steps; i++) {
    await tester.drag(list.first, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
