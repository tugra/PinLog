# Contributing

Issues and pull requests are welcome.

Before submitting a change:

1. Run `flutter pub get`.
2. Run `dart format lib test`.
3. Run `flutter analyze --no-fatal-infos`.
4. Run `flutter test`.
5. If UI text changes, update all 55 locales in `assets/i18n/translations.json` (or the translation build helper) and keep English as the fallback.
6. Do not commit signing credentials or private keys.
