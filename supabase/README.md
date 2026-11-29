# Panduan Setup Database Supabase Popmates

Dokumen ini memandu eksekusi skema database, fungsi RPC, RLS, Realtime, dan konfigurasi Supabase Auth untuk aplikasi mobile **Popmates**.

---

## 1. Urutan Menjalankan Migrasi di SQL Editor Supabase

Buka dashboard Supabase proyek Anda, masuk ke menu **SQL Editor**, dan jalankan file-file migrasi di folder `supabase/migrations/` secara berurutan:

1. **`001_tables.sql`**
   Membuat tabel `profiles`, `movies`, `bucket_items`, `top4_items`, `plans`, `plan_members`, `reviews` beserta seluruh constraint dan indeksnya.
2. **`002_trigger.sql`**
   Membuat fungsi dan trigger `handle_new_user()` pada `auth.users` untuk membuat baris di `profiles` secara otomatis saat pendaftaran.
3. **`003_rls.sql`**
   Mengaktifkan Row Level Security (RLS) di seluruh tabel dan mendefinisikan policy akses yang ketat (hanya RPC yang boleh memutasi `plans` dan `plan_members`).
4. **`004_views.sql`**
   Membuat view `ticket_cards` dengan atribut `security_invoker = true` untuk konsumsi layar Schedule, Ticket Box, dan Journal.
5. **`005_functions.sql`**
   Membuat seluruh fungsi RPC: `is_username_available`, `find_profile`, `create_plan`, `respond_invite`, `cancel_plan`, `finish_plan` beserta pengaturan hak akses `grant/revoke`.
6. **`006_cron.sql`**
   Mengaktifkan ekstensi `pg_cron` dan menjadwalkan tugas terjadwal tiap menit untuk otomatis mengubah undangan pending yang kedaluwarsa menjadi declined.
   *(Catatan: pastikan pg_cron diaktifkan terlebih dahulu di Dashboard, lihat bagian 3).*
7. **`007_realtime.sql`**
   Mendaftarkan tabel `plan_members` ke publikasi `supabase_realtime` untuk badge undangan dan pembaruan instan.

---

## 2. Pengaturan Auth di Supabase Dashboard

Pastikan opsi-opsi berikut diatur di dashboard Supabase:

### A. Aktifkan Email Confirmation (FR-39)
1. Buka **Authentication** → **Providers** → **Email**.
2. Pastikan toggle **Enable Email provider** aktif.
3. Aktifkan toggle **Confirm email** (*ON*).
4. Klik **Save**.
   *(Pengguna baru tidak akan bisa login sampai mengonfirmasi tautan yang dikirim ke emailnya).*

### B. Template Email Reset Password dengan Kode OTP (FR-40)
1. Buka **Authentication** → **Email Templates** → **Reset Password**.
2. Ganti konten template email agar memuat token OTP 6 digit. Contoh isi pesan:
   ```html
   <h2>Reset Password Akun Popmates</h2>
   <p>Gunakan kode 6 digit berikut di aplikasi untuk mengatur ulang password Anda:</p>
   <h1 style="letter-spacing: 4px; color: #C9182B;">{{ .Token }}</h1>
   <p>Kode ini berlaku dalam waktu terbatas. Jika Anda tidak meminta reset password, abaikan email ini.</p>
   ```
3. Klik **Save Changes**.

### C. Site URL & Redirect URLs
1. Buka **Authentication** → **URL Configuration**.
2. Set **Site URL** ke domain default Anda (misal `https://<project-id>.supabase.co`).
3. Pada **Redirect URLs**, biarkan default untuk browser confirmation.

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
| **Supabase Realtime** | Stream pada `plan_members` milik user | Uji dengan 2 akun; saat Host membuat plan Group, badge undangan pada Mate harus bertambah secara instan. Fallback: pull-to-refresh & reload on tab change. |
| **SMTP / Email** | Pengiriman kode OTP reset password dan verifikasi akun | Uji daftar akun dengan alamat email Gmail/pribadi. Pastikan email verifikasi masuk ke Inbox/Spam dan template Reset Password menampilkan kode `{{ .Token }}` dengan jelas. |
| **pg_cron** | Auto-expire undangan Pending | Jalankan `select * from cron.job;` di SQL Editor untuk memastikan job `expire-pending-invites` terdaftar. Buat plan group dengan jam mulai 2 menit ke depan, jangan direspons, dan lihat apakah status berubah menjadi `declined` setelah jam tayang lewat. |
| **RLS Keamanan** | Pencegahan akses ilegal | Jalankan query skenario di `supabase/tests.sql` untuk memverifikasi bahwa User A tidak dapat membaca atau memutasi data User B. |
