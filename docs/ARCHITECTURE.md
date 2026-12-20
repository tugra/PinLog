# Architecture

Pinlog intentionally keeps a small dependency surface.

- `lib/main.dart`: app shell and UI
- `lib/core/l10n.dart`: locale resolution, RTL handling, translation access
- `lib/core/preferences.dart`: language, unit, and theme preferences
- `lib/data/store.dart`: local categories, locations, revisions, and v1/v2 migration
- `assets/i18n/translations.json`: complete 55-locale string catalog
- Android `MethodChannel`: reads the OS measurement-system locale extension when available; otherwise Pinlog uses a deterministic regional fallback

There is no networking layer. Location access is foreground-only through `geolocator`.
