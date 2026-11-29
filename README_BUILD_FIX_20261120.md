# Build fix — 20 November 2026

This package is based on `Nongchik_Library_Fixed_20261120.zip`.

## Change made
- Fixed the two Dart analyzer compile errors in `lib/services/public_export_service.dart` by removing duplicate `subdistrict` and `details` keys from the `_labels` constant map. Existing Thai labels are retained as the general-purpose labels.
- No Supabase schema, user data, Google Drive files, credentials, or deployment settings were changed.

## Important verification note
The source package was statically checked for duplicate keys in `_labels`. A Flutter SDK was not available in the packaging environment, so `flutter analyze` and `flutter build web` could not be run here. Run those checks locally before deployment.

Warnings and informational analyzer notices in other files were not changed because they are not the two compile errors reported in the supplied analyzer output.
