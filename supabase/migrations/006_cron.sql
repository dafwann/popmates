-- ==============================================================================
-- 006_cron.sql: Tugas Terjadwal (pg_cron) untuk Undangan Kedaluwarsa
-- Mengikuti SRS v2.0 FR-27 dan Lampiran A.5
-- ==============================================================================

-- Aktifkan ekstensi pg_cron (memerlukan izin superuser / aktifkan via Supabase Dashboard -> Database -> Extensions)
create extension if not exists pg_cron;

-- Hapus job sebelumnya jika sudah terdaftar
do $$
begin
  if exists (select 1 from cron.job where jobname = 'expire-pending-invites') then
    perform cron.unschedule('expire-pending-invites');
  end if;
end;
$$;

-- Jadwalkan job tiap menit ('* * * * *')
-- Undangan berstatus 'pending' yang jam mulainya (start_at) telah lewat diubah otomatis menjadi 'declined'
select cron.schedule(
  'expire-pending-invites',
  '* * * * *',
  $$
    update public.plan_members pm
    set status = 'declined',
        responded_at = now()
    from public.plans p
    where pm.plan_id = p.id
      and pm.status = 'pending'
      and p.start_at < now()
  $$
);
