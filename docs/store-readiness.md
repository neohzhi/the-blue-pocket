# The Blue Pocket: store readiness

Not legal advice. Have the Terms and Privacy Policy reviewed by a lawyer before launch. Store forms change; confirm each answer against the current Play Console and App Store Connect screens when you fill them in.

Publisher: Neoh Kai Zhi (individual developer). Support and privacy contact: `kSupportEmail` in `lib/core/config/app_constants.dart`.

## 1. Public privacy policy URL (both stores require one)

The hosted copies are generated from the same source as the in-app text (`lib/features/legal/legal_content.dart`).

1. Regenerate whenever the text changes: `python3 tool/generate_legal_docs.py` (check only: add `--check`).
2. Publish the `docs/` folder. Simplest free route is GitHub Pages: push the repo, then Settings, Pages, deploy from the `main` branch `/docs` folder.
3. The pages will be at `https://<user>.github.io/<repo>/legal/privacy-policy.html` and `.../legal/terms-of-service.html`.
4. Paste the privacy URL into Play Console (App content, Privacy policy) and App Store Connect (App Information, Privacy Policy URL). Use the same address, or a page that links to it, as the support URL.
5. When the text changes materially: raise `kLegalVersion`, update `kLegalLastUpdated`, regenerate, republish, then ship the app update. Installed copies show the short re-consent screen.

## 2. What the app does with data (basis for the forms)

| Fact | Evidence |
|---|---|
| No account, analytics, ads, crash reporting, payments or cloud sync | `pubspec.yaml` dependencies; no such code in `lib/` |
| Settings and choices are stored on the device only (SharedPreferences) | `lib/**/providers/*` |
| Precise location is read on the device to show your position. The permission prompt appears only when the person taps the map's "centre on me" button; once allowed (including through system settings), the map shows the position automatically while the app is in the foreground | `map_screen.dart` (`_centerOnUserLocation`); manifest `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION`; iOS `NSLocationWhenInUseUsageDescription` |
| The Mapbox SDK loads the map and may send usage and telemetry data with device and network details, including IP address | `mapbox_maps_flutter`; the Privacy Policy says so |
| Class reminders are local notifications scheduled on the device. The notification permission is asked only when the person turns reminders on; the timetable ships inside the app, so nothing is fetched or sent | `features/timetable/services/reminder_service.dart`; `assets/timetable/` |
| Links and maps hand-offs open outside the app only on a tap | `hub_launcher.dart`, `url_launcher` |
| No export, share, import or backup of app data; Android backup is off | no such code; `allowBackup="false"` |

## 3. Google Play Data safety

Google counts data a bundled SDK sends off the device as collected by your app. Reasoning and suggested answers:

- **Does the app collect or share data?** Yes, through the Mapbox SDK. Take the exact data types from Mapbox's own published data-safety guidance for the SDK version you ship; I have not verified them. Expect at least approximate location (IP-derived) and diagnostics or device identifiers.
- **Location read on the device:** if Mapbox's guidance says its SDK does not transmit device location, declare only what it lists. If it does transmit it, declare precise location as collected, purpose App functionality, not shared, optional.
- **Encrypted in transit:** Yes, provided all traffic is HTTPS. The manifest does not enable cleartext traffic (inferred from the manifest; confirm with a network capture).
- **Deletion:** the app has no account. Say that data on the device is removed with Settings, Reset app data, by clearing storage, or by uninstalling; data held by Mapbox is not under the developer's control and the Privacy Policy points to Mapbox.
- **Fallback if a reviewer disagrees:** change the form to match their finding and keep the Privacy Policy section on Mapbox as it is (it already discloses SDK telemetry and IP address); if they ask for a setting to disable Mapbox telemetry, that would be a code change and a new policy version.
- **Target audience:** choose an age band that excludes under-13s (for example 13+ or 18+) so the Families policy does not apply. The Terms state a 13+ rule of use that the app does not verify.

## 4. Apple App Privacy

- Data collected by the app or its third-party partners: only what the Mapbox SDK collects. Use Mapbox's own guidance for the iOS SDK version, and run Xcode's privacy report (Product, Archive, then Generate Privacy Report) to see what embedded SDKs declare.
- Linked to identity: No. Used for tracking: No (`NSPrivacyTracking` is false in `ios/Runner/PrivacyInfo.xcprivacy`).
- The app's own privacy manifest declares only the UserDefaults API reasons. It lists no collected data types; confirm that matches your App Privacy answers.
- Account deletion rules apply to apps with accounts; this app has none.
- Age rating questionnaire: no user-generated content, no ads, no purchases, no health content. Answer honestly; expect the lowest tier.

## 5. Permissions and manifests

Class reminders add notification permission and a boot receiver. Keep:
- Android: `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `POST_NOTIFICATIONS` (asked at runtime) and `RECEIVE_BOOT_COMPLETED` (restores scheduled reminders after a restart). `SCHEDULE_EXACT_ALARM` (not `USE_EXACT_ALARM`, which Play limits to alarm clock and calendar apps) is declared so class reminders and the bus widget's countdown arrive on time; the person grants it under "Alarms & reminders" and both fall back to inexact timing without it. Before release, complete the Play Console exact alarm declaration (App content > permissions). Answer: class reminders and the live bus countdown are user-facing functions that need precise timing, and the person chooses whether to grant it. Never add `USE_EXACT_ALARM`: it needs a declaration, a demo video and review, and is limited to alarm, timer and calendar apps. The mail query for `mailto:` is already declared; opening the support email adds no permission.
- iOS: `NSLocationWhenInUseUsageDescription` only (notification permission needs no Info.plist entry), and the existing `mailto` entry in `LSApplicationQueriesSchemes`.

## 6. Declarations that do not apply

- Health or medical apps: not applicable (a campus map, bus times and links).
- Ads, in-app purchases, user-generated content, accounts: none.
