# My Courses Notebook — Phase 3: AI Integration

**Project:** Mobile Applications Development\
**Last verified:** 31 December 2026

## 1. Purpose

Phase 3 extends the existing Flutter and Supabase notebook with three AI tools:

- **Ask AI:** Ask a question about the selected course notebook and open the source entries.
- **Summarize with AI:** Generate a shorter version of a selected note for review.
- **Organize with AI:** Generate a structured version of a selected note for review.

The ordinary notebook features remain available independently of the AI service.

## 2. Architecture

```text
Flutter (authenticated student)
    |
    v
Supabase Edge Function: notebook-assistant
    |                         |
    |                         +--> PostgreSQL: authorized course/entry data
    |                              and daily AI quota
    v
Google Gemini API (bounded notebook text and question/task)
    |
    v
Validated structured result and source references
    |
    v
Flutter (display answer or review suggestion)
    |
    +--> Approved note changes only --> Supabase PostgreSQL
```

The database provides the original notebook information. Gemini generates the answer or suggested revision; the app does not simply retrieve a previously stored answer. The deployed function was observed making successful live Gemini API calls.

### Main files

| File | Responsibility |
| --- | --- |
| `lib/screens/notebook.dart` | Entry point for the selected-course AI assistant. |
| `lib/screens/ai_assistant.dart` | Question, privacy confirmation, loading/error states, answer and clickable sources. |
| `lib/data/ai_assistant_service.dart` | Authenticated requests to the Edge Function. |
| `lib/screens/entry_details.dart` | Entry-level AI tools and navigation. |
| `lib/screens/ai_note_review.dart` | Original note, generated suggestion, explicit approval/rejection and save feedback. |
| `supabase/functions/notebook-assistant/index.ts` | Authorization, input validation, bounded retrieval, Gemini integration, quota reservation and validated response. |
| `supabase/migrations/20261228033210_phase3_ai_quota.sql` | Shared daily request counter and quota-reservation function. |

The Phase 2 database design and security policies are described in [phase2_database.md](phase2_database.md).

## 3. Request handling

The Edge Function accepts authenticated POST requests. The main operations are:

| Action | Purpose |
| --- | --- |
| `retrieve` | Return authorized course and entry metadata without calling Gemini. |
| `ask` | Answer a question using notes from one authorized course. |
| `summarize` | Summarize the specified entry belonging to the selected course. |
| `organize` | Reorganize the specified entry belonging to the selected course. |

For AI operations:

1. Validate the authenticated user, selected course, action and relevant inputs.
2. Require explicit confirmation that the content contains no sensitive, personal or confidential information.
3. Query the selected course and permitted entries using the authenticated user's Supabase client and Row Level Security (RLS).
4. Return an empty-information result or input error where appropriate, before calling the provider.
5. Limit questions to 500 characters, requests to at most 30 notes, and the combined serialized notebook context and question to 30,000 characters.
6. Reserve one request from the project's daily AI allowance.
7. Send the task, text content and temporary source numbers to Gemini. The database identifiers, note titles as separate fields, account details and attachments are not included in the normal provider payload.
8. Validate the structured response, map valid source numbers back to authorized entries, and return the answer or suggestion with sources.

The model is instructed to use only supplied information and acknowledge missing information. This is a prompt-based grounding approach, not a guarantee that every generated sentence is accurate. Source references identify the supplied notes, not external websites.

## 4. Security, privacy and cost

- Users must authenticate with Supabase Auth; ownership and RLS restrict course and entry access. Phase 2 storage policies also protect private attachments.
- The provider API key (`GEMINI_API_KEY`) is an Edge Function secret, not a Flutter setting or a repository file.
- Ordinary course and entry reads use the user-context database client. Administrative database access is used only for reserving the AI quota.
- Course and entry identifiers are validated. A requested entry must belong to the selected authorized course.
- The user must confirm non-sensitive content before generation. Both AI screens explain that text is sent to Google Gemini. This confirmation is not automatic sensitive-data detection; use only approved non-sensitive sample notes.
- The app has a shared limit of 10 AI request reservations per UTC day across the project. The quota is reserved before the provider call, so a failed request can consume an allowance. Provider-side limits are separate.
- The code requests `store: false` when invoking Gemini. This option is not a guarantee of zero provider retention or of confidentiality; follow the provider's current terms and use only safe sample content.
- Keep the local configuration, environment files and credentials out of Git. A publishable Supabase key is not a service-role key; RLS still provides access control.
- Failed requests, unavailable service, quota exhaustion and invalid results return errors rather than silently substituting a fabricated answer.

### Review and save protection

Summarization and organization produce a preview; the AI function does not update the entry. **Reject** leaves the original content unchanged. **Approve & save** is the explicit update action. The recorded update logic changes the content and checks the entry ID, course ID, owner ID and original content before saving. This helps prevent a stale preview from overwriting a note that was edited while the preview was open. It is a content conflict check, not a general revision-history system.

## 5. Setup and run (Windows / Android)

### Existing configured project

The tested Supabase project already has the Phase 2 schema and Phase 3 quota migration applied. The AI function was deployed and listed as **ACTIVE, version 12**, on 31 December 2026 (10:04:39 UTC). Do not repeat schema migrations or reset the daily counter simply to run the demonstration.

1. Install Flutter, Android SDK and the project's required JDK; start your Android emulator.
2. Use the existing Supabase project or follow the new-project instructions below.
3. Copy `supabase.local.example.json` to `supabase.local.json` if the local file does not exist. Use the correct project URL and publishable key:

```json
{
  "SUPABASE_URL": "https://YOUR_PROJECT_REF.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "YOUR_PUBLISHABLE_KEY"
}
```

4. From the directory containing `pubspec.yaml`, run:

```powershell
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d emulator-5554 --dart-define-from-file=supabase.local.json
```

Replace the emulator ID if necessary. Leave the local configuration out of the repository.

### New Supabase project or Edge Function deployment

For a fresh backend, follow the existing [Phase 2 setup instructions](../README.md), including Auth configuration, database schema, RLS and private Storage. Then apply `supabase/migrations/20261228033210_phase3_ai_quota.sql` once to that backend. Use the existing migration files in order; do not replay them on a project already configured.

Set the `GEMINI_API_KEY` secret for the new project's Edge Function using Supabase's secret management. Obtain your own authorized Gemini API key and never commit it or place it in the mobile configuration. The model identifier in the tested function is `gemini-helium`; its availability and free-tier access depend on the provider/account. Check that the provider offers the configured model before a demonstration; paid billing is not required by the assignment.

With the Supabase CLI installed through npx, sign in and link the local directory to the intended project if it is not already linked. Before deployment, confirm the linked project is the correct target. The following commands validate the Edge Function locally (Deno installed), then deploy it and list functions:

```powershell
deno fmt .\supabase\functions\notebook-assistant\index.ts
deno check --config .\supabase\functions\notebook-assistant\deno.json .\supabase\functions\notebook-assistant\index.ts
npx.cmd supabase functions deploy notebook-assistant --use-api
npx.cmd supabase functions list
```

Deployment is a backend change and is only needed when installing or updating the function. Consult the linked project and CLI options before confirming a deployment. No deployment is necessary merely to launch the app against the existing active function.

## 6. Demonstration plan

Use a test account and non-sensitive synthetic or public course notes only.

1. Open the AI Demonstration Course containing the note **Introduction to Flutter**.
2. Open Notebook Assistant. Ask “Who developed Flutter?” after confirming the privacy statement. Show the answer and tap the cited note.
3. Show a separate course containing only SQL notes. Ask a question about Flutter that is not covered in that course; show the information-not-found result.
4. Open an expendable SQL note. Generate a summary, review the original and proposal, and reject it. Reopen the note to show that the original was not replaced.
5. Generate an organized version of a sample note. Review it, approve it, then reopen it to show persistence.
6. Explain the usage limit and show saved failure-handling evidence rather than intentionally exhausting the quota.

Check remaining allowance before any live generation. The demonstration can use existing captured results if the provider is unavailable or the quota is exhausted.

## 7. Scope and limitations

- The assistant is intentionally scoped to the selected course. A separate all-courses AI question mode is not implemented. The normal Important Dates screen remains available across courses.
- Large notebooks beyond the context limits require smaller input/scope; there is no semantic search or embedding pipeline.
- AI answers and suggestions can contain mistakes or formatting problems. The latest summary retest produced a shorter result but did not meet the preferred compression target and displayed inline bullets. Further answer-quality tuning is deferred.
- The provider may respond slowly, return errors, change its free-tier availability or exhaust quota.
- The application is designed to remain useful without AI. A client error while connectivity was interrupted was observed, but complete offline operation and the exact cause of that error were not established by the test.

See [phase3_validation.md](phase3_validation.md) for expected and observed results. These results are recorded from local terminal output, emulator tests, Supabase SQL results and Edge Function logs; they are not a claim of exhaustive automated coverage.

## References

- Course assignment: *My Courses Notebook*, sections 3, 5.3–5.4, 6 and 7.
- [Phase 2 database design](phase2_database.md) and [Phase 2 validation](phase2_validation.md).
- [Supabase Flutter setup](https://supabase.com/docs/guides/getting-started/quickstarts/flutter)
- [Supabase Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security)
- [Supabase Edge Functions](https://supabase.com/docs/guides/functions)
- [Google Gemini API terms](https://ai.google.dev/gemini-api/terms)
