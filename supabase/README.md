# Panduan Setup Database Supabase Popmates

Dokumen ini memandu eksekusi skema database, fungsi RPC, RLS, Realtime, dan konfigurasi Google Sign-In di Supabase Auth untuk aplikasi mobile **Popmates** (SRS v2.1).

---

## 1. Urutan Menjalankan Migrasi di SQL Editor Supabase

Buka dashboard Supabase proyek Anda, masuk ke menu **SQL Editor**, dan jalankan file-file migrasi di folder `supabase/migrations/` secara berurutan:

1. **`001_tables.sql`**
   Membuat tabel `profiles`, `movies`, `bucket_items`, `top4_items`, `plans`, `plan_members`, `reviews` beserta seluruh constraint dan indeksnya.
2. **`002_profile_rpc.sql`**
   Membuat fungsi RPC `is_username_available(p_username)` dan `create_profile(p_username)` (`security definer`) untuk pengecekan dan pembuatan baris di `profiles` setelah login Google pertama kali (tanpa trigger pada `auth.users`).
3. **`003_rls.sql`**
   Mengaktifkan Row Level Security (RLS) di seluruh tabel dan mendefinisikan policy akses yang ketat (`profiles` tanpa policy INSERT/UPDATE/DELETE langsung; mutasi `plans` dan `plan_members` hanya melalui RPC).
4. **`004_views.sql`**
   Membuat view `ticket_cards` dengan atribut `security_invoker = true` untuk konsumsi layar Schedule, Ticket Box, dan Journal.
5. **`005_functions.sql`**
   Membuat fungsi RPC aksi: `find_profile`, `create_plan`, `respond_invite`, `cancel_plan`, `finish_plan` beserta pengaturan hak akses `grant/revoke`.
   *(Catatan: `005_functions.sql` masih memuat definisi `is_username_available` versi awal dengan grant `anon`; jalankan ulang `002_profile_rpc.sql` setelah `005_functions.sql` bila ingin membatasi eksekusinya hanya untuk role `authenticated`.)*
6. **`006_cron.sql`**
   Mengaktifkan ekstensi `pg_cron` dan menjadwalkan tugas terjadwal tiap menit untuk otomatis mengubah undangan pending yang kedaluwarsa menjadi declined.
   *(Catatan: pastikan pg_cron diaktifkan terlebih dahulu di Dashboard, lihat bagian 3).*
7. **`007_realtime.sql`**
   Mendaftarkan tabel `plan_members` ke publikasi `supabase_realtime` untuk badge undangan dan pembaruan instan.
8. **`008_save_top4.sql`**
   Membuat fungsi RPC atomik untuk menyimpan susunan Top 4.

---

## 2. Pengaturan Auth Google di Supabase Dashboard (SRS v2.1)

1. Buka **Authentication** → **Sign In / Providers** → **Google**.
2. Aktifkan toggle **Enable Sign in with Google**.
3. Isi **Client IDs** (Web Client ID dari Google Cloud) dan **Client Secret** (Web Client Secret hanya dimasukkan di sini, jangan pernah masuk ke repo atau kode aplikasi).
4. Bila diminta, tambahkan Web Client ID (dan Android Client ID) ke **Authorized Client IDs**.
5. Aktifkan **Skip nonce check** hanya apabila muncul error nonce saat pengujian `signInWithIdToken`.
6. Klik **Save**. Tidak diperlukan pengaturan SMTP atau email template karena verifikasi identitas ditangani oleh Google.

---

## 3. Cara Mengaktifkan Ekstensi `pg_cron`

1. Buka menu **Database** → **Extensions**.
2. Cari `pg_cron` di kolom pencarian.
3. Klik tombol toggle atau **Enable** pada `pg_cron`.
4. Setelah aktif, jalankan file `006_cron.sql` di SQL Editor.

> **Catatan Kritis (SRS 2.4 & Lampiran B.3):**
> Pada paket Supabase Free Tier, proyek yang tidak aktif selama seminggu dapat otomatis ter-pause. Saat proyek ter-pause, job `pg_cron` ikut berhenti. Pastikan proyek tetap aktif menjelang presentasi!

---

## 4. Checklist Verifikasi (SRS Lampiran B.3)

| Komponen | Item Pemeriksaan | Status / Tindakan |
|---|---|---|
| **Google Sign-In** | Login dengan 2 akun Google berbeda | Pastikan OAuth consent screen berstatus *In production* (atau daftarkan test user jika *Testing*) dan SHA-1 laptop developer terdaftar di Google Cloud. |
| **Supabase Realtime** | Stream pada `plan_members` milik user | Uji dengan 2 akun; saat Host membuat plan Group, badge undangan pada Mate harus bertambah secara instan. Fallback: pull-to-refresh & polling 30 detik. |
| **pg_cron** | Auto-expire undangan Pending | Jalankan `select * from cron.job;` di SQL Editor untuk memastikan job `expire-pending-invites` terdaftar. Buat plan group dengan jam mulai 2 menit ke depan, jangan direspons, dan lihat apakah status berubah menjadi `declined` setelah jam tayang lewat. |
| **RLS Keamanan** | Pencegahan akses ilegal | Jalankan query skenario di `supabase/tests.sql` untuk memverifikasi bahwa User A tidak dapat membaca atau memutasi data User B. |
