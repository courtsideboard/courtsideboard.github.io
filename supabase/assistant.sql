-- Courtside Board: "Ask Courtside" AI assistant usage limits.
-- Run once in Supabase: SQL Editor > New query > paste > Run. Safe to run again.
-- Only the assistant Edge Function (service role) reads or writes this table; app users have no access.

create table if not exists public.ai_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  day     date not null default (now() at time zone 'America/New_York')::date,
  n       int  not null default 0,
  primary key (user_id, day)
);
alter table public.ai_usage enable row level security;
revoke all on public.ai_usage from anon, authenticated;
grant select, insert, update on public.ai_usage to service_role;

-- Adds `cost` uses for today and returns the new per-user and all-users totals in one step,
-- so two quick messages can't both slip under the limit.
create or replace function public.ai_bump(uid uuid, cost int)
returns table (mine int, everyone int)
language plpgsql security definer set search_path = public as $$
declare d date := (now() at time zone 'America/New_York')::date;
begin
  insert into ai_usage (user_id, day, n) values (uid, d, cost)
  on conflict (user_id, day) do update set n = ai_usage.n + excluded.n;
  return query select (select a.n from ai_usage a where a.user_id = uid and a.day = d),
                      (select coalesce(sum(a.n), 0)::int from ai_usage a where a.day = d);
end $$;
revoke all on function public.ai_bump(uuid, int) from public, anon, authenticated;
grant execute on function public.ai_bump(uuid, int) to service_role;
