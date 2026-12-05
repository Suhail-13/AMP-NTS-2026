-- AMP NTS 2026: Supabase Schema & Row Level Security (RLS)
-- Run this in Supabase Dashboard -> SQL Editor

create extension if not exists pgcrypto;

-- 1. Accounts table (linked to auth.users)
create table if not exists public.accounts (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  email text not null unique,
  created_at timestamptz not null default now()
);

alter table public.accounts enable row level security;

create policy "accounts_select_own" on public.accounts
  for select using (auth.uid() = id);

create policy "accounts_insert_own" on public.accounts
  for insert with check (auth.uid() = id);

create policy "accounts_update_own" on public.accounts
  for update using (auth.uid() = id) with check (auth.uid() = id);

-- 2. Child profiles table (multiple children per email account, across any class)
create table if not exists public.child_profiles (
  id text not null,
  account_id uuid not null references public.accounts(id) on delete cascade,
  child_name text not null,
  class_id text not null check (class_id in ('class8', 'class10', 'ug')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (account_id, class_id, id)
);

alter table public.child_profiles enable row level security;

create policy "child_profiles_select_own" on public.child_profiles
  for select using (auth.uid() = account_id);

create policy "child_profiles_insert_own" on public.child_profiles
  for insert with check (auth.uid() = account_id);

create policy "child_profiles_update_own" on public.child_profiles
  for update using (auth.uid() = account_id) with check (auth.uid() = account_id);

create policy "child_profiles_delete_own" on public.child_profiles
  for delete using (auth.uid() = account_id);

-- 3. Progress reports table (stores app_data_[classId]_[studentId] JSON)
create table if not exists public.progress_reports (
  id text not null,
  child_id text not null,
  account_id uuid not null references public.accounts(id) on delete cascade,
  class_id text not null check (class_id in ('class8', 'class10', 'ug')),
  progress_data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (account_id, class_id, child_id)
);

alter table public.progress_reports enable row level security;

create policy "progress_reports_select_own" on public.progress_reports
  for select using (auth.uid() = account_id);

create policy "progress_reports_insert_own" on public.progress_reports
  for insert with check (auth.uid() = account_id);

create policy "progress_reports_update_own" on public.progress_reports
  for update using (auth.uid() = account_id) with check (auth.uid() = account_id);

create policy "progress_reports_delete_own" on public.progress_reports
  for delete using (auth.uid() = account_id);

-- 4. Daily sync logs table (tracks 20/24h manual upload limit & daily auto-sync)
create table if not exists public.daily_sync_logs (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.accounts(id) on delete cascade,
  sync_date date not null default current_date,
  manual_sync_count integer not null default 0,
  last_auto_sync_at timestamptz,
  unique (account_id, sync_date)
);

alter table public.daily_sync_logs enable row level security;

create policy "daily_sync_logs_select_own" on public.daily_sync_logs
  for select using (auth.uid() = account_id);

create policy "daily_sync_logs_insert_own" on public.daily_sync_logs
  for insert with check (auth.uid() = account_id);

create policy "daily_sync_logs_update_own" on public.daily_sync_logs
  for update using (auth.uid() = account_id) with check (auth.uid() = account_id);

-- Helpful indexes
create index if not exists idx_child_profiles_account on public.child_profiles(account_id);
create index if not exists idx_progress_reports_account on public.progress_reports(account_id);
create index if not exists idx_daily_sync_logs_account_date on public.daily_sync_logs(account_id, sync_date);
