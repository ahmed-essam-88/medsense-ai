# MedSense AI

Educational health companion for Android (Flutter). Arabic and English (RTL), light and dark.
**Not a medical device. It does not diagnose, prescribe or replace a doctor.**

## What works
- Email sign-in (Firebase Auth) or guest mode, onboarding, optional app lock (phone screen lock)
- Health records (BP, glucose, weight, heart rate, temperature, SpO2...) with analytics charts and history
- Lab report analyzer: PDF/JPG/PNG, read on the phone (PDF text, or ML Kit OCR), you review and confirm every value; "above/below" only versus the range printed on the report; report comparison (never converts units)
- Rule-based health assistant (glossary + your own data + doctor-question lists; urgent symptoms point to 123)
- Medicines with local reminders and dose log, appointments with reminders
- Emergency page (123/122/180 dial buttons, allergies, blood type, contacts), PDF export (report, doctor-visit summary), BMI calculator, test guide
- Data export (JSON), delete data, delete account

## Honest limits
- No FastAPI/PostgreSQL backend and no admin dashboard: they need always-on hosting, which is not free. All data lives on the phone (SQLite, not additionally encrypted).
- The assistant is rule-based, not a language model.
- OCR is Latin-script ML Kit; Arabic-only reports are not read well. Always verify values.
- Reminders are local notifications; no push, no wearables.
- Not yet tested on a real device.

## Build
CI (`.github/workflows/build.yml`) builds a release APK and publishes it under Releases. Firebase keys come from repo secrets `FB_API_KEY, FB_APP_ID, FB_PROJECT_ID, FB_SENDER_ID` passed as `--dart-define` (see `.env.example`).
Local: `flutter pub get && flutter test && flutter build apk --release --dart-define=FB_API_KEY=... `

See `docs/` for architecture, privacy, and testing notes.
