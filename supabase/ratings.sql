-- Courtside Board: member star ratings (1-5) per program, plus Best match weights in prefs.
-- Additive only. Run once in Supabase: SQL Editor > New query > paste > Run.

alter table public.prefs add column if not exists wt jsonb;

create table if not exists public.ratings (
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  pid        text not null check (char_length(pid) between 1 and 60),
  stars      smallint not null check (stars between 1 and 5),
  updated_at timestamptz not null default now(),
  primary key (user_id, pid)
);

alter table public.ratings enable row level security;

-- Each person sees and changes only their own ratings.
drop policy if exists "own ratings: read"   on public.ratings;
drop policy if exists "own ratings: add"    on public.ratings;
drop policy if exists "own ratings: change" on public.ratings;
drop policy if exists "own ratings: delete" on public.ratings;
create policy "own ratings: read"   on public.ratings for select to authenticated using ((select auth.uid()) = user_id);
create policy "own ratings: add"    on public.ratings for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "own ratings: change" on public.ratings for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own ratings: delete" on public.ratings for delete to authenticated using ((select auth.uid()) = user_id);

revoke all on public.ratings from anon;
grant select, insert, update, delete on public.ratings to authenticated;

-- Everyone (signed in or not) can read averages only, never who rated what.
create or replace function public.rating_stats()
returns table (pid text, avg numeric, n integer)
language sql stable security definer set search_path = ''
as $$ select r.pid, round(avg(r.stars)::numeric, 2), count(*)::int from public.ratings r group by r.pid $$;

revoke all on function public.rating_stats() from public;
grant execute on function public.rating_stats() to anon, authenticated;
