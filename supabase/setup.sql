-- Courtside Board: one row of saved data per account.
-- Run once in Supabase: SQL Editor > New query > paste > Run.

create table if not exists public.prefs (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  lvl        text,
  sort       text,
  maxd       text,
  dys        text,
  cv         text,
  saved      text[] not null default '{}',
  booked     text[] not null default '{}',
  base       jsonb,
  updated_at timestamptz not null default now()
);

alter table public.prefs enable row level security;

-- Each person can only see and change their own row.
drop policy if exists "own prefs: read"   on public.prefs;
drop policy if exists "own prefs: add"    on public.prefs;
drop policy if exists "own prefs: change" on public.prefs;
drop policy if exists "own prefs: delete" on public.prefs;
create policy "own prefs: read"   on public.prefs for select to authenticated using ((select auth.uid()) = user_id);
create policy "own prefs: add"    on public.prefs for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "own prefs: change" on public.prefs for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own prefs: delete" on public.prefs for delete to authenticated using ((select auth.uid()) = user_id);

revoke all on public.prefs from anon;
grant select, insert, update, delete on public.prefs to authenticated;
