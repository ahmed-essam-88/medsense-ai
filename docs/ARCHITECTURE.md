# Architecture
Flutter + Riverpod. `lib/core` (theme, i18n, settings, auth, widgets), `lib/data` (SQLite per user, rules, glossary, assistant, parser, OCR, PDF, notifications), `lib/features` (screens).
Auth: Firebase Auth (email/password). Health data: local SQLite, one DB file per uid. OCR: on-device (PDFium text, ML Kit). PDF: pages drawn with TextPainter so Arabic is shaped.
## API / backend
None. The requested FastAPI/PostgreSQL service and admin dashboard are not built because free hosting is not always-on. A future backend would need its own repo folder and hosting.
## Privacy and limits
Health data never leaves the phone. Only email and password go to Firebase. Flags compare only with the report's printed range. No unit conversion. Urgent symptom keywords answer with emergency numbers.
## Testing
`flutter test` covers the parser, range status, BMI, urgent detection and assistant. UI and OCR were not tested on a device.
## Deployment
Push to main: CI analyzes, tests, builds the APK and creates a GitHub release.
