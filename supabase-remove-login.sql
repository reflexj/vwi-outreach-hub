-- ============================================================================
--  VWI Outreach Hub  —  REMOVE THE LOGIN WALL
--  Run this ONCE in your Supabase project, AFTER the original supabase-setup.sql:
--     SQL Editor  ->  New query  ->  paste this whole file  ->  Run
--
--  What it does:
--    * lets the site store the submitter's typed-in name (new `submitter_name`)
--    * makes the old per-user `user_id` optional (there are no logins anymore)
--    * opens the security rules so anyone with the site can VIEW the dashboard
--      and ADD a submission — no account required.
--
--  ⚠️  After this, the dashboard and the submit form are PUBLIC to anyone who
--      has the site URL. That is the point of removing the login wall.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1) SCHEMA: a name field, and make the old auth columns optional
-- ---------------------------------------------------------------------------
alter table public.submissions add column if not exists submitter_name text;

-- These used to point at a logged-in user. With no login they stay empty.
alter table public.submissions alter column user_id drop not null;
alter table public.attachments alter column user_id drop not null;

-- ---------------------------------------------------------------------------
-- 2) SUBMISSIONS: anyone may read all, anyone may add
-- ---------------------------------------------------------------------------
drop policy if exists "submissions insert own"  on public.submissions;
drop policy if exists "submissions read own"    on public.submissions;
drop policy if exists "submissions read admin"  on public.submissions;
drop policy if exists "submissions update own"  on public.submissions;
drop policy if exists "submissions delete own"  on public.submissions;
drop policy if exists "submissions public read"   on public.submissions;
drop policy if exists "submissions public insert" on public.submissions;

create policy "submissions public read"   on public.submissions for select using (true);
create policy "submissions public insert" on public.submissions for insert with check (true);

-- ---------------------------------------------------------------------------
-- 3) ATTACHMENTS: anyone may read all, anyone may add
-- ---------------------------------------------------------------------------
drop policy if exists "attachments insert own"    on public.attachments;
drop policy if exists "attachments read own"      on public.attachments;
drop policy if exists "attachments read admin"    on public.attachments;
drop policy if exists "attachments delete own"    on public.attachments;
drop policy if exists "attachments public read"   on public.attachments;
drop policy if exists "attachments public insert" on public.attachments;

create policy "attachments public read"   on public.attachments for select using (true);
create policy "attachments public insert" on public.attachments for insert with check (true);

-- ---------------------------------------------------------------------------
-- 4) STORAGE: anyone may upload to the 'uploads' bucket and read from it.
--    Files are stored under  {submission_id}/{filename}  now (no user folder).
--    The bucket stays private; downloads still use short-lived signed links.
-- ---------------------------------------------------------------------------
drop policy if exists "uploads insert own"    on storage.objects;
drop policy if exists "uploads read own"      on storage.objects;
drop policy if exists "uploads read admin"    on storage.objects;
drop policy if exists "uploads delete own"    on storage.objects;
drop policy if exists "uploads public insert" on storage.objects;
drop policy if exists "uploads public read"   on storage.objects;

create policy "uploads public insert" on storage.objects
  for insert with check (bucket_id = 'uploads');

create policy "uploads public read" on storage.objects
  for select using (bucket_id = 'uploads');

-- ============================================================================
--  DONE. Reload the site: you should now see the two buttons and no login.
--
--  To put the login wall back later, re-run the original supabase-setup.sql.
-- ============================================================================
