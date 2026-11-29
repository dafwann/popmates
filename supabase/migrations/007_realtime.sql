-- ==============================================================================
-- 007_realtime.sql: Konfigurasi Supabase Realtime
-- Mengikuti SRS v2.0 FR-36, NFR-04
-- ==============================================================================

-- Daftarkan tabel plan_members ke publikasi realtime bawaan Supabase
-- agar aplikasi dapat mendengarkan perubahan undangan baru (pending badge)
-- dan respons undangan secara real-time.

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'plan_members'
  ) then
    alter publication supabase_realtime add table public.plan_members;
  end if;
end;
$$;
