NONGCHIK LIBRARY – NAVY & PREMIUM GOLD (ALL INTERNAL PAGES)
==========================================================

This update extends the existing Navy & Premium Gold visual language across the
internal/admin pages while retaining the existing page structure and workflows.

Visual updates:
- App-wide Material theme: navy canvas, gold accents, gold dividers/progress,
  consistent app bars, cards, inputs, buttons, tabs and icons.
- Main navigation/sidebar: deep navy gradient, subtle gold border and navy menu
  tiles; category icons retain their distinct identifying colors.
- Dashboard, review center, data lists/forms/details, activity reports, user
  management, satisfaction pages, file library, map, special content, career
  projects, login and welcome pages: legacy light/teal page backgrounds and
  header accents updated toward the navy/gold palette.
- Public portal retains the already-approved navy/gold presentation.
- White/light content surfaces and form fields are intentionally retained in
  places where contrast and readability are important. Status colors such as
  warning, rejected, success and error remain semantically distinct.

Preserved:
- No Supabase schema, SQL, data, authentication, role checks, Google Drive
  service, uploads, exports, report logic or navigation routes were intentionally
  changed.
- No SQL was run and no deployment was performed.

Testing:
- Flutter SDK is not installed in the preparation environment. Therefore this
  archive has not been verified with `flutter analyze` or `flutter build web`.
- Test locally before production. Keep the previously working ZIP as a backup.

PowerShell:
  flutter pub get
  flutter analyze
  flutter run -d chrome --web-port 8080 --dart-define=SUPABASE_URL=$env:SUPABASE_URL --dart-define=SUPABASE_PUBLISHABLE_KEY=$env:SUPABASE_PUBLISHABLE_KEY
