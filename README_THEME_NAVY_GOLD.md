NONGCHIK LIBRARY – NAVY & PREMIUM GOLD THEME
=============================================

This package applies a visual theme update only.

Updated:
- App-wide Material theme palette: navy blue, premium gold accents, blue borders.
- Public learning portal background, hero banner, awareness feed panel, menu panel,
  empty states, survey cards and footer to match the supplied navy/gold reference.
- Existing colorful category buttons are retained for clear category recognition.

Preserved:
- Supabase configuration and data model.
- Google Drive upload and image services.
- Login, roles, approval flow, reports, surveys and existing navigation.
- Existing data and SQL files.

Testing:
- Flutter SDK was not available in the build environment, so `flutter analyze` and
  `flutter build web` were not run. Please run `flutter pub get` and
  `flutter run -d chrome` locally before deployment.

Run locally (PowerShell):
  flutter pub get
  flutter run -d chrome --web-port 8080 `
    --dart-define=SUPABASE_URL=$env:SUPABASE_URL `
    --dart-define=SUPABASE_PUBLISHABLE_KEY=$env:SUPABASE_PUBLISHABLE_KEY

No database migration or deployment is included.
