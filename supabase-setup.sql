-- ============================================================================
--  VWL Outreach Hub  —  Supabase setup script
--  Run this ONCE in your Supabase project:  SQL Editor  ->  New query  ->  paste  ->  Run
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1) PROFILES
--    One row per logged-in user. role = 'prof' (default) or 'admin' (outreach team).
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  email       text,
  full_name   text,
  role        text not null default 'prof' check (role in ('prof', 'admin')),
  created_at  timestamptz not null default now()
);

-- Auto-create a profile row whenever a new user signs in for the first time.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email)
  values (new.id, new.email)
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- 2) SUBMISSIONS
--    The "funnel": each thing a prof submits. Only `title` is required.
-- ---------------------------------------------------------------------------
create table if not exists public.submissions (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  title       text not null,
  type        text,                 -- e.g. 'publication', 'media', 'talk', 'conference', 'award', 'other'
  description text,
  link        text,                 -- optional external URL (DOI, news article, ...)
  event_date  date,                 -- optional date the thing happened
  created_at  timestamptz not null default now()
);

create index if not exists submissions_created_at_idx on public.submissions (created_at desc);
create index if not exists submissions_user_id_idx     on public.submissions (user_id);

-- ---------------------------------------------------------------------------
-- 3) ATTACHMENTS
--    Zero or more files per submission (modular: pdf, images, word, ...).
--    The actual bytes live in Storage; this table stores the pointer + metadata.
-- ---------------------------------------------------------------------------
create table if not exists public.attachments (
  id            uuid primary key default gen_random_uuid(),
  submission_id uuid not null references public.submissions (id) on delete cascade,
  user_id       uuid not null references auth.users (id) on delete cascade,
  storage_path  text not null,      -- path inside the 'uploads' bucket
  file_name     text,
  mime_type     text,
  size_bytes    bigint,
  created_at    timestamptz not null default now()
);

create index if not exists attachments_submission_idx on public.attachments (submission_id);

-- ---------------------------------------------------------------------------
-- 4) Helper: is the current user an outreach admin?
-- ---------------------------------------------------------------------------
create or replace function public.is_admin()
returns boolean
language sql
security definer set search_path = public
stable
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

-- ============================================================================
-- 5) ROW LEVEL SECURITY
-- ============================================================================
alter table public.profiles     enable row level security;
alter table public.submissions  enable row level security;
alter table public.attachments  enable row level security;

-- ---- profiles ----
drop policy if exists "profiles read own"      on public.profiles;
drop policy if exists "profiles read admin"    on public.profiles;
drop policy if exists "profiles update own"    on public.profiles;
drop policy if exists "profiles insert own"    on public.profiles;

create policy "profiles read own"   on public.profiles for select using (id = auth.uid());
create policy "profiles read admin" on public.profiles for select using (public.is_admin());
create policy "profiles update own" on public.profiles for update using (id = auth.uid());
create policy "profiles insert own" on public.profiles for insert with check (id = auth.uid());

-- ---- submissions ----
drop policy if exists "submissions insert own"  on public.submissions;
drop policy if exists "submissions read own"    on public.submissions;
drop policy if exists "submissions read admin"  on public.submissions;
drop policy if exists "submissions update own"  on public.submissions;
drop policy if exists "submissions delete own"  on public.submissions;

create policy "submissions insert own" on public.submissions for insert with check (user_id = auth.uid());
create policy "submissions read own"   on public.submissions for select using (user_id = auth.uid());
create policy "submissions read admin" on public.submissions for select using (public.is_admin());
create policy "submissions update own" on public.submissions for update using (user_id = auth.uid());
create policy "submissions delete own" on public.submissions for delete using (user_id = auth.uid());

-- ---- attachments ----
drop policy if exists "attachments insert own" on public.attachments;
drop policy if exists "attachments read own"   on public.attachments;
drop policy if exists "attachments read admin" on public.attachments;
drop policy if exists "attachments delete own" on public.attachments;

create policy "attachments insert own" on public.attachments for insert with check (user_id = auth.uid());
create policy "attachments read own"   on public.attachments for select using (user_id = auth.uid());
create policy "attachments read admin" on public.attachments for select using (public.is_admin());
create policy "attachments delete own" on public.attachments for delete using (user_id = auth.uid());

-- ============================================================================
-- 6) STORAGE BUCKET + POLICIES
--    Private bucket 'uploads'. Files are stored under  {user_id}/{submission_id}/{filename}
--    so the first path segment is the owner's user id.
-- ============================================================================
insert into storage.buckets (id, name, public)
values ('uploads', 'uploads', false)
on conflict (id) do nothing;

drop policy if exists "uploads insert own" on storage.objects;
drop policy if exists "uploads read own"   on storage.objects;
drop policy if exists "uploads read admin" on storage.objects;
drop policy if exists "uploads delete own" on storage.objects;

-- A user may write/read/delete files inside their own folder ( {user_id}/... )
create policy "uploads insert own" on storage.objects
  for insert with check (
    bucket_id = 'uploads'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "uploads read own" on storage.objects
  for select using (
    bucket_id = 'uploads'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "uploads delete own" on storage.objects
  for delete using (
    bucket_id = 'uploads'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- Outreach admins may read every file in the bucket (for downloads in the dashboard).
create policy "uploads read admin" on storage.objects
  for select using (
    bucket_id = 'uploads' and public.is_admin()
  );

-- ============================================================================
--  DONE.
--
--  To make someone an outreach admin, after they have logged in once run:
--     update public.profiles set role = 'admin' where email = 'name@unibe.ch';
-- ============================================================================
