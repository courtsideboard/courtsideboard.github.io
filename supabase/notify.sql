-- Courtside Board: booking-open alerts (push notifications and email).
-- Run once in Supabase > SQL Editor > New query > Run. Safe to run again.

-- Remember which classes each person asked to be alerted for (synced like saves).
alter table public.prefs add column if not exists alerts text[] not null default '{}';

-- One row per browser/phone that allowed notifications.
create table if not exists public.push_subs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  endpoint text not null unique check (char_length(endpoint) <= 1000),
  p256dh text not null check (char_length(p256dh) <= 200),
  auth text not null check (char_length(auth) <= 200),
  ua text check (char_length(ua) <= 200),
  created_at timestamptz not null default now()
);
alter table public.push_subs enable row level security;
drop policy if exists "own push subs" on public.push_subs;
create policy "own push subs" on public.push_subs for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select, insert, update, delete on public.push_subs to authenticated;

-- One row per alert to send. The sender (GitHub Action) marks sent_at.
create table if not exists public.reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  key text not null check (char_length(key) <= 200),
  fire_at timestamptz not null,
  title text not null check (char_length(title) <= 200),
  body text check (char_length(body) <= 600),
  url text check (char_length(url) <= 500),
  email_ok boolean not null default true,
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  unique (user_id, key, fire_at)
);
create index if not exists reminders_due on public.reminders (fire_at) where sent_at is null;
alter table public.reminders enable row level security;
drop policy if exists "own reminders" on public.reminders;
create policy "own reminders" on public.reminders for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select, insert, update, delete on public.reminders to authenticated;

-- The alert sender (GitHub Action, using the secret key) must read due reminders, mark them sent,
-- read push subscriptions and remove expired ones. Without these grants it fails with "reminders 403".
grant select, update on public.reminders to service_role;
grant select, delete on public.push_subs to service_role;
