# Public E-book page layout update

- The public portal now shows a dedicated gold E-book entry directly after the YouTube section and before the learning map.
- Selecting the entry opens the existing `EbookLibraryPage`, retaining its search, category filter, published-book count, empty state, book covers, reading and download actions.
- Removed the duplicate E-book tile from the general learning-menu grid.
- No Supabase schema, Google Drive configuration, or book records were changed.

Run from the project folder:

```powershell
flutter pub get
flutter run -d chrome --dart-define-from-file=config.json
```
