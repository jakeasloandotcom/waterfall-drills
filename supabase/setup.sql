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
