<div align="center">
  <img src="assets/icons/pin_rounded_256.png" width="96" height="96" alt="The Blue Pocket app icon" />
  <h1>The Blue Pocket</h1>
  <p>A Flutter companion app for <strong>UniMAP (Universiti Malaysia Perlis)</strong> students—combining an interactive campus map, transit tracker with home-screen widgets, and a customizable student hub.</p>
</div>

- **Package Name:** `the_blue_pocket`
- **Platforms:** Android, iOS (including `BusWidget` WidgetKit extension), Web
- **Dart SDK:** `>=3.14.0 <4.0.0`

---

## Features

- **Interactive Campus Map:** Powered by Mapbox (`mapbox_maps_flutter`) with on-device location centering (`geolocator`) and categorized campus pins (academic, bus, coffee, food, hospital, residential, services, green spaces).
- **Transit Tracker & Home Widgets:** Track campus bus schedules, pin routes, and view live status on Android (`home_widget` + `workmanager`) and iOS (`ios/BusWidget/`) home-screen widgets.
  - *Widget sizes:* Android resizes from 2x1 to full screen with three layouts (full card, one-row strip, small tile) chosen from the launcher-reported size, font scale and real content (`BusWidgetSizeClass.kt`); iOS offers small / medium / large plus Lock Screen rectangular, inline and circular. iPad extra-large is intentionally not offered.
- **Customizable Student Hub:** Quick-access grid for UniMAP portals and academic links with customizable shortcuts.
- **Timetable & Class Reminders:** Pick your programme and group from the bundled UniMAP timetable, see the next class on the Hub, and get optional local reminders (`flutter_local_notifications`). Everything stays on the device.
- **Multilingual Support:** Built-in localization for **English**, **Bahasa Melayu**, **Tamil (தமிழ்)**, **Simplified Chinese (简体中文)**, and **Traditional Chinese (繁體中文)**.
- **Onboarding & Legal Consent:** Guided intro slides, language selection, consent gate, and in-app Privacy Policy / Terms of Service viewer.

---

## Project Structure

```text
lib/
├── app/                   # App shell, bootstrap, lazy-loaded RootShell tabs, config error UI
├── core/                  # Constants, theme, shared widgets, and utilities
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
├── l10n/                  # AppLanguage enum, ARB translation loader, locale provider
└── shared/                # Campus data and navigation providers
android/app/src/
├── main/kotlin/com/thebluepocket/app/
│   ├── MainActivity, BusWidgetProvider, PortalShortcutActivity  # Entry points: their names are the
│   │                      # identity of placed widgets and pinned shortcuts, so never rename or move them
│   ├── widget/            # Bus widget: snapshot keys, presenter, binder, tick alarm and planner, sizing
│   └── shortcuts/         # Home-screen portal shortcuts: Dart channel, pinning, URL policy
└── test/kotlin/...        # JVM unit tests, in the same packages as the code they cover
ios/
└── BusWidget/             # Native iOS WidgetKit extension for bus schedules
assets/
├── icons/                 # App icons and social SVG assets
├── l10n/                  # ARB files (en, ms, ta, zh, zh_Hant)
├── pins/                  # SVG map category pins
└── timetable/             # Generated timetable JSON (see "Timetable Data")
docs/
├── legal/                 # Hosted HTML/Markdown legal pages
└── store-readiness.md     # App Store & Play Store submission checklist
tool/
├── generate_legal_docs.py # Generates docs/legal/ from Dart legal_content.dart
└── timetable/             # FET timetable XML -> assets/timetable/ converter and tests
```

---

## Tech Stack

- **Framework:** Flutter (Dart SDK `>=3.14.0 <4.0.0`)
- **State Management:** `flutter_riverpod`
- **Maps & Location:** `mapbox_maps_flutter`, `geolocator`
- **Widgets & Background:** `home_widget`, `workmanager`, native Swift `WidgetKit` (`BusWidget`)
- **UI & Localization:** `material_ui`, `cupertino_ui`, `flutter_svg`, `flutter_localizations`
- **Config & Storage:** `envied`, `shared_preferences`, `package_info_plus`, `url_launcher`, `flutter_custom_tabs`
- **Codegen & Testing:** `build_runner`, `envied_generator`, `flutter_test`

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (compatible with Dart `>=3.14.0 <4.0.0`)
- A local `.env` configuration for Mapbox/environment keys required by `envied`
- Xcode (for iOS builds) and/or Android Studio / Android SDK (for Android builds)

### Setup & Run

```bash
# 1. Install dependencies
flutter pub get

# 2. Generate environment bindings (requires your local .env configuration)
dart run build_runner build --delete-conflicting-outputs

# 3. Run static analysis and tests
flutter analyze
flutter test

# 4. Run the app
flutter run
```

### Legal & Consent Notes

- Legal version bumps are managed in `lib/features/consent/providers/consent_provider.dart` and `lib/features/legal/legal_content.dart`.
- After updating legal copy, regenerate `docs/legal/` with:
  ```bash
  python3 tool/generate_legal_docs.py
  ```

### Timetable Data

`assets/timetable/` is generated from the university's FET `*_subgroups.xml` exports; do not edit it by hand. For a new semester, run the converter with every semester the app should include (it replaces the folder's contents):

```bash
python3 tool/timetable/convert_fet.py \
  --semester 2026-27-s1-bachelor "Bachelor, Semester 1" path/to/bachelor.xml \
  --semester 2026-27-s2-diploma "Diploma, Semester 2" path/to/diploma.xml
python3 -m unittest discover -s tool/timetable
```

The converter fails with a list of problems if the XML has an unexpected shape, and it never writes lecturer names. Design notes, data rules and a device test checklist are in [`docs/timetable.md`](docs/timetable.md). A saved group that is missing from the new data makes the app ask the person to choose again.
