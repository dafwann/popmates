-- ==============================================================================
-- 008_save_top4.sql: RPC untuk Menyimpan 4 Slot Film Favorit (Top 4) Secara Atomik
-- Mengatasi constraint unique (user_id, movie_id) deferrable saat reorder/swap
-- ==============================================================================

create or replace function public.save_top4(p_movie_ids int[])
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_user_id uuid;
  v_slot int;
  v_movie_id int;
  v_len int;
begin
  v_user_id := auth.uid();
  if v_user_id is null then
    raise exception 'Not authenticated';
  end if;

  -- Hapus seluruh slot yang tersimpan untuk user saat ini dalam transaksi atomik
  delete from public.top4_items where user_id = v_user_id;

  if p_movie_ids is null then
    return;
  end if;

  v_len := array_length(p_movie_ids, 1);
  if v_len is null then
    return;
  end if;

  if v_len > 4 then
    raise exception 'Top 4 cannot exceed 4 slots';
  end if;

  for v_slot in 1..v_len loop
    v_movie_id := p_movie_ids[v_slot];
    if v_movie_id is not null then
      insert into public.top4_items (user_id, slot, movie_id)
      values (v_user_id, v_slot, v_movie_id);
    end if;
  end loop;
end;
$$;

grant execute on function public.save_top4(int[]) to authenticated;
