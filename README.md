<div align="center">
  <img src="assets/icons/pin_rounded_256.png" width="96" height="96" alt="The Blue Pocket app icon" />
  <h1>The Blue Pocket</h1>
  <p>A Flutter companion app for <strong>UniMAP (Universiti Malaysia Perlis)</strong> students—combining an interactive campus map, transit tracker with home-screen widgets, timetable with class reminders, and a customizable student hub.</p>
  <p>
    <a href="https://github.com/neohzhi/the-blue-pocket/actions/workflows/test.yml"><img src="https://github.com/neohzhi/the-blue-pocket/actions/workflows/test.yml/badge.svg" alt="Tests" /></a>
    <a href="https://github.com/neohzhi/the-blue-pocket/actions/workflows/timetable-data.yml"><img src="https://github.com/neohzhi/the-blue-pocket/actions/workflows/timetable-data.yml/badge.svg" alt="Timetable Data" /></a>
    <a href="https://github.com/neohzhi/the-blue-pocket/actions/workflows/codeql.yml"><img src="https://github.com/neohzhi/the-blue-pocket/actions/workflows/codeql.yml/badge.svg" alt="CodeQL" /></a>
  </p>
</div>

| Field | Value |
| --- | --- |
| **Package / Application ID** | `the_blue_pocket` / `com.thebluepocket.app` |
| **Version** | `1.0.0+1` |
| **Platforms** | Android, iOS `16.0+` (including `BusWidget` WidgetKit extension) |
| **SDK** | Flutter `>=3.50.0` · Dart `>=3.14.0 <4.0.0` |
| **Languages** | English, Bahasa Melayu, தமிழ் (Tamil), 简体中文, 繁體中文 |

---

## Features

- **Interactive Campus Map:** Powered by Mapbox (`mapbox_maps_flutter`) with on-device location centering (`geolocator`) and categorized campus pins (academic, bus, coffee, food, hospital, residential, services, green spaces).
- **Transit Tracker & Home Widgets:** Track campus bus schedules, pin routes, and view live status on Android (`home_widget` + `workmanager`) and iOS (`ios/BusWidget/`) home-screen widgets.
  - *Widget sizes:* Android resizes from 2×1 to full screen with three layouts (full card, one-row strip, small tile) chosen from the launcher-reported size, font scale, and real content (`BusWidgetSizeClass.kt`). iOS offers small, medium, and large plus Lock Screen rectangular, inline, and circular. iPad extra-large is intentionally not offered.
- **Customizable Student Hub:** Quick-access grid for UniMAP portals and academic links with customizable shortcuts and Android pinned portal shortcuts (`PortalShortcutActivity`).
- **Timetable & Class Reminders:** Pick your programme and group from the bundled UniMAP timetable, view the next class on the Hub, open shared timetable files via Android "Open with" (`SharedTimetableChannel.kt`), and receive optional local reminders (`flutter_local_notifications` + `timezone`). Timetable data stays on the device.
- **Multilingual Support:** Built-in localization for **English**, **Bahasa Melayu**, **Tamil (தமிழ்)**, **Simplified Chinese (简体中文)**, and **Traditional Chinese (繁體中文)**.
- **Onboarding & Legal Consent:** Guided intro slides, language selection, consent gate, and in-app Privacy Policy / Terms of Service viewer.

---

## Project Structure

```text
lib/
├── app/                   # App shell, bootstrap, lazy-loaded RootShell tabs, config error UI
├── core/                  # config, storage (safe_prefs), theme, utils, and shared widgets
├── env/                   # Envied-generated environment configuration
├── features/
│   ├── about/             # App info and open-source licenses
│   ├── consent/           # Legal consent gate and launch stage logic
│   ├── hub/               # Student portal shortcuts and customization
│   ├── legal/             # Privacy Policy and Terms of Service content/viewer
│   ├── map/               # Mapbox campus map and pin interactions
│   ├── onboarding/        # Intro slides and first-run language setup
│   ├── settings/          # Theme, language, data reset, and preferences
│   ├── timetable/         # Timetable picker, day view, next-class card, reminders
│   ├── transit/           # Bus schedules, pinned routes, and widget sync service
│   └── widgets_shortcuts/ # Home-screen widget setup and shortcuts guide
├── l10n/                  # Generated AppLocalizations, AppLanguage enum, locale provider
└── shared/                # Campus data and navigation providers
android/app/src/
├── main/kotlin/com/thebluepocket/app/
│   ├── MainActivity.kt, BusWidgetProvider.kt, PortalShortcutActivity.kt
│   │                      # Entry points: keep names/packages stable for placed widgets & shortcuts
│   ├── shortcuts/         # Home-screen portal shortcuts: Dart channel, pinning, URL policy
│   ├── timetable/         # SharedTimetableChannel ("Open with" timetable bytes handoff)
│   └── widget/            # Bus widget: snapshot keys, presenter, binder, tick alarm/planner, sizing
└── test/kotlin/           # JVM unit tests (9 files) mirroring main packages
ios/
├── BusWidget/             # Native iOS WidgetKit extension for bus schedules
└── RunnerTests/           # Native iOS unit tests (1 file)
test/                      # Dart unit & widget tests (66 files)
assets/
├── icons/                 # App icons (fullbleed, adaptive, monochrome, rounded)
├── l10n/                  # ARB files (en, ms, ta, zh, zh_Hant)
├── pins/                  # Map category pin assets
├── store/                 # App Store & Play Store icon assets
└── timetable/             # Generated timetable JSON (see "Timetable Data")
docs/
├── legal/                 # Hosted HTML/Markdown Privacy Policy & Terms of Service
├── store-readiness.md     # App Store & Play Store submission checklist
└── timetable.md           # Timetable design notes, data rules, and device checklist
tool/
├── generate_legal_docs.py # Generates docs/legal/ from lib/features/legal/legal_content.dart
└── timetable/             # FET timetable XML -> assets/timetable/ converter and tests
```

---

## Tech Stack

- **Framework:** Flutter `>=3.50.0` (Dart SDK `>=3.14.0 <4.0.0`)
- **State Management:** `flutter_riverpod`
- **Maps & Location:** `mapbox_maps_flutter`, `geolocator`
- **Widgets, Background & Notifications:** `home_widget`, `workmanager`, `flutter_local_notifications`, `timezone`, native Swift `WidgetKit` (`BusWidget`)
- **UI & Localization:** `material_ui`, `cupertino_ui`, `flutter_localizations`, `intl`
- **Config, Files & Storage:** `envied`, `shared_preferences`, `path_provider`, `file_picker`, `share_plus`, `open_file`, `package_info_plus`, `url_launcher`, `flutter_custom_tabs`
- **Codegen & Testing:** `build_runner`, `envied_generator`, `flutter_test`, `flutter_lints`

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) `>=3.50.0` (Dart `>=3.14.0 <4.0.0`)
- A local `.env` file containing the environment keys required by `envied` (never commit `.env`)
- Xcode (for iOS `16.0+` builds) and/or Android Studio / Android SDK (for Android builds)

### Setup & Run

```bash
# 1. Install dependencies
flutter pub get

# 2. Generate environment bindings (requires your local .env file)
dart run build_runner build --delete-conflicting-outputs

# 3. Run static analysis and tests
flutter analyze
flutter test

# 4. Run the app
flutter run
```

### CI Workflows

GitHub Actions workflows in `.github/workflows/` run automated tests (`test.yml`), timetable asset validation (`timetable-data.yml`), Android/iOS build checks (`android-build-check.yml`, `ios-build-check.yml`), release APK builds (`release-apk.yml`), legal docs Pages deployment (`pages.yml`), and `codeql.yml`.

---

## Legal & Consent Notes

- Legal documents: [Privacy Policy](docs/legal/privacy-policy.md) · [Terms of Service](docs/legal/terms-of-service.md) · [Store Readiness](docs/store-readiness.md)
- Legal version bumps are managed in `lib/features/consent/providers/consent_provider.dart` and `lib/features/legal/legal_content.dart`.
- After updating legal copy, regenerate `docs/legal/` with:

  ```bash
  python3 tool/generate_legal_docs.py
  ```

---

## Timetable Data

`assets/timetable/` is generated from the university's FET `*_subgroups.xml` exports; do not edit it by hand. For a new semester, run the converter with every semester the app should include (it replaces the folder's contents):

```bash
python3 tool/timetable/convert_fet.py \
  --semester 2026-27-s1-bachelor "Bachelor, Semester 1" path/to/bachelor.xml \
  --semester 2026-27-s2-diploma "Diploma, Semester 2" path/to/diploma.xml
python3 -m unittest discover -s tool/timetable
```

The converter fails with a list of problems if the XML has an unexpected shape, and it never writes lecturer names. Design notes, data rules, and a device test checklist are in [`docs/timetable.md`](docs/timetable.md). If a saved group is missing from new timetable data, the app asks the student to choose again.

---

## Contributing & Security

See [CONTRIBUTING.md](CONTRIBUTING.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md), and [SECURITY.md](SECURITY.md).
