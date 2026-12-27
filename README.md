# My Courses Notebook — Phase 2

University Flutter project. The Phase 1 notebook screens are retained, but the production app now uses Supabase Auth, PostgreSQL and a private Storage bucket. The local Hive store remains only as a test implementation. Existing local demo profiles and their data are not automatically migrated into the cloud.

## Setup (Android / Windows)

1. Install Flutter and Android SDK; use JDK 17 with the original Android Gradle setup. Start an Android emulator.
2. Use the existing Supabase project, or create a project and run `supabase/migrations/20261224000000_phase2_schema.sql` **once** in an empty project. Do not rerun it in an already configured project.
3. In Authentication > URL Configuration, add `mycoursesnotebook://login-callback/` to the redirect URL allowlist. Keep email confirmation enabled. For the initial demo, a project administrator can create a confirmed test user from Authentication > Users. For regular public sign-ups with email verification, configure custom SMTP; the built-in email sender has team-only and rate-limit restrictions.
4. Copy `supabase.local.example.json` to `supabase.local.json`; fill in the project's publishable key and URL. Never use a secret or service_role key. The local configuration file is ignored by Git. Publishable credentials are embedded in the client build, so RLS, not secrecy of the publishable key, protects data.
5. From the directory with `pubspec.yaml`:

```powershell
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d emulator-5554 --dart-define-from-file=supabase.local.json
```

Replace the device ID if necessary. For another build, pass the same `--dart-define-from-file` flag. The supplied lockfile is the Phase 1 baseline; `flutter pub get` updates it for the new dependencies.

## Phase 2 architecture

- `lib/data/supabase_notebook_store.dart`: session listener, server reads and CRUD, serialized changes, authenticated image upload/download/removal.
- `lib/data/notebook_store.dart`: common store interface and Phase 1 local test implementation.
- `lib/models.dart`: UUID identifiers, JSON mappings, private image paths. Base64 exists only in the test implementation and as transient selected-image data before upload.
- `lib/main.dart`: Supabase initialization, startup/session loading and retry UI.
- `lib/screens/` and `lib/ui/`: retained notebook UI with real login, password validation, refresh and authenticated image previews.
- `supabase/migrations/`: SQL schema and RLS/storage policies.
- `docs/phase2_database.md`: database relationships and security notes.
- `docs/phase2_validation.md`: live verification checklist.

## Verification status

This source is an integration candidate. Flutter SDK was unavailable in the preparation environment; compilation, automated tests and live Supabase behavior must be verified locally before submission. Original Phase 1 widget and store tests remain as regression tests with a local fake store; they do not verify the live backend. The new serialization tests check the cloud data shape. Follow the live two-account checklist in `docs/phase2_validation.md`.

## References

- https://supabase.com/docs/guides/getting-started/quickstarts/flutter
- https://supabase.com/docs/guides/database/postgres/row-level-security
- https://supabase.com/docs/guides/storage/security/access-control
- https://supabase.com/docs/guides/auth/auth-smtp
