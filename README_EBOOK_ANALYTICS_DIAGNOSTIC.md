# E-book analytics diagnostic update

This update does not change the database schema or existing book records.

Changes:
- Analytics write failures are no longer silently discarded.
- The reader still opens the PDF or external link even if analytics fails.
- A visible diagnostic message is shown when the RPC call fails.
- The browser debug console records the event type, book ID, and error details.
- Admin event-query errors are shown instead of silently rendering empty statistics.

After replacing the project, run:
```powershell
flutter pub get
flutter run -d chrome --dart-define-from-file=config.json
```

Then open a published external-link book. If the event still cannot be recorded, copy the full orange error message shown by the app. Do not share the Supabase URL/key or any secret configuration.
