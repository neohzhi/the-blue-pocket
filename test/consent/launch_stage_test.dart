import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/consent/launch_stage.dart';

LaunchStage stage({
  int accepted = 0,
  int current = 2,
  bool language = false,
  bool intro = false,
}) => resolveLaunchStage(
  acceptedVersion: accepted,
  currentVersion: current,
  languageConfirmed: language,
  introSeen: intro,
);

void main() {
  group('resolveLaunchStage', () {
    test('first run starts at the language step', () {
      expect(stage(), LaunchStage.language);
    });

    test('language chosen, intro not seen: resumes at the intro', () {
      expect(stage(language: true), LaunchStage.intro);
    });

    test('intro seen but consent not given: resumes at consent', () {
      expect(stage(language: true, intro: true), LaunchStage.consent);
    });

    test('skipping straight to consent never reaches the app', () {
      // Nothing but current consent can produce LaunchStage.app.
      for (final language in [false, true]) {
        for (final intro in [false, true]) {
          expect(
            stage(language: language, intro: intro),
            isNot(LaunchStage.app),
          );
        }
      }
    });

    test('current consent shows the app', () {
      expect(stage(accepted: 2, language: true, intro: true), LaunchStage.app);
    });

    test('a newer stored version than the current one still shows the app', () {
      expect(stage(accepted: 3, language: true, intro: true), LaunchStage.app);
    });

    test('an outdated version asks for consent again, and only that', () {
      expect(
        stage(accepted: 1, language: true, intro: true),
        LaunchStage.reconsent,
      );
      // Even if the other flags were somehow lost.
      expect(stage(accepted: 1), LaunchStage.reconsent);
    });
  });
}
