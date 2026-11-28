-- ============================================================================
-- SKRIP DATABASE AQUA REMINDER (SUPABASE / POSTGRESQL)
-- ============================================================================
-- Jalankan seluruh skrip ini di Supabase Dashboard -> SQL Editor -> New query.
-- Skrip ini aman dijalankan untuk membuat tabel, relasi, trigger, dan RLS.
-- ============================================================================

-- Aktifkan ekstensi pembantu untuk UUID (biasanya sudah aktif di Supabase)
create extension if not exists pgcrypto;

-- ----------------------------------------------------------------------------
-- 1. FUNGSI PEMBANTU: Perbarui kolom updated_at otomatis saat data diubah
-- ----------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ----------------------------------------------------------------------------
-- 2. TABEL PROFILES (Data profil & target aktif tiap pengguna)
-- ----------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nickname text not null check (char_length(trim(nickname)) > 0),
  daily_target_ml integer not null default 2000
    check (daily_target_ml >= 500 and daily_target_ml <= 10000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row
  execute function public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 3. TABEL DAILY_TARGETS (Menyimpan target harian per tanggal agar riwayat akurat)
-- ----------------------------------------------------------------------------
-- Setiap tanggal memiliki baris targetnya sendiri untuk tiap user.
-- Jika user mengubah target hari ini, tanggal-tanggal sebelumnya tidak ikut berubah.
create table if not exists public.daily_targets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  target_date date not null,
  target_ml integer not null
    check (target_ml >= 500 and target_ml <= 10000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint daily_targets_user_date_unique unique (user_id, target_date)
);

create index if not exists idx_daily_targets_user_date
  on public.daily_targets (user_id, target_date desc);

drop trigger if exists trg_daily_targets_updated_at on public.daily_targets;
create trigger trg_daily_targets_updated_at
  before update on public.daily_targets
  for each row
  execute function public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 4. TABEL WATER_LOGS (Catatan setiap kali pengguna minum air putih)
-- ----------------------------------------------------------------------------
create table if not exists public.water_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount_ml integer not null
    check (amount_ml > 0 and amount_ml <= 5000),
  logged_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists idx_water_logs_user_logged_at
  on public.water_logs (user_id, logged_at desc);

-- ----------------------------------------------------------------------------
-- 5. TABEL REMINDER_SCHEDULES (Jadwal pengingat minum seperti alarm)
-- ----------------------------------------------------------------------------
create table if not exists public.reminder_schedules (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  reminder_time text not null
    check (reminder_time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint reminder_schedules_user_time_unique unique (user_id, reminder_time)
);

create index if not exists idx_reminder_schedules_user_time
  on public.reminder_schedules (user_id, reminder_time asc);

drop trigger if exists trg_reminder_schedules_updated_at on public.reminder_schedules;
create trigger trg_reminder_schedules_updated_at
  before update on public.reminder_schedules
  for each row
  execute function public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 6. TRIGGER OTOMATIS SAAT PENGGUNA BARU MENDAFTAR
-- ----------------------------------------------------------------------------
-- Saat akun baru dibuat di Supabase Auth, otomatis buat:
-- 1) Profil di tabel profiles (nama panggilan & target awal 2000 ml)
-- 2) 6 jadwal pengingat awal (08:00, 10:00, 13:00, 16:00, 19:00, 21:00)
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_nickname text;
begin
  v_nickname := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'nickname'), ''),
    'Pengguna'
  );

  insert into public.profiles (id, nickname, daily_target_ml)
  values (new.id, v_nickname, 2000)
  on conflict (id) do nothing;

  insert into public.reminder_schedules (user_id, reminder_time, is_active)
  values
    (new.id, '08:00', true),
    (new.id, '10:00', true),
    (new.id, '13:00', true),
    (new.id, '16:00', true),
    (new.id, '19:00', true),
    (new.id, '21:00', true)
  on conflict (user_id, reminder_time) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row
  execute function public.handle_new_user();

-- ----------------------------------------------------------------------------
-- 7. ROW LEVEL SECURITY (RLS) - KEAMANAN DATA PER PENGGUNA
-- ----------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.daily_targets enable row level security;
alter table public.water_logs enable row level security;
alter table public.reminder_schedules enable row level security;

-- Kebijakan RLS untuk tabel profiles
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
  on public.profiles for select
  using ((select auth.uid()) = id);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own"
  on public.profiles for insert
  with check ((select auth.uid()) = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

drop policy if exists "profiles_delete_own" on public.profiles;
create policy "profiles_delete_own"
  on public.profiles for delete
  using ((select auth.uid()) = id);

-- Kebijakan RLS untuk tabel daily_targets
drop policy if exists "daily_targets_select_own" on public.daily_targets;
create policy "daily_targets_select_own"
  on public.daily_targets for select
  using ((select auth.uid()) = user_id);

drop policy if exists "daily_targets_insert_own" on public.daily_targets;
create policy "daily_targets_insert_own"
  on public.daily_targets for insert
  with check ((select auth.uid()) = user_id);

drop policy if exists "daily_targets_update_own" on public.daily_targets;
create policy "daily_targets_update_own"
  on public.daily_targets for update
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "daily_targets_delete_own" on public.daily_targets;
create policy "daily_targets_delete_own"
  on public.daily_targets for delete
  using ((select auth.uid()) = user_id);

-- Kebijakan RLS untuk tabel water_logs
drop policy if exists "water_logs_select_own" on public.water_logs;
create policy "water_logs_select_own"
  on public.water_logs for select
  using ((select auth.uid()) = user_id);

drop policy if exists "water_logs_insert_own" on public.water_logs;
create policy "water_logs_insert_own"
  on public.water_logs for insert
  with check ((select auth.uid()) = user_id);

drop policy if exists "water_logs_update_own" on public.water_logs;
create policy "water_logs_update_own"
  on public.water_logs for update
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "water_logs_delete_own" on public.water_logs;
create policy "water_logs_delete_own"
  on public.water_logs for delete
  using ((select auth.uid()) = user_id);

-- Kebijakan RLS untuk tabel reminder_schedules
drop policy if exists "reminder_schedules_select_own" on public.reminder_schedules;
create policy "reminder_schedules_select_own"
  on public.reminder_schedules for select
  using ((select auth.uid()) = user_id);

drop policy if exists "reminder_schedules_insert_own" on public.reminder_schedules;
create policy "reminder_schedules_insert_own"
  on public.reminder_schedules for insert
  with check ((select auth.uid()) = user_id);

drop policy if exists "reminder_schedules_update_own" on public.reminder_schedules;
create policy "reminder_schedules_update_own"
  on public.reminder_schedules for update
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "reminder_schedules_delete_own" on public.reminder_schedules;
create policy "reminder_schedules_delete_own"
  on public.reminder_schedules for delete
  using ((select auth.uid()) = user_id);
