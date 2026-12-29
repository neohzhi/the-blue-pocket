import 'package:flutter/widgets.dart' show BuildContext;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_localizations.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

export 'package:the_blue_pocket/l10n/app_localizations.dart';

/// Resolves a localized string from an [AppLocalizations] instance.
/// Used in `const` domain tables (links, zones, routes, campuses) via
/// top-level or static function tear-offs.
typedef L10nText = String Function(AppLocalizations l10n);

extension AppL10nContext on BuildContext {
  /// Returns the [AppLocalizations] for the nearest `Localizations` scope.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension AppLanguageL10n on AppLanguage {
  /// Safe, context-free [AppLocalizations] lookup for this language.
  AppLocalizations get l10n => lookupSafeAppLocalizations(locale);
}

/// Context-free [AppLocalizations] bound to the current [localeProvider].
/// Prefer `context.l10n` inside widgets; use this in providers, callbacks, and
/// non-widget code that holds a `Ref`.
final l10nProvider = Provider<AppLocalizations>(
  (ref) => ref.watch(localeProvider).l10n,
);
