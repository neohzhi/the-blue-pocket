# The Blue Pocket

A Flutter companion app for **UniMAP (Universiti Malaysia Perlis)** students—combining an interactive campus map, transit tracker with home-screen widgets, and a customizable student hub.

- **Package Name:** `the_blue_pocket`
- **Platforms:** Android, iOS (including `BusWidget` WidgetKit extension), Web

---

## Features

- **Interactive Campus Map:** Powered by Mapbox (`mapbox_maps_flutter`) with on-device location centering (`geolocator`) and categorized campus pins (academic, bus, coffee, food, hospital, residential, services, green spaces).
- **Transit Tracker & Home Widgets:** Track campus bus schedules, pin routes, and view live status on Android (`home_widget` + `workmanager`) and iOS (`ios/BusWidget/`) home-screen widgets.
- **Customizable Student Hub:** Quick-access grid for UniMAP portals and academic links with customizable shortcuts.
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
│   ├── transit/           # Bus schedules, pinned routes, and widget sync service
│   └── widgets_shortcuts/ # Home-screen widget setup and shortcuts guide
├── l10n/                  # AppLanguage enum, ARB translation loader, locale provider
└── shared/                # Campus data and navigation providers
ios/
└── BusWidget/             # Native iOS WidgetKit extension for bus schedules
assets/
├── l10n/                  # ARB files (en, ms, ta, zh, zh_Hant)
└── pins/                  # SVG map category pins
docs/
├── legal/                 # Hosted HTML/Markdown legal pages
└── store-readiness.md     # App Store & Play Store submission checklist
tool/
└── generate_legal_docs.py # Generates docs/legal/ from Dart legal_content.dart
```

---

## Tech Stack

- **Framework:** Flutter (Dart SDK `>=3.13.0 <4.0.0`)
- **State Management:** `flutter_riverpod`
- **Maps & Location:** `mapbox_maps_flutter`, `geolocator`
- **Widgets & Background:** `home_widget`, `workmanager`, native Swift `WidgetKit` (`BusWidget`)
- **Config & Storage:** `envied`, `shared_preferences`
- **Codegen & Testing:** `build_runner`, `envied_generator`, `flutter_test`

---

## Getting Started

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
