# Word export image layout fix

Updated only `lib/services/public_export_service.dart` Word export:
- Removed flexbox and object-fit dependencies that Microsoft Word's HTML importer handles inconsistently.
- Uses fixed two-column table cells and fixed image height while preserving natural image aspect ratio.
- Keeps PDF export and other application features unchanged.

Run `flutter pub get`, then test Word export in Chrome/Word. This ZIP has not been built or tested in the user's environment.
