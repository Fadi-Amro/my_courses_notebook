# Phase 2 Validation Checklist and Results
## Automated Test Results

- [x] flutter analyze — No issues found.
- [x] flutter test — All tests passed (+12).

## Manual Test Results

- [x] Android emulator launches successfully.
- [x] Notebook courses screen displays correctly.
- [x] Session persistence tested.
- [x] Delete operations tested.
- [x] Third test account created and login confirmed.
- [ ] Email confirmation redirect verified on device.
- [ ] Cross-user RLS isolation verified using two authenticated accounts.
- [ ] Storage cross-account denial fully verified.
- [ ] Final GitHub submission.

## Security Verification

- [x] SQL policy catalog inspected.
- [x] Eight public table policies and four Storage policies observed.
- [ ] Actual cross-user database isolation verified.
- [ ] Final security evidence documented.

1. Run `flutter pub get`, `flutter analyze`, and `flutter test`. Record actual output. Local tests exercise UI regressions, not Supabase security.
2. Start the Android emulator and run with the local configuration. First launch should show an email/password screen, not the old demo.
3. In Supabase Authentication > Users, create two distinct confirmed test accounts A and B (use test-only credentials). Keep passwords private. If testing normal signup, use an eligible email/custom SMTP and the configured redirect; verify email and sign in.
4. Sign in as A. Create a course and entries of all five types. Verify the database rows in Table Editor (administrator view). Validate required fields, important date, search, filters and bookmarks. Edit and delete records. Attach a JPEG/PNG/WebP smaller than 2 MiB, open it, edit without replacing it, replace it, then remove it. Verify the private Storage objects and row paths. Delete a course and check its entries are removed.
5. Close and reopen app; the session and data should restore. Log out and log in again; data should persist. Sign in on another device or refresh notebook to confirm server persistence.
6. Sign in as B: A's data should be absent. Create a course as B. Sign out and return to A; B's data should be absent.
7. Test RLS with real client tokens for two different accounts, not administrator SQL editor/service_role. Attempt direct select/update/delete of A's known IDs while authenticated as B (no rows should be visible or changed). Attempt insert with A's user_id and insert into A's course with B's user_id (must be denied by policy/foreign key). Attempt downloading or uploading under A's Storage folder as B (must be denied). Verify anonymous client requests are denied. Do not publish access tokens or passwords.
8. Disconnect internet and attempt refresh/save, then reconnect; check error messages and retry. Record any storage cleanup warnings.
9. Capture screenshots of schema, policies, Auth, Storage and working emulator for the Phase 2 demonstration. Verify there are no local configuration files, passwords or secret keys in the GitHub commit.

## Read-only catalog checks (administrator SQL Editor)

```sql
select tablename, rowsecurity
from pg_tables where schemaname = 'public' and tablename in ('courses','entries');

select schemaname, tablename, policyname, cmd, roles
from pg_policies
where (schemaname = 'public' and tablename in ('courses','entries'))
   or (schemaname = 'storage' and tablename = 'objects' and policyname like 'entry_images_%')
order by schemaname, tablename, policyname;

select id, public, file_size_limit, allowed_mime_types
from storage.buckets where id = 'entry-images';
```

Expected: both tables have RLS enabled, eight public table policies, four storage policies, and a private bucket. These checks verify configuration, not real user isolation; perform step 7 as well.
