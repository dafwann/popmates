-- ==============================================================================
-- 002_profile_rpc.sql: RPC Pembuatan Profil & Cek Username (SRS v2.1 Lampiran A.2)
-- Menggantikan trigger on_auth_user_created (dihapus pada v2.1)
-- ==============================================================================

-- Pastikan tidak ada trigger/fungsi lama tersisa
drop trigger if exists on_auth_user_created on auth.users;

create or replace function public.is_username_available(p_username text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select not exists (
    select 1 from public.profiles
    where username = lower(trim(p_username))
  );
$$;

create or replace function public.create_profile(p_username text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text := lower(trim(p_username));
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;

  if v_name is null or v_name !~ '^[a-z0-9]{3,15}$' then
    raise exception 'invalid username';
  end if;

  insert into public.profiles (id, username)
  values (auth.uid(), v_name);
exception
  when unique_violation then
    raise exception 'username taken';
end;
$$;

revoke all on function public.is_username_available(text), public.create_profile(text) from public;
grant execute on function public.is_username_available(text), public.create_profile(text) to authenticated;
