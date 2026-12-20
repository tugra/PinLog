<p align="center">
  <img src="assets/icon/pinlog_icon.png" width="112" alt="PinLog icon">
</p>

# PinLog

PinLog is an offline-first Android app for saving and organizing locations. Give a place a name, add a note or category, and find it again later.

## Features

- Capture your current location with live accuracy
- Organize places with custom categories and notes
- Review the edit history of each saved place
- Copy coordinates or open a place in a compatible map app
- Choose from 55 interface languages, with English as the fallback
- Use automatic or manual units and system, light, or dark themes

## Getting started

1. Open **Save** and grant foreground location access when prompted.
2. Add a name, an optional note, and a category.
3. Tap **Save** to store the place.
4. Open **Saved** to review, edit, or share its coordinates with a map app.

If location is unavailable, check the device's location setting and PinLog's permission.

## Privacy

PinLog stores locations and preferences in local Android app storage. It has no account, backend, analytics, or background location tracking. The release manifest does not request internet access.

Android may include app data in system backups or device transfers, depending on device settings. PinLog does not separately encrypt saved locations. Copying coordinates or opening a map shares them with the clipboard or selected app. See [Privacy](PRIVACY.md) for details.

## Build from source

Install Flutter 3.47.7 or later, the Android SDK, and Java 17. Connect an Android device or start an emulator, then run

```bash
flutter pub get
flutter run
```

To run the checks and build an APK

```bash
python3 tools/validate_translations.py
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release
```

For distribution, configure a private release signing key using `android/key.properties.example` as a template. Without one, local release builds fall back to debug signing. Never publish a debug-signed build or commit signing credentials.

The Android application ID is `app.pinlog`. Choose an ID you control before distributing a build. Changing the ID creates a separate app, and updates require the same ID and signing key.

## Supported languages

<details>
<summary>View all 55 languages</summary>

English, Español, Français, Deutsch, Português, Italiano, Nederlands, Svenska, Norsk, Dansk, Suomi, Polski, Čeština, Română, Magyar, Ελληνικά, Hrvatski, Български, Русский, Українська, Türkçe, 简体中文, 繁體中文, 日本語, 한국어, हिन्दी, বাংলা, Bahasa Indonesia, Bahasa Melayu, Tiếng Việt, ไทย, Filipino, العربية, فارسی, اردو, Azərbaycan dili, Oʻzbekcha, Қазақша, Кыргызча, Türkmençe, தமிழ், తెలుగు, मराठी, ਪੰਜਾਬੀ, עברית, Српски, Kiswahili, ગુજરાતી, ಕನ್ನಡ, മലയാളം, Slovenčina, Slovenščina, Shqip, Lietuvių, Latviešu.

</details>

Language selection follows the device by default and can be changed in the app.

## Project structure

- `lib/` contains the Flutter interface, preferences, and local data model.
- `assets/i18n/` contains the translation catalog.
- `android/` contains the Android integration and build configuration.
- `test/` and `tools/` contain tests and validation helpers.

See [Architecture](docs/ARCHITECTURE.md), [Contributing](CONTRIBUTING.md), and [Security](SECURITY.md).

## License

MIT. See [LICENSE](LICENSE).
