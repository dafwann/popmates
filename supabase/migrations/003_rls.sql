-- ==============================================================================
-- 003_rls.sql: Helper Security Definer & Row Level Security (RLS) Policies
-- Mengikuti SRS v2.0 Tabel 15, Lampiran A.3, dan penyesuaian Fase 1
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. Helper Functions (Security Definer untuk mencegah rekursi RLS)
-- ------------------------------------------------------------------------------

create or replace function public.is_plan_member(p_plan_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.plan_members
    where plan_id = p_plan_id
      and user_id = auth.uid()
  );
$$;

create or replace function public.shares_plan(p_other_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.plan_members a
    join public.plan_members b on a.plan_id = b.plan_id
    where a.user_id = auth.uid()
      and b.user_id = p_other_user_id
  );
$$;

-- ------------------------------------------------------------------------------
-- 2. Aktifkan RLS di SEMUA tabel
-- ------------------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.movies enable row level security;
alter table public.bucket_items enable row level security;
alter table public.top4_items enable row level security;
alter table public.plans enable row level security;
alter table public.plan_members enable row level security;
alter table public.reviews enable row level security;

-- ------------------------------------------------------------------------------
-- 3. Policy: PROFILES
-- ------------------------------------------------------------------------------
-- User hanya bisa melihat profil sendiri atau profil teman yang satu plan dengannya
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles
  for select
  to authenticated
  using (id = auth.uid() or public.shares_plan(id));

-- Tidak ada policy INSERT/UPDATE/DELETE langsung:
-- INSERT hanya melalui trigger handle_new_user (security definer)
-- Username/profil tidak dapat diedit/dihapus oleh pengguna (SRS 2.6)

-- ------------------------------------------------------------------------------
-- 4. Policy: MOVIES
-- ------------------------------------------------------------------------------
-- Semua user authenticated bisa membaca dan menyisipkan data film TMDB (upsert ignoreDuplicates)
drop policy if exists movies_select on public.movies;
create policy movies_select on public.movies
  for select
  to authenticated
  using (true);

drop policy if exists movies_insert on public.movies;
create policy movies_insert on public.movies
  for insert
  to authenticated
  with check (true);

-- Tidak ada UPDATE / DELETE (data film adalah cache bersama terproteksi)

-- ------------------------------------------------------------------------------
-- 5. Policy: BUCKET_ITEMS
-- ------------------------------------------------------------------------------
-- Hanya pemilik baris yang dapat membaca, menambah, dan menghapus (Want to watch)
drop policy if exists bucket_items_select on public.bucket_items;
create policy bucket_items_select on public.bucket_items
  for select
  to authenticated
  using (user_id = auth.uid());

drop policy if exists bucket_items_insert on public.bucket_items;
create policy bucket_items_insert on public.bucket_items
  for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists bucket_items_delete on public.bucket_items;
create policy bucket_items_delete on public.bucket_items
  for delete
  to authenticated
  using (user_id = auth.uid());

-- ------------------------------------------------------------------------------
-- 6. Policy: TOP4_ITEMS
-- ------------------------------------------------------------------------------
-- Hanya pemilik yang dapat mengelola 4 slot film favoritnya
drop policy if exists top4_items_select on public.top4_items;
create policy top4_items_select on public.top4_items
  for select
  to authenticated
  using (user_id = auth.uid());

drop policy if exists top4_items_insert on public.top4_items;
create policy top4_items_insert on public.top4_items
  for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists top4_items_update on public.top4_items;
create policy top4_items_update on public.top4_items
  for update
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

drop policy if exists top4_items_delete on public.top4_items;
create policy top4_items_delete on public.top4_items
  for delete
  to authenticated
  using (user_id = auth.uid());

-- ------------------------------------------------------------------------------
-- 7. Policy: PLANS
-- ------------------------------------------------------------------------------
-- Pengguna hanya bisa membaca plan di mana ia terdaftar sebagai anggota
drop policy if exists plans_select on public.plans;
create policy plans_select on public.plans
  for select
  to authenticated
  using (public.is_plan_member(id));

-- Mutasi (INSERT/UPDATE/DELETE) TIDAK diizinkan langsung;
-- seluruh pembuatan dan pembatalan plan dilakukan via RPC security definer.

-- ------------------------------------------------------------------------------
-- 8. Policy: PLAN_MEMBERS
-- ------------------------------------------------------------------------------
-- Pengguna bisa membaca tiket miliknya sendiri dan tiket sesama anggota pada plan yang sama
drop policy if exists pm_select on public.plan_members;
create policy pm_select on public.plan_members
  for select
  to authenticated
  using (user_id = auth.uid() or public.is_plan_member(plan_id));

-- Mutasi (INSERT/UPDATE/DELETE) TIDAK diizinkan langsung;
-- hanya melalui RPC (create_plan, respond_invite, cancel_plan, finish_plan) dan pg_cron.

-- ------------------------------------------------------------------------------
-- 9. Policy: REVIEWS
-- ------------------------------------------------------------------------------
-- Review Solo hanya bisa dibaca penulisnya; Review Group dibaca peserta plan tersebut
drop policy if exists reviews_select on public.reviews;
create policy reviews_select on public.reviews
  for select
  to authenticated
  using (
    author_id = auth.uid()
    or (plan_id is not null and public.is_plan_member(plan_id))
  );

-- Pengguna hanya bisa menulis review miliknya sendiri;
-- untuk review plan, status tiket pengguna pada plan tersebut harus 'finished'
drop policy if exists reviews_insert on public.reviews;
create policy reviews_insert on public.reviews
  for insert
  to authenticated
  with check (
    author_id = auth.uid()
    and (
      plan_id is null
      or exists (
        select 1 from public.plan_members pm
        where pm.plan_id = reviews.plan_id
          and pm.user_id = auth.uid()
          and pm.status = 'finished'
      )
    )
  );

-- Review yang sudah diposting TIDAK DAPAT diubah maupun dihapus (SRS FR-32, no UPDATE/DELETE policy)
