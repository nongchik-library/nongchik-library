# NONGCHIK LEARN HUB – Map Integration Fix (29 Nov 2026)

## Change
- Added `ห้องสมุดประชาชนอำเภอหนองจิก` to the category filters and category summary on the source map page.
- Loads approved and publicly published rows from `public_library_items`.
- Reads GPS coordinates from the `details` JSON fields `latitude` and `longitude` (the library editor stores its detailed fields in this JSON column), with top-level coordinate fallback for compatibility.
- Uses the library teal marker and shows a detail dialog when the marker is tapped.
- Existing data categories, tables, approval behavior, and stored records are not modified.

## Important
- A library record appears on the map only after Admin approves/publishes it and valid Latitude and Longitude values are saved in the library form.
- No SQL migration is required; this change reads the existing `public_library_items` and `details` fields.
- This environment does not have Flutter/Dart SDK, so `flutter analyze` and `flutter build web` could not be run here. Please run them locally before deployment.
