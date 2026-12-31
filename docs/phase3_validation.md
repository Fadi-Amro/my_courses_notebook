# My Courses Notebook — Phase 3: AI Test Cases

**Project:** Mobile Applications Development\
**Verification dates:** 28–31 December 2026\
**Final observed deployment:** notebook-assistant version 12, ACTIVE (31 December 2026).

## 1. Test environment

- Flutter application running on an Android Studio Pixel 9 Pro emulator.
- Supabase Auth, PostgreSQL, RLS and a deployed Edge Function.
- Google Gemini API; the final observed model identifier was `gemini-helium`.
- Two distinct authenticated test accounts (A and B).
- Non-sensitive sample notes, including **Introduction to Flutter**, **Introduction to SQL**, **SQL Query Basics** and **SQL Query Basics - Summary Retest**.
- Tests performed through the normal app, direct authenticated function requests, read-only SQL checks, and inspection of Edge Function logs. The stale-write test used a temporary edit to a disposable synthetic note, which was restored.

**Status definitions:** Pass = expected behavior observed for that case. Partial = functionality observed but a limitation or incomplete verification remains. The results are manually recorded from the actual test evidence; not every case is an automated Flutter test.

## 2. AI test results

| ID | Test / input | Expected result | Actual result | Status |
| --- | --- | --- | --- | --- |
| AI-01 | Known answer in AI Demonstration Course (AI101): “Who developed Flutter?” | Google, with a reference to Introduction to Flutter. | Returned “Flutter was developed by Google.” and the correct source after a successful retry (30 Dec). | Pass |
| AI-02 | Open the source returned by AI-01. | Navigate to the cited original notebook entry. | Tapping the source opened Introduction to Flutter, with its previously saved content visible. | Pass |
| AI-03 | Ask “What is the capital of Japan?” when not in the notebook. | Indicate insufficient notebook information; no supporting sources. | App displayed “This information was not found in your course notes.” No supporting sources displayed (30 Dec). | Pass |
| AI-04 | Ask “Who developed Flutter?” in AI Scope Test Course (AI102), containing SQL notes only. | Do not answer using another course's notes. | Information-not-found result and no sources (30 Dec). | Pass |
| AI-05 | Ask “What is SQL used for?” in AI102. | Answer based on Introduction to SQL, with that source. | “SQL is a language used to query and manage relational databases.” Source: Introduction to SQL (31 Dec). | Pass |
| AI-06 | Summarize SQL Query Basics; inspect preview. | Generate a summary with main facts and source, without automatic write. | Displayed a summary and the SQL Query Basics source with review controls. The original remained visible when the suggestion was rejected. | Pass (functional) |
| AI-07 | Summarize the separate Summary Retest note with function v12. | Shorter summary, preserving core facts and readable formatting. | 72 words from a 100-word original (v11 had 88); correct source and central topics. Bullets appeared inline, the 50–65% length target was not reached, and “helps prevent” was strengthened to “prevents.” | Partial (quality) |
| AI-08 | Reject the summary for SQL Query Basics. | Original content remains unchanged. | Reopened the note and found its original four paragraphs and visible title/type/date unchanged. | Pass |
| AI-09 | Organize SQL Query Basics. | Structured suggestion with headings/bullets, source and review controls, without automatically saving. | Preview included Overview of SQL, Retrieving Data, Modifying Data and Database Keys, with separate bullet lines and correct source. Approve & save and Reject were available. | Pass |
| AI-10 | Approve the organized SQL Query Basics suggestion. | Save the approved content and show it when reopening; preserve the visible entry metadata. | App reported “AI changes saved successfully.” Reopened entry displayed organized content. Read-only SQL returned one row, content length 770 characters, 16 newline characters. Visible title/type/date remained unchanged. | Pass |
| AI-11 | Change Introduction to SQL after a preview but before approving it. | Refuse stale suggestion rather than overwrite the newer content. | Approval conflict was shown; read-only SQL returned `content_preserved = true`. Original sample content was restored afterwards and reopened in the app. | Pass |
| AI-12 | Keep privacy confirmation unchecked in Ask AI and Summarize note. | Generation controls disabled; disclosure identifies external provider. | New privacy disclosure visible on both screens; checkbox unchecked and generation buttons disabled. Checking/unchecking also enabled/disabled Ask AI in an earlier test. No request needed for the screen checks. | Pass |
| AI-13 | Send authenticated `ask` request with `approved_non_sensitive: false`. | HTTP 400 before Gemini generation. | HTTP 400. No Gemini call logged for the direct-test interval. | Pass |
| AI-14 | Trigger naturally occurring upstream service failure and retry. | Friendly error, no crash; allow later retry. | Gemini HTTP 503 observed twice on 30 Dec. The app showed temporary unavailability. A later retry correctly answered the Flutter question and showed its source. | Pass |
| AI-15 | Reach the app's daily quota through normal testing. | Refuse more generation, show a friendly message, do not overwrite notes. | 10/10 reservations shown for 30 Dec UTC, with a friendly limit error. Previously observed a limit error on a note operation as well. | Pass |
| AI-16 | Continue the next UTC day without resetting the counter. | New day's requests counted independently. | 31 Dec SQL checks reported 2, then 4, then 6 requests used. Last observation: 6/10 used, 4 remaining. No manual reset required. | Pass |
| AI-17 | Attempt summary while interrupting connectivity. | Graceful error; original note preserved. | App showed temporary unavailability; reopening Introduction to Flutter showed unchanged content. Logs nevertheless show Gemini and function HTTP 200; this is not proof of a fully offline request. Exact app error cause unconfirmed. | Partial (offline verification) |

For AI-03 and AI-04, the result and absence of source controls were observed in the UI; the raw JSON flag was not independently recorded in those tests. For AI-10, the database content and visible metadata were checked, but every possible metadata field or attachment combination was not independently retested.

## 3. Authentication and course-scope checks

| Request | Expected HTTP status or behavior | Observed result |
| --- | --- | --- |
| Unauthenticated retrieval | 401 | 401 |
| Account A retrieves its own course | 200 | 200 |
| Account B retrieves its own course (earlier test) | 200 | 200 |
| Account A retrieves Account B's course | 404 | 404 |
| Account A requests summarize using an entry from a different course | 404 | 404 |
| Account A requests organize using an entry from a different course | 404 | 404 |
| Account B retrieves Account A's course | 404 | 404 |
| Account B asks about Account A's course | 404 | 404 |
| Account B summarizes Account A's entry | 404 | 404 |
| Account B organizes Account A's entry | 404 | 404 |
| Invalid course UUID | 400 | 400 |
| Unsupported HTTP method, authenticated request | 405 | 405 |
| Account B opens its course list in the mobile app | Account A's course not accessible | Account A's course not visible/accessed |

The eight direct-request checks after the final scope review (own retrieve, wrong-course summarize/organize, false consent, and Account B's four foreign-course operations) returned the expected results, with no Gemini calls logged during the test interval. The earlier authentication/method checks also passed. These cases demonstrate the tested course/account boundaries; they do not constitute an exhaustive access-control audit.

## 4. Code and deployment checks

| Check | Expected | Latest observed |
| --- | --- | --- |
| Deno format | Source formatted | Completed (31 Dec). |
| Deno type check | Exit code 0 | Exit code 0 (31 Dec). |
| Supabase Edge Function deployment | Function active | Version 12, ACTIVE; updated at 10:04:39 UTC on 31 Dec. |
| Flutter format | Both privacy-edited screens formatted | Two files formatted (31 Dec). |
| `flutter analyze` | No issues | No issues found, 30.8 seconds (31 Dec). |
| `flutter test` | Existing tests pass | 12/12 passed, approximately 9 seconds (31 Dec). |
| Ignore local secrets/cache | Tested local configurations ignored and not tracked | Checked `supabase.local.json`, environment files and Supabase temporary cache. Preliminary secret-pattern scan returned no matches. Review the actual staged files before publication. |

The Flutter tests are regression checks for existing application behavior and data/model logic; 12 passing tests does not mean every live AI scenario is automated. Version 12 was a targeted summarization-prompt change from version 11. The before/after comparison showed the intended prompt change only; live note approval, conflict and scope tests were performed earlier in the same Phase 3 validation sequence.

### Live API evidence

The final Edge Function log inspection showed two recent successful requests to Gemini:
- Provider HTTP 200, 63.107 seconds; Edge Function POST HTTP 200.
- Provider HTTP 200, 28.945 seconds; Edge Function POST HTTP 200.

The logs included the configured model identifier and elapsed time. This verifies real external AI use at those times; the database provides the notebook context and Gemini generates the response. It does not guarantee that every response is accurate, and does not explain the client-side error in AI-17.

A read-only quota check used during the tests:

```sql
SELECT
    (now() AT TIME ZONE 'UTC')::date AS usage_day,
    COALESCE((
        SELECT request_count
        FROM public.notebook_ai_daily_usage
        WHERE usage_day = (now() AT TIME ZONE 'UTC')::date
    ), 0) AS requests_used;
```

Use this in the project SQL Editor with appropriate administrator access to inspect the application's shared reservation count. It is not the provider's billing or token counter.

## 5. Requirement coverage and remaining checks

| Professor's Phase 3 requirement | Implementation / evidence |
| --- | --- |
| Secure Edge Function and LLM integration | Authenticated requests, RLS-backed course retrieval, provider secret on server, real live logs, access-isolation checks. |
| Question answering from stored notes | Known-answer, outside-knowledge and same-account course-scope cases passed. |
| Ask about selected course or all courses | Selected-course mode implemented and tested. Separate all-course AI scope not implemented. |
| Sources and navigation | Displayed correct source and opened the original entry. |
| Summarization and organization | Both generate reviewable suggestions; summary quality limitations recorded. |
| Explicit approval | Rejection preserved original; approved organization persisted; stale-content conflict prevented overwrite. |
| Loading and graceful failure | Busy and error UI implemented; real provider unavailability and daily limit observed. Complete offline scenario not independently established. |
| Free-tier safeguards | Shared daily usage by UTC date, input limits, explicit non-sensitive sample confirmation and server-held key. |
| Final source, setup instructions and demonstration | Local source and deployed backend exist; setup and test results are documented here. Final staged review, source publication and professor submission remain pending. |

The Phase 2 verification checklist remains in [phase2_validation.md](phase2_validation.md). Before the final demonstration, use that checklist to verify the ordinary login/session, CRUD, bookmarks, search/filtering, dates and attachments flows as needed. Additional edge cases such as a session/account change during an in-flight AI request and all attachment/metadata variants have not been exhaustively rechecked in this final AI sequence.

## References

- Course assignment: *My Courses Notebook*, sections 3, 5.3–5.4, 6 and 7.
- [Phase 3 architecture and setup](phase3_ai.md)
- [Phase 2 database documentation](phase2_database.md)
- [Phase 2 validation](phase2_validation.md)
- Primary verification evidence: Flutter terminal output, Android emulator screenshots, direct function status results, Supabase SQL query results and Supabase Edge Function logs, 28–31 December 2026.
