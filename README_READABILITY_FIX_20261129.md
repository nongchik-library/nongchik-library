# Readability and Form Layout Fix — 29 Nov 2026

This update is based on the latest NONGCHIK LEARN HUB welcome-page archive.

## Changes
- Improved label contrast and font weight for data-entry fields.
- Increased input vertical padding and standardized floating-label placement to prevent label/border collisions.
- Improved text color and line height in activity and career forms.
- Improved spacing and white/gold contrast for action buttons on the dark teal background.
- Kept menu accent colors, page backgrounds, welcome page, navigation, Supabase integration, Google Drive integration, and existing data logic.

## Safety
- No SQL was run.
- No Supabase or Google Drive data was changed.
- No deployment was performed.

## Local test
Run `flutter pub get`, then `flutter analyze`, then run the app using the same Supabase environment variables and command used for the current working version.
