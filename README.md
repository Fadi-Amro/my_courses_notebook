# My Courses Notebook — Phase 3

University Flutter project for managing personal course notebooks. The application combines the Phase 1 notebook screens, the Phase 2 Supabase backend and the Phase 3 AI assistant.

Students can manage courses and entries, search and filter notes, bookmark entries, view important dates and attach images. The AI assistant supports questions about a selected course, note summaries and note organization. The ordinary notebook features remain available without AI.

The app uses Supabase Auth, PostgreSQL and a private Storage bucket. The local Hive store remains only as a test implementation. Existing local demo profiles and their data are not automatically migrated into the cloud.

## Setup (Android / Windows)

1. Install Flutter and Android SDK; use JDK 17 with the original Android Gradle setup. Start an Android emulator.
2. Use the existing configured Supabase project. For a fresh project, apply these migrations in order **once**: `supabase/migrations/20261224000000_phase2_schema.sql` and `supabase/migrations/20261228033210_phase3_ai_quota.sql`. Do not rerun these migrations on a project where they have already been applied.
3. In Authentication > URL Configuration, add `mycoursesnotebook://login-callback/` to the redirect URL allowlist. Keep email confirmation enabled. For the initial demo, a project administrator can create a confirmed test user from Authentication > Users. For regular public sign-ups with email verification, configure custom SMTP; the built-in email sender has team-only and rate-limit restrictions.
4. Copy `supabase.local.example.json` to `supabase.local.json`; fill in the project's publishable key and URL. Never use a secret or service_role key. The local configuration file is ignored by Git. Publishable credentials are embedded in the client build, so RLS, not secrecy of the publishable key, protects data.
5. For a new backend, configure the server-side `GEMINI_API_KEY` secret and deploy the `notebook-assistant` Edge Function. See [Phase 3 AI setup](docs/phase3_ai.md). The existing configured project already has an active function; do not redeploy it simply to launch the app.
6. From the directory with `pubspec.yaml`:

```powershell
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d emulator-5554 --dart-define-from-file=supabase.local.json
```

Replace the device ID if necessary. For another build, pass the same `--dart-define-from-file` flag.

## Phase 2 architecture

- `lib/data/supabase_notebook_store.dart`: session listener, server reads and CRUD, serialized changes, authenticated image upload/download/removal.
- `lib/data/notebook_store.dart`: common store interface and Phase 1 local test implementation.
- `lib/models.dart`: UUID identifiers, JSON mappings, private image paths. Base64 exists only in the test implementation and as transient selected-image data before upload.
- `lib/main.dart`: Supabase initialization, startup/session loading and retry UI.
- `lib/screens/` and `lib/ui/`: retained notebook UI with real login, password validation, refresh and authenticated image previews.
- `supabase/migrations/`: SQL schema and RLS/storage policies.
- `docs/phase2_database.md`: database relationships and security notes.
- `docs/phase2_validation.md`: live verification checklist.

## Phase 3 architecture

Flutter sends authenticated requests to the Supabase `notebook-assistant` Edge Function. The function retrieves authorized notebook entries using RLS, reserves a daily request allowance and sends bounded text to the Gemini API. The app displays the result and validated source references.

- `lib/data/ai_assistant_service.dart`: authenticated AI service requests.
- `lib/screens/ai_assistant.dart`: selected-course questions, answers, source navigation and privacy confirmation.
- `lib/screens/ai_note_review.dart`: summary and organization previews, approval/rejection and save feedback.
- `supabase/functions/notebook-assistant/index.ts`: authentication, scoped retrieval, input validation, Gemini interaction and source mapping.
- `supabase/migrations/20261228033210_phase3_ai_quota.sql`: shared daily quota and reservation function.

AI changes do not replace a note automatically. The student reviews the original and proposed content before approving a save. The save operation checks the original content to help prevent stale previews from overwriting later edits.

### Privacy and limitations

The AI screens require confirmation that the notes and question contain no sensitive, personal or confidential information. Use only approved non-sensitive sample content because notebook text is sent to Google Gemini. The Gemini API key remains on the server; never include it in the app or repository.

The internal quota is 10 request reservations per UTC day across the project, and a failed provider call can consume an allowance. Provider availability and quotas may vary. Questions are scoped to the selected course; a separate all-courses AI question mode is not implemented. AI suggestions may contain errors and must be reviewed before saving.

## Documentation

- [Phase 2 database design and security](docs/phase2_database.md)
- [Phase 2 validation](docs/phase2_validation.md)
- [Phase 3 AI architecture, setup and demonstration](docs/phase3_ai.md)
- [Phase 3 AI test cases and observed results](docs/phase3_validation.md)

## Verification status

The latest local checks on 31 December 2026 reported:

- `flutter analyze`: no issues found.
- `flutter test`: all 12 tests passed.
- Deno formatting and type check: succeeded.
- Supabase Edge Function: version 12 observed ACTIVE in the existing configured project.

Live Android emulator and backend tests demonstrated notebook-grounded answers, missing-information handling, course/account isolation, clickable source references, note previews, rejected and approved edits, conflict protection, and graceful error/limit messages. Supabase logs showed actual Gemini API calls.

The automated Flutter tests are regression tests; they do not replace live backend verification. See the validation documents for the exact test cases, results and remaining limitations, including deferred AI output-quality improvements and the incomplete offline test.

## References

- https://supabase.com/docs/guides/getting-started/quickstarts/flutter
- https://supabase.com/docs/guides/database/postgres/row-level-security
- https://supabase.com/docs/guides/storage/security/access-control
- https://supabase.com/docs/guides/auth/auth-smtp
- https://supabase.com/docs/guides/functions
- https://ai.google.dev/gemini-api/terms
