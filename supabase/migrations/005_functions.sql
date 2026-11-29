-- ==============================================================================
-- 005_functions.sql: Fungsi Aksi RPC Popmates
-- Mengikuti SRS v2.0 Lampiran A.4 dan penyesuaian Fase 1
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. is_username_available(p_username text)
-- Memeriksa ketersediaan username sebelum proses signUp
-- Dapat dipanggil oleh 'anon' dan 'authenticated'
-- ------------------------------------------------------------------------------
create or replace function public.is_username_available(p_username text)
returns boolean
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_normalized text;
begin
  v_normalized := lower(trim(p_username));

  -- Validasi regex: 3-15 karakter, hanya huruf kecil dan angka
  if v_normalized !~ '^[a-z0-9]{3,15}$' then
    return false;
  end if;

  return not exists (
    select 1 from public.profiles
    where username = v_normalized
  );
end;
$$;

-- ------------------------------------------------------------------------------
-- 2. find_profile(p_username text)
-- Pencarian username exact match untuk fitur TAG MATES (SRS FR-19)
-- Hanya mengembalikan baris jika cocok persis dan bukan diri sendiri
-- ------------------------------------------------------------------------------
create or replace function public.find_profile(p_username text)
returns table (id uuid, username text)
language sql
stable
security definer
set search_path = public
as $$
  select id, username
  from public.profiles
  where username = lower(trim(p_username))
    and id <> auth.uid();
$$;

-- ------------------------------------------------------------------------------
-- 3. create_plan(...)
-- Membuat plan (Personal atau Group) dan anggotanya dalam satu transaksi (SRS FR-20)
-- Host otomatis Accepted; Tiap mate berstatus Pending.
-- ------------------------------------------------------------------------------
create or replace function public.create_plan(
  p_movie_id int,
  p_type text,
  p_start_at timestamptz,
  p_location text default null,
  p_note text default null,
  p_mates uuid[] default '{}'
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_plan_id uuid;
  v_mate_id uuid;
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;

  if p_type not in ('personal', 'group') then
    raise exception 'invalid plan type: %', p_type;
  end if;

  if p_start_at <= now() then
    raise exception 'start_at must be in the future';
  end if;

  if p_type = 'group' and coalesce(array_length(p_mates, 1), 0) = 0 then
    raise exception 'group plan needs at least one mate';
  end if;

  -- Pastikan film ada di tabel movies sebelum foreign key diverifikasi
  if not exists (select 1 from public.movies where id = p_movie_id) then
    raise exception 'movie % not found in movies cache', p_movie_id;
  end if;

  -- 1. Insert ke tabel plans
  insert into public.plans (host_id, type, movie_id, start_at, location, note)
  values (auth.uid(), p_type, p_movie_id, p_start_at, p_location, p_note)
  returning id into v_plan_id;

  -- 2. Insert host sebagai 'host' dengan status 'accepted'
  insert into public.plan_members (plan_id, user_id, role, status, responded_at)
  values (v_plan_id, auth.uid(), 'host', 'accepted', now());

  -- 3. Jika plan Group, insert masing-masing mate sebagai 'mate' dengan status 'pending'
  if p_type = 'group' then
    foreach v_mate_id in array p_mates loop
      if v_mate_id <> auth.uid() then
        insert into public.plan_members (plan_id, user_id, role, status)
        values (v_plan_id, v_mate_id, 'mate', 'pending')
        on conflict (plan_id, user_id) do nothing;
      end if;
    end loop;
  end if;

  return v_plan_id;
end;
$$;

-- ------------------------------------------------------------------------------
-- 4. respond_invite(p_plan_id uuid, p_accept boolean)
-- Menanggapi undangan Pending (Accept atau Decline) (SRS FR-26)
-- Server menolak Accept jika start_at sudah lewat.
-- ------------------------------------------------------------------------------
create or replace function public.respond_invite(
  p_plan_id uuid,
  p_accept boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_start_at timestamptz;
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;

  select start_at into v_start_at
  from public.plans
  where id = p_plan_id;

  if not found then
    raise exception 'plan not found';
  end if;

  if p_accept and v_start_at <= now() then
    raise exception 'invitation expired';
  end if;

  update public.plan_members
  set status = case when p_accept then 'accepted' else 'declined' end,
      responded_at = now()
  where plan_id = p_plan_id
    and user_id = auth.uid()
    and status = 'pending';

  if not found then
    raise exception 'no pending invitation';
  end if;
end;
$$;

-- ------------------------------------------------------------------------------
-- 5. cancel_plan(p_plan_id uuid)
-- Membatalkan plan:
-- - Jika Host: membatalkan semua anggota Pending dan Accepted (Finished tidak disentuh).
-- - Jika Mate: hanya membatalkan tiket Accepted miliknya sendiri.
-- ------------------------------------------------------------------------------
create or replace function public.cancel_plan(p_plan_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_host_id uuid;
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;

  select host_id into v_host_id
  from public.plans
  where id = p_plan_id;

  if not found then
    raise exception 'plan not found';
  end if;

  if v_host_id = auth.uid() then
    -- Host membatalkan: ubah seluruh tiket status pending dan accepted menjadi canceled
    -- Peserta yang sudah berstatus 'finished' TIDAK terpengaruh (SRS 5.4)
    update public.plan_members
    set status = 'canceled'
    where plan_id = p_plan_id
      and status in ('pending', 'accepted');
  else
    -- Mate membatalkan: hanya ubah tiket miliknya yang accepted
    update public.plan_members
    set status = 'canceled'
    where plan_id = p_plan_id
      and user_id = auth.uid()
      and status = 'accepted';
  end if;

  if not found then
    raise exception 'nothing to cancel';
  end if;
end;
$$;

-- ------------------------------------------------------------------------------
-- 6. finish_plan(p_plan_id uuid)
-- Menandai film telah selesai ditonton dalam satu transaksi (SRS FR-23):
-- - Validasi tiket berstatus Accepted
-- - Validasi start_at <= now() menggunakan jam server
-- - Ubah status menjadi Finished dan set finished_at
-- - Hapus baris film tersebut dari bucket_items milik pemanggil
-- ------------------------------------------------------------------------------
create or replace function public.finish_plan(p_plan_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_movie_id int;
  v_start_at timestamptz;
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;

  select movie_id, start_at into v_movie_id, v_start_at
  from public.plans
  where id = p_plan_id;

  if not found then
    raise exception 'plan not found';
  end if;

  -- Jam server adalah penentu akhir (SRS Aturan Keras 4)
  if v_start_at > now() then
    raise exception 'not started yet';
  end if;

  update public.plan_members
  set status = 'finished',
      finished_at = now()
  where plan_id = p_plan_id
    and user_id = auth.uid()
    and status = 'accepted';

  if not found then
    raise exception 'ticket is not accepted';
  end if;

  -- Hapus film dari Want to watch (Bucket) milik user yang melakukan Finish
  delete from public.bucket_items
  where user_id = auth.uid()
    and movie_id = v_movie_id;
end;
$$;

-- ------------------------------------------------------------------------------
-- 7. Hak Akses (REVOKE & GRANT)
-- ------------------------------------------------------------------------------

-- Cabut semua hak eksekusi dari public
revoke all on function public.is_username_available(text) from public;
revoke all on function public.find_profile(text) from public;
revoke all on function public.create_plan(int, text, timestamptz, text, text, uuid[]) from public;
revoke all on function public.respond_invite(uuid, boolean) from public;
revoke all on function public.cancel_plan(uuid) from public;
revoke all on function public.finish_plan(uuid) from public;

-- is_username_available dibuka untuk anon dan authenticated
grant execute on function public.is_username_available(text) to anon, authenticated;

-- Fungsi lain hanya untuk pengguna authenticated
grant execute on function public.find_profile(text) to authenticated;
grant execute on function public.create_plan(int, text, timestamptz, text, text, uuid[]) to authenticated;
grant execute on function public.respond_invite(uuid, boolean) to authenticated;
grant execute on function public.cancel_plan(uuid) to authenticated;
grant execute on function public.finish_plan(uuid) to authenticated;
