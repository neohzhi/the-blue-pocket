/// Which screen the app should show first. Pure, so every combination of stored
/// state can be tested without a widget tree.
enum LaunchStage {
  /// Pick a language (first run).
  language,

  /// The intro slides (first run, language already chosen).
  intro,

  /// The consent screen (first run, intro already seen).
  consent,

  /// The consent screen only, for someone who accepted an older version of the
  /// documents.
  reconsent,

  /// Current consent is on record: show the app.
  app,
}

LaunchStage resolveLaunchStage({
  required int acceptedVersion,
  required int currentVersion,
  required bool languageConfirmed,
  required bool introSeen,
}) {
  if (acceptedVersion >= currentVersion) return LaunchStage.app;

  // Accepted before, so they already have a language and have seen the intro:
  // ask again, briefly.
  if (acceptedVersion > 0) return LaunchStage.reconsent;

  if (!languageConfirmed) return LaunchStage.language;
  if (!introSeen) return LaunchStage.intro;
  return LaunchStage.consent;
}
