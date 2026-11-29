# Menu-colored data entry forms – V4 (29 Nov 2026)

## Changes
- Community career project form now uses its own gold menu identity consistently: gold labels, field outlines, focused borders, dropdown styling, section heading, and gold save/header accents.
- Special-content form labels and section headings now use the purple menu accent, matching its purple app bar and icons.
- DataFormPage now applies each DataType's own accent color to field labels and section headings, with a slightly darker text shade for readability; field borders and icons retain the category accent.
- Kept the dark teal application background and white input surfaces for strong contrast and readability.

## Preserved
- No database schema, SQL, records, Supabase configuration, authentication, permissions, Google Drive behavior, upload paths, PDF/Word export logic, or deployment settings were intentionally changed.

## Validation
- Source edits were checked for expected replacement points and ZIP integrity.
- Flutter analyze/build was not run in this environment. Please run `flutter pub get`, `flutter analyze`, and test the affected forms in Chrome before deployment.
