# E-book Bookshelf Layout Update — 1 December 2026

- Updated the public E-book bookshelf to arrange book covers in a responsive centered grid on each wooden shelf.
- Desktop displays up to five books across; tablet and mobile layouts adapt to narrower widths.
- Removed horizontal scrolling within each shelf so covers and titles remain visible together.
- Preserved existing book data loading, cover URL handling, detail dialog, reading, and download actions.
- No Supabase schema, Google Drive configuration, or credentials were changed.

Run with the project's existing configuration:
`flutter run -d chrome --dart-define-from-file=config.json`
