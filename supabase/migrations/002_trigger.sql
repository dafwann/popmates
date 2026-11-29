-- ==============================================================================
-- 002_trigger.sql: Trigger Pembuatan Profil Otomatis saat Register
-- Mengikuti SRS v2.0 Lampiran A.2
-- ==============================================================================

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_username text;
begin
  v_username := lower(trim(new.raw_user_meta_data->>'username'));

  if v_username is null or v_username = '' then
    raise exception 'Username is required in user metadata';
  end if;

  insert into public.profiles (id, username)
  values (new.id, v_username);

  return new;
  -- Catatan: jika username sudah ada (melanggar UNIQUE constraint),
  -- transaksi Supabase Auth akan rollback bersih tanpa meninggalkan akun yatim (FR-02).
end;
$$;

-- Pasang trigger pada tabel auth.users
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
