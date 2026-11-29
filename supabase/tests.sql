-- ==============================================================================
-- supabase/tests.sql: Skenario Pengujian Manual Skema Database Popmates
-- Jalankan query blok per blok di SQL Editor Supabase untuk memverifikasi fungsionalitas.
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- PERSIAPAN DATA DUMMY UNTUK PENGUJIAN
-- ------------------------------------------------------------------------------

-- Simulasikan dua user id (ganti dengan UUID akun riil Anda jika ingin menguji autentikasi nyata)
-- Misalnya kita gunakan:
-- User A (Host): '11111111-1111-1111-1111-111111111111' -> username: usera
-- User B (Mate): '22222222-2222-2222-2222-222222222222' -> username: userb
-- User C (Stranger): '33333333-3333-3333-3333-333333333333' -> username: userc

-- 0. Insert profiles dummy & movie dummy
insert into public.movies (id, title, poster_path, release_date)
values (550, 'Fight Club', '/pB8BM7pdSp6B6Ih7QZ4DrQ3PmJK.jpg', '1999-10-15')
on conflict (id) do nothing;

-- ------------------------------------------------------------------------------
-- SKENARIO 1: is_username_available
-- ------------------------------------------------------------------------------
-- Cek username yang belum ada (harus TRUE)
select public.is_username_available('popmateslover');

-- Cek username terlalu pendek < 3 karakter (harus FALSE)
select public.is_username_available('ab');

-- Cek username dengan karakter ilegal simbol/spasi (harus FALSE)
select public.is_username_available('user_name');

-- ------------------------------------------------------------------------------
-- SKENARIO 2: find_profile (Exact match & Diri sendiri)
-- ------------------------------------------------------------------------------
-- Login/set session sebagai User A
-- Jalankan find_profile dengan username User B
-- Hasil: Baris User B muncul (id, 'userb')
-- Jalankan find_profile dengan username User A sendiri -> Hasil: KOSONG (mencegah tag diri sendiri)

-- ------------------------------------------------------------------------------
-- SKENARIO 3: create_plan (Personal & Group)
-- ------------------------------------------------------------------------------
-- A. Personal Plan
-- Harus berhasil membuat plan dengan 1 tiket host berstatus 'accepted'
-- select public.create_plan(
--   p_movie_id => 550,
--   p_type => 'personal',
--   p_start_at => now() + interval '2 hours',
--   p_location => 'Kamar Kos'
-- );

-- B. Group Plan tanpa mate -> Harus ERROR: 'group plan needs at least one mate'
-- select public.create_plan(
--   p_movie_id => 550,
--   p_type => 'group',
--   p_start_at => now() + interval '2 hours',
--   p_mates => '{}'
-- );

-- C. Group Plan dengan start_at di masa lalu -> Harus ERROR: 'start_at must be in the future'
-- select public.create_plan(
--   p_movie_id => 550,
--   p_type => 'group',
--   p_start_at => now() - interval '1 hour',
--   p_mates => array['22222222-2222-2222-2222-222222222222'::uuid]
-- );

-- D. Group Plan Valid: Host berstatus 'accepted', Mate berstatus 'pending'
-- select public.create_plan(
--   p_movie_id => 550,
--   p_type => 'group',
--   p_start_at => now() + interval '3 hours',
--   p_location => 'Bioskop CGV',
--   p_note => 'Bawa jaket',
--   p_mates => array['22222222-2222-2222-2222-222222222222'::uuid]
-- );

-- ------------------------------------------------------------------------------
-- SKENARIO 4: respond_invite (Accept & Decline)
-- ------------------------------------------------------------------------------
-- A. Mate menerima undangan yang valid sebelum start_at
-- Status berubah dari 'pending' menjadi 'accepted', responded_at terisi now()
-- select public.respond_invite('<plan_id_uuid>', true);

-- B. Mate menerima undangan yang start_at-nya SUDAH LEWAT
-- Harus ERROR: 'invitation expired' (SRS Aturan Keras 4)
-- select public.respond_invite('<expired_plan_id>', true);

-- C. Mate menolak undangan
-- Status berubah menjadi 'declined'
-- select public.respond_invite('<plan_id_uuid>', false);

-- ------------------------------------------------------------------------------
-- SKENARIO 5: cancel_plan (Host vs Mate)
-- ------------------------------------------------------------------------------
-- A. Host membatalkan plan Group:
-- Seluruh anggota berstatus 'pending' dan 'accepted' berubah menjadi 'canceled'
-- Peserta yang sudah 'finished' TIDAK ikut berubah.
-- select public.cancel_plan('<plan_id_uuid>');

-- B. Mate membatalkan tiketnya sendiri:
-- Hanya tiket mate tersebut yang berubah menjadi 'canceled'; tiket host tetap 'accepted'.

-- ------------------------------------------------------------------------------
-- SKENARIO 6: finish_plan (Jam Server & Pembersihan Bucket)
-- ------------------------------------------------------------------------------
-- Masukkan film ke Want to Watch User A
-- insert into public.bucket_items (user_id, movie_id) values (auth.uid(), 550);

-- A. Finish SEBELUM start_at:
-- Harus ERROR: 'not started yet' (SRS Aturan Keras 4)
-- select public.finish_plan('<future_plan_id>');

-- B. Finish SETELAH start_at:
-- Tiket berubah menjadi 'finished', finished_at terisi now(),
-- dan baris film 550 di bucket_items otomatis TERHAPUS dalam transaksi yang sama.
-- Cek:
-- select status, finished_at from public.plan_members where plan_id = '<plan_id>' and user_id = auth.uid();
-- select * from public.bucket_items where user_id = auth.uid() and movie_id = 550; -- Harus 0 baris

-- ------------------------------------------------------------------------------
-- SKENARIO 7: Uji Row Level Security (RLS)
-- ------------------------------------------------------------------------------
-- A. User C (bukan anggota plan) mencoba select plan milik User A & B:
-- select * from public.plans where id = '<plan_id_milik_A_dan_B>';
-- Hasil: 0 baris (Terlindungi oleh RLS!)

-- B. User mencoba insert/update langsung ke plans tanpa RPC:
-- insert into public.plans (host_id, type, movie_id, start_at) values (auth.uid(), 'personal', 550, now());
-- Hasil: Error violation / 0 rows (Tidak ada policy insert langsung).

-- ------------------------------------------------------------------------------
-- SKENARIO 8: Uji Reviews (Immutability & Constraint)
-- ------------------------------------------------------------------------------
-- A. Coba update review yang sudah tersimpan:
-- update public.reviews set rating = 5 where id = '<review_id>';
-- Hasil: Error RLS violation (Tidak ada policy UPDATE untuk reviews - SRS FR-32).

-- B. Coba delete review yang sudah tersimpan:
-- delete from public.reviews where id = '<review_id>';
-- Hasil: Error RLS violation (Tidak ada policy DELETE).

-- C. Coba beri rating di luar rentang 1-10 (misal: 11 atau 0):
-- insert into public.reviews (author_id, movie_id, rating) values (auth.uid(), 550, 11);
-- Hasil: Error check constraint rating between 1 and 10.

-- D. Coba isi body ulasan > 500 karakter:
-- Hasil: Error check constraint char_length(body) <= 500.
