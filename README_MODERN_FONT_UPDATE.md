# Nongchik Learn Hub — Modern Font Update

Font system update:
- Kanit: headings, display titles, app bar and emphasis.
- Prompt: general UI, navigation, buttons and default app typography.
- Sarabun: long-form content and PDF body typography.
- Added static regular/medium/semibold/bold TTF files for all three families.
- Updated Flutter font declarations in pubspec.yaml.
- Updated PDF font loading in visitor analytics, activity reports, community/career reports and public exports.
- Updated Word/HTML and spreadsheet font-family declarations where those exports are generated.
- Existing data schema and Supabase configuration are unchanged. Keep your own config.json outside the ZIP and copy it into the extracted project folder.

Important:
- This source ZIP has been updated programmatically, but a Flutter build and visual regression test have not been run in this environment.
- Please run `flutter pub get`, then `flutter analyze`, then `flutter run -d chrome --dart-define-from-file=config.json`.
- Check PDF and Word output on the user's machine. Word HTML exports may use local fallback fonts if Microsoft Word does not have the Google Fonts installed; the PDF files embed their TTF fonts.
