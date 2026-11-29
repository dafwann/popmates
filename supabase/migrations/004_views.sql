-- ==============================================================================
-- 004_views.sql: View ticket_cards dengan security_invoker = true
-- Mengikuti SRS v2.0 Lampiran A.3
-- ==============================================================================

-- View ini menggabungkan plan_members, plans, movies, dan status reviewed.
-- Digunakan oleh: Pop Schedule, Ticket Box, dan Popcorn Bucket tab Journal.
-- Menggunakan security_invoker = true agar mematuhi RLS dari pemanggil (auth.uid()).

create or replace view public.ticket_cards with (security_invoker = true) as
select
  pm.plan_id,
  pm.user_id,
  pm.role,
  pm.status,
  pm.finished_at,
  pm.responded_at,
  p.type,
  p.start_at,
  p.location,
  p.note,
  p.host_id,
  m.id as movie_id,
  m.title,
  m.poster_path,
  m.release_date,
  exists (
    select 1
    from public.reviews r
    where r.plan_id = pm.plan_id
      and r.author_id = pm.user_id
  ) as reviewed
from public.plan_members pm
join public.plans p on p.id = pm.plan_id
join public.movies m on m.id = p.movie_id;
