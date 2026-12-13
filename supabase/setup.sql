-- Waterfall Drills: accounts, saved progress and leaderboard.
-- Run once in Supabase: SQL Editor -> New query -> paste -> Run.
-- Safe to re-run.

-- Public leaderboard row: display name and XP only. Anyone can read it.
create table if not exists public.profiles (
  id uuid primary key references auth.users on delete cascade,
  display_name text not null check (char_length(btrim(display_name)) between 2 and 24),
  xp integer not null default 0 check (xp >= 0 and xp <= 1000000),
  updated_at timestamptz not null default now()
);
create unique index if not exists profiles_display_name_key on public.profiles (lower(btrim(display_name)));
create index if not exists profiles_xp_idx on public.profiles (xp desc);

-- Private saved progress: only the owner can read or write it.
create table if not exists public.progress (
  id uuid primary key references auth.users on delete cascade,
  state jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.progress enable row level security;

grant select on public.profiles to anon, authenticated;
grant insert, update on public.profiles to authenticated;
grant select, insert, update on public.progress to authenticated;

drop policy if exists "Leaderboard is public" on public.profiles;
create policy "Leaderboard is public" on public.profiles
  for select to anon, authenticated using (true);

drop policy if exists "Players create their own profile" on public.profiles;
create policy "Players create their own profile" on public.profiles
  for insert to authenticated with check ((select auth.uid()) = id);

drop policy if exists "Players update their own profile" on public.profiles;
create policy "Players update their own profile" on public.profiles
  for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

drop policy if exists "Players read their own progress" on public.progress;
create policy "Players read their own progress" on public.progress
  for select to authenticated using ((select auth.uid()) = id);

drop policy if exists "Players save their own progress" on public.progress;
create policy "Players save their own progress" on public.progress
  for insert to authenticated with check ((select auth.uid()) = id);

drop policy if exists "Players update their own progress" on public.progress;
create policy "Players update their own progress" on public.progress
  for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- Weekly leaderboard (added with the Glow redesign): XP earned since Monday, reported by each player's app.
alter table public.profiles add column if not exists week_xp integer not null default 0 check (week_xp >= 0 and week_xp <= 1000000);
alter table public.profiles add column if not exists week_start date;
create index if not exists profiles_week_idx on public.profiles (week_start, week_xp desc);

-- Chapter requests (added with the locked "coming soon" units).
-- Anyone can send one; nobody can read them through the app. You read them in Supabase:
--   select chapter, count(*) from public.chapter_requests where chapter <> 'Idea' group by 1 order by 2 desc;
--   select note, created_at from public.chapter_requests where chapter = 'Idea' order by created_at desc;
create table if not exists public.chapter_requests (
  id bigserial primary key,
  chapter text not null check (char_length(chapter) between 1 and 120),
  note text not null default '' check (char_length(note) <= 400),
  user_id uuid references auth.users on delete set null,
  created_at timestamptz not null default now()
);
alter table public.chapter_requests enable row level security;
grant insert on public.chapter_requests to anon, authenticated;
grant usage on sequence public.chapter_requests_id_seq to anon, authenticated;
drop policy if exists "Anyone can request a chapter" on public.chapter_requests;
create policy "Anyone can request a chapter" on public.chapter_requests
  for insert to anon, authenticated with check (user_id is null or user_id = (select auth.uid()));

-- Anonymous usage counts (visits, lesson starts and finishes). Insert-only from the app.
-- anon_id is a random id stored in the player's browser; no names or emails.
--   Weekly active players:  select date_trunc('week', created_at) wk, count(distinct anon_id) from public.app_events group by 1 order by 1 desc;
create table if not exists public.app_events (
  id bigserial primary key,
  event text not null check (event in ('visit','lesson_start','lesson_done','speed_start')),
  lesson text check (char_length(lesson) <= 20),
  anon_id text check (char_length(anon_id) <= 64),
  user_id uuid references auth.users on delete set null,
  ref text check (char_length(ref) <= 40),
  created_at timestamptz not null default now()
);
create index if not exists app_events_created_idx on public.app_events (created_at);
alter table public.app_events enable row level security;
grant insert on public.app_events to anon, authenticated;
grant usage on sequence public.app_events_id_seq to anon, authenticated;
drop policy if exists "App can log events" on public.app_events;
create policy "App can log events" on public.app_events
  for insert to anon, authenticated with check (user_id is null or user_id = (select auth.uid()));
