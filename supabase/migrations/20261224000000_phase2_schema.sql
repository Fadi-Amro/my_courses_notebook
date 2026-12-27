-- My Courses Notebook | Phase 2
-- Initial migration for a new Supabase project. Run once in SQL Editor.
-- Source: Phase 1 lib/models.dart, lib/ui/theme.dart, and entry/course forms.
-- The Flutter app must use UUIDs for new course and entry identifiers.

begin;

-- Supabase Auth manages auth.users. No password is stored in public tables.
-- Display names will be supplied via Auth user metadata at registration.

create table public.courses (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null default auth.uid()
        references auth.users(id) on delete cascade,
    name text not null check (char_length(btrim(name)) between 1 and 100),
    code text not null check (char_length(btrim(code)) between 1 and 25),
    instructor text not null default '' check (char_length(instructor) <= 100),
    description text not null default '',
    color integer not null default 0 check (color between 0 and 5),
    icon integer not null default 4 check (icon between 0 and 11),
    -- Required for the composite foreign key in entries.
    unique (id, user_id)
);

create table public.entries (
    id uuid primary key default gen_random_uuid(),
    course_id uuid not null,
    user_id uuid not null default auth.uid(),
    title text not null check (btrim(title) <> ''),
    content text not null check (btrim(content) <> ''),
    type text not null check (type in
        ('lecture', 'date', 'announcement', 'resource', 'general')),
    created_at timestamptz not null default now(),
    event_date date,
    is_bookmarked boolean not null default false,
    -- Private storage object path, not a public URL or Base64 data.
    image_path text,
    constraint entries_owned_course_fk foreign key (course_id, user_id)
        references public.courses(id, user_id) on delete cascade,
    constraint entries_date_required check (type <> 'date' or event_date is not null),
    constraint entries_image_path_owner check (
        image_path is null or image_path like (user_id::text || '/' || id::text || '/%')
    )
);

create index courses_user_id_idx on public.courses(user_id);
create index entries_course_owner_idx on public.entries(course_id, user_id);
create index entries_user_created_idx on public.entries(user_id, created_at desc);
create index entries_user_event_idx on public.entries(user_id, event_date)
    where event_date is not null;

-- Explicit grants: authenticated users may perform CRUD; guests may not.
revoke all on public.courses, public.entries from public, anon, authenticated;
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.courses, public.entries to authenticated;

alter table public.courses enable row level security;
alter table public.entries enable row level security;

-- Course CRUD policies.
create policy courses_select_own on public.courses
    for select to authenticated using ((select auth.uid()) = user_id);
create policy courses_insert_own on public.courses
    for insert to authenticated with check ((select auth.uid()) = user_id);
create policy courses_update_own on public.courses
    for update to authenticated using ((select auth.uid()) = user_id)
    with check ((select auth.uid()) = user_id);
create policy courses_delete_own on public.courses
    for delete to authenticated using ((select auth.uid()) = user_id);

-- Entry CRUD policies. The composite FK also prevents a user from
-- attaching an entry to another user's course, even if its UUID is known.
create policy entries_select_own on public.entries
    for select to authenticated using ((select auth.uid()) = user_id);
create policy entries_insert_own on public.entries
    for insert to authenticated with check ((select auth.uid()) = user_id);
create policy entries_update_own on public.entries
    for update to authenticated using ((select auth.uid()) = user_id)
    with check ((select auth.uid()) = user_id);
create policy entries_delete_own on public.entries
    for delete to authenticated using ((select auth.uid()) = user_id);

-- Create a private image bucket matching the Phase 1 2 MiB file limit.
-- Flutter will upload JPEG/PNG/WebP files under <user UUID>/<entry UUID>/<filename>.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('entry-images', 'entry-images', false, 2097152,
        array['image/jpeg', 'image/png', 'image/webp']);

-- Storage RLS: authenticated users may operate only in their own folder.
-- Supabase Storage already enables RLS on storage.objects.
create policy entry_images_select_own on storage.objects
    for select to authenticated using (
        bucket_id = 'entry-images' and
        (storage.foldername(name))[1] = (select auth.uid())::text
    );
create policy entry_images_insert_own on storage.objects
    for insert to authenticated with check (
        bucket_id = 'entry-images' and
        (storage.foldername(name))[1] = (select auth.uid())::text
    );
create policy entry_images_update_own on storage.objects
    for update to authenticated using (
        bucket_id = 'entry-images' and
        (storage.foldername(name))[1] = (select auth.uid())::text
    ) with check (
        bucket_id = 'entry-images' and
        (storage.foldername(name))[1] = (select auth.uid())::text
    );
create policy entry_images_delete_own on storage.objects
    for delete to authenticated using (
        bucket_id = 'entry-images' and
        (storage.foldername(name))[1] = (select auth.uid())::text
    );

-- IMPORTANT: deleting a course cascades to its entry rows, not its files.
-- Flutter must remove obsolete images through the Storage API, not SQL.
-- Storage and database writes are separate operations; handle failures and cleanup.

commit;

-- Read-only verification: both public tables must show rls_enabled = true.
select tablename, rowsecurity as rls_enabled
from pg_tables
where schemaname = 'public' and tablename in ('courses', 'entries')
order by tablename;
