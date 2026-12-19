# Nongchik Library – Direct Share Detail Fix

This package is based on the project ZIP supplied for this update.

Included changes:
- `lib/main.dart`: checks `share_table` query parameter before login/home routing and opens `PublicShareLandingPage` for shared public links.
- `lib/pages/ebook_library_page.dart`: keeps E-book analytics best-effort and suppresses disruptive analytics error banners while preserving event recording attempts.

Use this as a complete project folder. Keep your local `config.json` private; it is excluded from Git. Build with:

```powershell
flutter pub get
flutter build web --release --base-href "/nongchik-library/" --dart-define-from-file=config.json
```
