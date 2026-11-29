-- =====================================================================
-- Sportiva – Training Coach · Schema Supabase (PostgreSQL)
-- Esegui questo file in Supabase → SQL Editor → New query → Run.
-- I nomi di tabelle e colonne coincidono con il database locale dell'app,
-- così la sincronizzazione è una semplice copia dei record.
-- =====================================================================

-- ------------------------------------------------------------ PROFILI
-- "Users" = auth.users (gestita da Supabase Auth: password cifrate dal server).
create table if not exists public.user_profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '',
  age int check (age between 3 and 120),
  favorite_sport_id text,
  level text not null default 'beginner',
  goal text default '',
  parental_consent boolean not null default false,
  camera_consent boolean not null default false,
  sync_enabled boolean not null default true,
  role text not null default 'user' check (role in ('user', 'admin')),
  updated_at timestamptz not null default now()
);

-- true se l'utente corrente è amministratore.
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.user_profiles where user_id = auth.uid() and role = 'admin');
$$;

-- Un utente non può mai assegnarsi il ruolo admin da solo.
create or replace function public.protect_role() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  -- Modifiche fatte dal server (SQL Editor, service role): consentite.
  if auth.uid() is null then return new; end if;
  if tg_op = 'INSERT' then
    if not public.is_admin() then new.role := 'user'; end if;
  elsif new.role is distinct from old.role and not public.is_admin() then
    new.role := old.role;
  end if;
  return new;
end $$;

drop trigger if exists trg_protect_role on public.user_profiles;
create trigger trg_protect_role before insert or update on public.user_profiles
  for each row execute function public.protect_role();

-- Crea il profilo automaticamente alla registrazione.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.user_profiles (user_id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', ''))
  on conflict (user_id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ----------------------------------------------------------- CONTENUTI
create table if not exists public.sports (
  id text primary key,
  name text not null,
  description text default '',
  icon_key text default 'soccer',
  color_hex text default '#C6F432',
  sort_order int default 0,
  is_active boolean default true,
  image_url text
);

create table if not exists public.exercise_categories (
  id text primary key,
  sport_id text not null references public.sports (id) on delete cascade,
  name text not null,
  description text default '',
  icon_key text default 'star',
  sort_order int default 0
);

create table if not exists public.exercises (
  id text primary key,
  sport_id text not null references public.sports (id) on delete cascade,
  category_id text not null references public.exercise_categories (id) on delete cascade,
  name text not null,
  description text default '',
  objective text default '',
  level text not null default 'beginner' check (level in ('beginner', 'intermediate', 'advanced')),
  min_age int default 6,
  max_age int default 99,
  duration_seconds int default 45,
  sets int default 3 check (sets > 0),
  reps int default 10 check (reps >= 0),
  rest_seconds int default 30 check (rest_seconds >= 0),
  equipment jsonb default '[]',
  technical_tips jsonb default '[]',
  common_mistakes jsonb default '[]',
  easier_variants jsonb default '[]',
  harder_variants jsonb default '[]',
  cover_image_url text,
  counting_unit text default 'reps',
  tracking_mode text default 'repetitions',
  auto_count_kind text default 'none',
  is_active boolean default true,
  sort_order int default 0
);

create table if not exists public.exercise_videos (
  id text primary key,
  exercise_id text not null references public.exercises (id) on delete cascade,
  url text not null,
  title text default '',
  source text default 'admin',
  is_download_allowed boolean default false,
  sort_order int default 0
);

create table if not exists public.training_programs (
  id text primary key,
  sport_id text not null references public.sports (id) on delete cascade,
  name text not null,
  description text default '',
  level text default 'beginner',
  estimated_minutes int default 15,
  icon_key text default 'program',
  cover_image_url text,
  is_featured boolean default false,
  sort_order int default 0
);

-- Lista ORDINATA (position) di esercizi per programma, con override opzionali.
create table if not exists public.program_exercises (
  id text primary key,
  program_id text not null references public.training_programs (id) on delete cascade,
  exercise_id text not null references public.exercises (id) on delete cascade,
  position int not null,
  sets int,
  reps int,
  duration_seconds int,
  rest_seconds int
);
create index if not exists program_exercises_program_idx on public.program_exercises (program_id, position);

-- ---------------------------------------------------------- DATI UTENTE
create table if not exists public.workout_sessions (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null,
  program_id text,
  exercise_id text,
  started_at timestamptz not null,
  ended_at timestamptz,
  duration_seconds int default 0,
  total_reps int default 0,
  total_sets int default 0,
  exercises_completed int default 0,
  exercises_total int default 1,
  completed boolean default false,
  resume_index int default 0,
  is_demo boolean default false
);
create index if not exists workout_sessions_user_idx on public.workout_sessions (user_id, started_at desc);

create table if not exists public.workout_session_exercises (
  id text primary key,
  session_id text not null references public.workout_sessions (id) on delete cascade,
  exercise_id text not null,
  position int default 0,
  sets_planned int default 0,
  sets_completed int default 0,
  reps_per_set jsonb default '[]',
  duration_seconds int default 0,
  count_mode text default 'manual',
  skipped boolean default false
);

create table if not exists public.exercise_progress (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  exercise_id text not null,
  times_completed int default 0,
  total_reps int default 0,
  best_set_reps int default 0,
  last_performed_at timestamptz
);

create table if not exists public.user_goals (
  id text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  type text not null default 'weeklySessions',
  target int not null default 3,
  is_active boolean default true,
  created_at timestamptz default now()
);

-- ------------------------------------------------- SICUREZZA (RLS)
alter table public.user_profiles enable row level security;
alter table public.sports enable row level security;
alter table public.exercise_categories enable row level security;
alter table public.exercises enable row level security;
alter table public.exercise_videos enable row level security;
alter table public.training_programs enable row level security;
alter table public.program_exercises enable row level security;
alter table public.workout_sessions enable row level security;
alter table public.workout_session_exercises enable row level security;
alter table public.exercise_progress enable row level security;
alter table public.user_goals enable row level security;

-- Profili: ognuno vede e modifica solo il proprio (gli admin vedono tutti).
drop policy if exists "profilo proprio" on public.user_profiles;
create policy "profilo proprio" on public.user_profiles
  for all using (user_id = auth.uid() or public.is_admin())
  with check (user_id = auth.uid() or public.is_admin());

-- Contenuti: lettura per tutti, scrittura solo per gli amministratori.
do $$
declare t text;
begin
  foreach t in array array['sports','exercise_categories','exercises','exercise_videos','training_programs','program_exercises'] loop
    execute format('drop policy if exists "lettura pubblica" on public.%I', t);
    execute format('create policy "lettura pubblica" on public.%I for select using (true)', t);
    execute format('drop policy if exists "scrittura admin" on public.%I', t);
    execute format('create policy "scrittura admin" on public.%I for all using (public.is_admin()) with check (public.is_admin())', t);
  end loop;
end $$;

-- Dati di allenamento: solo il proprietario.
drop policy if exists "sessioni proprie" on public.workout_sessions;
create policy "sessioni proprie" on public.workout_sessions
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "esercizi delle proprie sessioni" on public.workout_session_exercises;
create policy "esercizi delle proprie sessioni" on public.workout_session_exercises
  for all using (exists (select 1 from public.workout_sessions s where s.id = session_id and s.user_id = auth.uid()))
  with check (exists (select 1 from public.workout_sessions s where s.id = session_id and s.user_id = auth.uid()));

drop policy if exists "progressi propri" on public.exercise_progress;
create policy "progressi propri" on public.exercise_progress
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "obiettivi propri" on public.user_goals;
create policy "obiettivi propri" on public.user_goals
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ------------------------------------------------------------- STORAGE
-- Bucket pubblico in lettura per immagini e video caricati dall'admin.
insert into storage.buckets (id, name, public) values ('exercise-media', 'exercise-media', true)
  on conflict (id) do nothing;

drop policy if exists "media lettura" on storage.objects;
create policy "media lettura" on storage.objects for select using (bucket_id = 'exercise-media');
drop policy if exists "media scrittura admin" on storage.objects;
create policy "media scrittura admin" on storage.objects for insert with check (bucket_id = 'exercise-media' and public.is_admin());
drop policy if exists "media modifica admin" on storage.objects;
create policy "media modifica admin" on storage.objects for update using (bucket_id = 'exercise-media' and public.is_admin());
drop policy if exists "media eliminazione admin" on storage.objects;
create policy "media eliminazione admin" on storage.objects for delete using (bucket_id = 'exercise-media' and public.is_admin());

-- ------------------------------------------------ PRIMO AMMINISTRATORE
-- Dopo esserti registrato nell'app, promuovi il tuo account (sostituisci l'email):
-- update public.user_profiles set role = 'admin'
--   where user_id = (select id from auth.users where email = 'tua@email.it');
