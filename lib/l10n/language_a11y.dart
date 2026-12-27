import 'dart:ui' show Locale, TextDirection, TextRange;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// The language's name in the current UI language ("Tamil" beside "தமிழ்"), or
/// null when it would only repeat the native name.
String? languageSubtitle(AppLanguage language, Translate t) {
  final name = t(language.nameKey);
  return name == language.label ? null : name;
}

/// Builds a screen-reader string from segments, tagging each segment that has a
/// locale so TalkBack / VoiceOver can switch voice per segment instead of reading
/// Tamil or Chinese with the wrong one.
AttributedString _localized(List<(String text, Locale? locale)> segments) {
  final buffer = StringBuffer();
  final attributes = <StringAttribute>[];
  for (final (text, locale) in segments) {
    final start = buffer.length;
    buffer.write(text);
    if (locale != null && text.isNotEmpty) {
      attributes.add(
        LocaleStringAttribute(
          locale: locale,
          range: TextRange(start: start, end: buffer.length),
        ),
      );
    }
  }
  return AttributedString(buffer.toString(), attributes: attributes);
}

/// Screen-reader label for a language option: the native name, then its name in
/// the UI language, e.g. `தமிழ், Tamil`.
AttributedString languageSemanticLabel(
  AppLanguage language, {
  required String? subtitle,
  required Locale subtitleLocale,
}) {
  return _localized([
    (language.label, language.locale),
    if (subtitle != null) (', ', null),
    if (subtitle != null) (subtitle, subtitleLocale),
  ]);
}

/// Screen-reader label for the System Default language option, pairing the
/// localized label ("System default") with the currently resolved native name.
AttributedString systemDefaultLanguageSemanticLabel({
  required String systemLabel,
  required AppLanguage resolvedLanguage,
  required Locale uiLocale,
}) {
  return _localized([
    (systemLabel, uiLocale),
    (', ', null),
    (resolvedLanguage.label, resolvedLanguage.locale),
  ]);
}

/// Screen-reader label for the closed picker row: the field label, then the native
/// name and its UI-language name, e.g. `Language: தமிழ், Tamil`.
AttributedString languageFieldSemanticLabel(
  AppLanguage language, {
  required String fieldLabel,
  required String? subtitle,
  required Locale uiLocale,
}) {
  return _localized([
    (fieldLabel, uiLocale),
    (': ', null),
    (language.label, language.locale),
    if (subtitle != null) (', ', null),
    if (subtitle != null) (subtitle, uiLocale),
  ]);
}

/// Screen-reader label for the closed picker row when System Default is active.
AttributedString systemDefaultFieldSemanticLabel({
  required String fieldLabel,
  required String systemLabel,
  required AppLanguage resolvedLanguage,
  required Locale uiLocale,
}) {
  return _localized([
    (fieldLabel, uiLocale),
    (': ', null),
    (systemLabel, uiLocale),
    (', ', null),
    (resolvedLanguage.label, resolvedLanguage.locale),
  ]);
}

/// The setting's name in every language ("Language · Bahasa · மொழி · …"), each part
/// tagged with its own language. For the first-run language screen, where the
/// reader's language isn't known yet.
AttributedString languageHeadingSemanticLabel() {
  final segments = <(String, Locale?)>[];
  for (final language in AppLanguage.values) {
    if (segments.isNotEmpty) segments.add((' · ', null));
    segments.add((
      translateKey(language, 'settings_language_header'),
      language.locale,
    ));
  }
  return _localized(segments);
}

/// Switches the app language from a picker: light haptic, persists the choice,
/// and announces it to screen readers in the new language (the whole screen
/// re-translates, so a silent change can leave TalkBack users unsure it worked).
void selectLanguage(WidgetRef ref, AppLanguage language) {
  if (ref.read(localeOverrideProvider) == language &&
      ref.read(localeProvider) == language) {
    return;
  }

  HapticFeedback.selectionClick();
  ref.read(localeProvider.notifier).setLanguage(language);

  final message = translateKey(language, 'language_changed_announcement', {
    'language': language.label,
  });
  final view = WidgetsBinding.instance.platformDispatcher.implicitView;
  if (view != null) {
    SemanticsService.sendAnnouncement(view, message, TextDirection.ltr);
  }
}

/// Switches the app language to follow the device's OS locale dynamically.
void selectSystemDefaultLanguage(WidgetRef ref) {
  if (ref.read(localeOverrideProvider) == null) return;

  HapticFeedback.selectionClick();
  ref.read(localeProvider.notifier).setSystemDefault();

  final resolved = ref.read(localeProvider);
  final systemLabel = translateKey(resolved, 'settings_language_system');
  final message = translateKey(resolved, 'language_changed_announcement', {
    'language': '$systemLabel (${resolved.label})',
  });
  final view = WidgetsBinding.instance.platformDispatcher.implicitView;
  if (view != null) {
    SemanticsService.sendAnnouncement(view, message, TextDirection.ltr);
  }
}
