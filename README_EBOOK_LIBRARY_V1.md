# Nongchik Learn Hub – E-book Library V1

This package adds an E-book library to the tested Modern Learning Hub font version. It is a separate working copy; the previously tested project folder is not changed.

## Included

- Public E-book library entry in the public learning portal.
- Virtual bookshelf: up to five shelves on the initial view, five books per shelf (25 books); a “ดูเพิ่มเติม” control shows the remaining approved books.
- Search by title, author, and description; filter by category.
- Two source types: uploaded PDF or an external E-book URL.
- Book details, online reading, and PDF download for uploaded books.
- Staff submission creates a `pending` record. Only an Admin can approve, reject, or delete. Only `approved` books appear publicly.
- Anonymous per-book analytics: reading opens, unique visitors, downloads, and external-link clicks.
- Admin statistics can be filtered by day, month, calendar quarter, Thai fiscal year, or a custom date range.
- PDF and cover files use the existing Supabase `drive-upload` Edge Function and Google Drive folder structure. PDF upload limit follows the existing Edge Function limit of 25 MB; cover limit is 10 MB in the app.

## Supabase setup (one time)

1. Open Supabase Dashboard → SQL Editor.
2. Run `SUPABASE_EBOOK_LIBRARY_MIGRATION.sql` once.
3. The migration creates `public.ebooks`, `public.ebook_events`, row-level security policies, and the `record_ebook_event` RPC.
4. Do not rerun the previous visitor analytics migration; this E-book migration is separate and does not modify existing visitor analytics tables.

## Google Drive requirements

- Uses the existing `drive-upload` and `drive-image` Edge Functions.
- Google Drive OAuth secrets and root folder settings must already work in the current Learn Hub project.
- The Edge Function currently sets uploaded files to “anyone with the link: viewer” on a best-effort basis. Public preview/download requires that Drive permission to succeed.
- No Edge Function redeployment is included or required by this Flutter-only change, assuming the existing functions are deployed and working.

## Run locally

From the project folder containing `pubspec.yaml`:

```powershell
flutter pub get
```

Copy `config.json` from the known working Modern Learning Hub project folder into this new project folder. Do not share or paste the contents of `config.json`.

```powershell
flutter run -d chrome --dart-define-from-file=config.json
```

## First test sequence

1. Open the public portal and choose “ห้องสมุด E-book”. It should show an empty bookshelf until a book is approved.
2. Sign in as a teacher/staff account and open “จัดการห้องสมุด E-book”.
3. Add one small PDF with a cover image. It should be stored in Drive folders `E-book/ไฟล์หนังสือ` and `E-book/ปกหนังสือ`, then appear as pending.
4. Add one external E-book URL. It should also appear as pending.
5. Sign in as Admin and approve both books.
6. Return to the public portal. Only approved books should appear. Test the cover, detail sheet, online read, and PDF download.
7. Open each book more than once and test the Admin statistics. Views, unique visitors, downloads, and external clicks are separate counters.
8. Confirm teacher accounts cannot approve or delete books, and public users cannot see pending/rejected books.

## Important implementation notes

- Online reading opens the Google Drive preview page for uploaded PDFs, or the external source URL for linked books, in a browser tab. Download is offered for uploaded PDFs only.
- For external books, the system counts a click to the source URL; it cannot verify reading completion or time spent on the external website.
- Anonymous unique visitors are browser/device based. The same person using another browser or device may be counted separately.
- The Admin statistics in V1 are available inside “จัดการห้องสมุด E-book”; they are separate from the existing general website visitor report.
- This package has not been compiled in the user's Windows Flutter environment. Run `flutter analyze` and `flutter run` locally before production deployment. No production deployment is performed by this package.
