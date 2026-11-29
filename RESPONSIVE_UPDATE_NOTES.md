# Responsive update notes

This source package contains a mobile/tablet responsive improvement for the Nongchik Library dashboard.

Changes:
- On narrow screens, the wide “ตำบลไหนเพิ่มข้อมูลอะไรแล้วบ้าง” matrix is replaced by readable subdistrict cards.
- Each card shows the number of categories with data, progress, and per-category counts without requiring horizontal scrolling.
- The donut chart becomes a vertical layout on phones and tablets so its legend is not clipped off-screen.
- Dashboard action buttons are slightly more compact on small screens.
- The existing Supabase logic, routes, and GitHub Pages workflow are retained.

Important:
- `.dart_tool` and `build` are intentionally excluded from this source archive.
- The source was reviewed, but a Flutter build could not be run in this environment. Please run `flutter pub get` and `flutter build web --release --base-href "/nongchik-library/"` in your local Flutter setup before publishing.
