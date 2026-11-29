-- ==============================================================================
-- 001_tables.sql: Tabel, Constraint, dan Indeks Inti Popmates
-- Mengikuti SRS v2.0 Lampiran A.1 dan penyesuaian Fase 1
-- ==============================================================================

-- 1. PROFILES
-- Menyimpan profil pengguna yang terikat ke auth.users
create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique check (username ~ '^[a-z0-9]{3,15}$'),
  created_at timestamptz not null default now()
);

-- 2. MOVIES
-- Cache bersama data film TMDB (diisi lewat upsert dari aplikasi)
create table if not exists movies (
  id int primary key, -- TMDB movie ID
  title text not null,
  poster_path text,
  release_date date
);

-- 3. BUCKET_ITEMS
-- Menyimpan daftar Want to Watch pengguna
create table if not exists bucket_items (
  user_id uuid not null references profiles(id) on delete cascade,
  movie_id int not null references movies(id),
  added_at timestamptz not null default now(),
  primary key (user_id, movie_id)
);

-- 4. TOP4_ITEMS
-- 4 slot film favorit pengguna di profil
create table if not exists top4_items (
  user_id uuid not null references profiles(id) on delete cascade,
  slot int not null check (slot between 1 and 4),
  movie_id int not null references movies(id),
  primary key (user_id, slot),
  unique (user_id, movie_id) deferrable initially deferred
);

-- 5. PLANS
-- Rencana jadwal nonton (Personal / Group)
create table if not exists plans (
  id uuid primary key default gen_random_uuid(),
  host_id uuid not null references profiles(id),
  type text not null check (type in ('personal', 'group')),
  movie_id int not null references movies(id),
  start_at timestamptz not null,
  location text,
  note text,
  created_at timestamptz not null default now()
);

-- 6. PLAN_MEMBERS
-- Tiket setiap peserta plan (host maupun mate)
create table if not exists plan_members (
  plan_id uuid not null references plans(id) on delete cascade,
  user_id uuid not null references profiles(id),
  role text not null check (role in ('host', 'mate')),
  status text not null check (status in ('pending', 'accepted', 'declined', 'canceled', 'finished')),
  responded_at timestamptz,
  finished_at timestamptz,
  primary key (plan_id, user_id)
);

create index if not exists idx_plan_members_user_status on plan_members (user_id, status);

-- 7. REVIEWS
-- Ulasan film (plan Group/Solo maupun mandiri Watched Before)
-- body dibatasi maks 500 karakter sesuai counter di Figma (0/500)
create table if not exists reviews (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references profiles(id),
  plan_id uuid references plans(id),
  movie_id int not null references movies(id),
  rating int not null check (rating between 1 and 10),
  body text check (body is null or char_length(body) <= 500),
  created_at timestamptz not null default now()
);

-- Satu review per user per plan
create unique index if not exists reviews_plan_author on reviews (plan_id, author_id)
  where plan_id is not null;

-- Satu review mandiri (Watched Before) per user per film
create unique index if not exists reviews_solo on reviews (author_id, movie_id)
  where plan_id is null;
