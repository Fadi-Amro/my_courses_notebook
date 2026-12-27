# Phase 2 database schema

The SQL migration is the authoritative schema. Supabase Auth owns `auth.users`. PostgreSQL stores courses and entries; the private `entry-images` bucket stores image files.

```mermaid
erDiagram
    AUTH_USERS ||--o{ COURSES : owns
    COURSES ||--o{ ENTRIES : contains
    AUTH_USERS {
        uuid id PK
        text email
    }
    COURSES {
        uuid id PK
        uuid user_id FK
        text name
        text code
        text instructor
        text description
        int color
        int icon
    }
    ENTRIES {
        uuid id PK
        uuid course_id FK
        uuid user_id FK
        text title
        text content
        text type
        timestamptz created_at
        date event_date
        boolean is_bookmarked
        text image_path
    }
```

`entries(course_id, user_id)` is one composite foreign key referencing `courses(id, user_id)`. A unique constraint on the referenced pair supports it. The user_id on entries is part of that composite FK; it is not a separate direct FK to auth.users. Deleting a user cascades through courses to entries. Deleting a course cascades to entry rows. Storage files are managed through the Storage API, not by those database cascades.

Each authenticated user can select/insert/update/delete their own courses and entries. Insert and update WITH CHECK policies prevent ownership spoofing. The composite FK additionally prevents assigning an entry to someone else's course. Anonymous callers have no grants on the public tables. Storage policies limit access to objects whose first path component is the authenticated user UUID. The bucket is private, limited to 2 MiB per JPEG/PNG/WebP object; the path convention is `user_id/entry_id/file_uuid.extension`. No service role key is included in the client.

Database and Storage transactions are separate. The client uploads new files first, saves the row, then removes replaced files; after an ambiguous failure it only removes the new file when it can verify it is unreferenced. Deletion cascades are followed by file cleanup. Interrupted requests or simultaneous edits can leave orphan objects, which may require administrative cleanup; they remain private. The client uses explicit refresh rather than realtime subscriptions.
