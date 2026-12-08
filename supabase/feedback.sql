-- Courtside Board: feedback inbox. Run once in Supabase: SQL Editor > New query > paste > Run.

create table if not exists public.feedback (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  user_id     uuid references auth.users(id) on delete set null,
  email       text check (email is null or char_length(email) <= 200),
  message     text not null check (char_length(message) between 1 and 2000),
  page        text check (page is null or char_length(page) <= 200),
  status      text not null default 'open' check (status in ('open','resolved')),
  resolved_at timestamptz,
  note        text check (note is null or char_length(note) <= 1000)
);

-- People who can read and close feedback in the app.
create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

alter table public.feedback enable row level security;
alter table public.admins   enable row level security;

drop policy if exists "feedback: anyone can send"  on public.feedback;
drop policy if exists "feedback: admins read"      on public.feedback;
drop policy if exists "feedback: admins update"    on public.feedback;
drop policy if exists "admins: see own row"        on public.admins;

create policy "feedback: anyone can send" on public.feedback for insert to anon, authenticated
  with check (status = 'open' and resolved_at is null and note is null
              and (user_id is null or user_id = (select auth.uid())));
create policy "feedback: admins read" on public.feedback for select to authenticated
  using (exists (select 1 from public.admins a where a.user_id = (select auth.uid())));
create policy "feedback: admins update" on public.feedback for update to authenticated
  using (exists (select 1 from public.admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from public.admins a where a.user_id = (select auth.uid())));
create policy "admins: see own row" on public.admins for select to authenticated
  using (user_id = (select auth.uid()));

grant insert on public.feedback to anon, authenticated;
grant select, update on public.feedback to authenticated;
grant select on public.admins to authenticated;

-- Make yourself the admin: create your account on the site first, then put your email below and run this line.
-- insert into public.admins (user_id) select id from auth.users where email = 'you@example.com' on conflict do nothing;
