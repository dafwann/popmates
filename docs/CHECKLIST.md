# Popmates – Traceability Checklist

> Status: `✅ Done` | `🔄 Partial` | `⬜ TODO` | `🚫 Out of Scope`

---

## Functional Requirements

| ID | Deskripsi singkat | Status | File utama |
|----|-------------------|--------|------------|
| FR-01 | Login dengan Google (satu tombol native Google Sign-In + `signInWithIdToken`) | ✅ Done (Revisi Fase 2 - v2.1) | `ui/screens/login/login_screen.dart`, `data/supabase/auth_repository.dart` |
| FR-02 | Pilih username (3–15 `[a-z0-9]`, lowercase, debounce `is_username_available`) | ✅ Done (Revisi Fase 2 - v2.1) | `ui/screens/pilih_username/pilih_username_screen.dart`, `core/validators.dart` |
| FR-03 | Username unik, dibuat via RPC `create_profile` (tanpa policy INSERT klien) | ✅ Done (Revisi Fase 2 - v2.1) | `supabase/migrations/002_profile_rpc.sql`, `providers/auth_provider.dart` |
| FR-04 | Sesi dipertahankan; redirect Splash / Login / Pilih username / Now Popping | ✅ Done (Revisi Fase 2 - v2.1) | `core/router.dart`, `providers/auth_provider.dart`, `app.dart` |
| FR-05 | Log out dari Profile (`supabase.auth.signOut` + `GoogleSignIn.signOut` + reset state) | ✅ Done (Revisi Fase 2 - v2.1) | `ui/screens/profile/profile_screen.dart`, `data/supabase/auth_repository.dart` |
| FR-06 | Trending minggu ini, See all, infinite scroll, skeleton, retry | ✅ Done (Fase 3) | `data/tmdb/tmdb_repository.dart`, `ui/screens/now_popping` |
| FR-07 | Search + filter All/Sci-Fi/Animation/Comedy, min 10 hasil | ✅ Done (Fase 3) | `data/tmdb/search_filter_helper.dart`, `ui/widgets/movie_search_picker.dart` |
| FR-08 | Pick a vibe chip → discover genre | ✅ Done (Fase 3) | `data/tmdb/genre_mapping.dart`, `ui/screens/now_popping` |
| FR-09 | Can't decide random 1 film | ✅ Done (Fase 3) | `data/tmdb/tmdb_repository.dart`, `ui/screens/now_popping` |
| FR-10 | Banner Plan movie night → Create Plan | ✅ Done (Fase 3) | `ui/screens/now_popping/now_popping_screen.dart` |
| FR-11 | Movie Details: judul, tahun, durasi, rating, genre, sinopsis, sutradara, 5 aktor | ✅ Done (Fase 3) | `data/models/movie.dart`, `ui/screens/movie_details` |
| FR-12 | Plan to watch → upsert movies + bucket | ✅ Done (Fase 4) | `data/supabase/movie_store_repository.dart`, `data/supabase/bucket_repository.dart`, `ui/screens/movie_details` |
| FR-13 | Tombol Review/See review di Movie Details | ✅ Done (Fase 7) | `ui/screens/movie_details/movie_details_screen.dart`, `providers/movie_details_provider.dart` |
| FR-14 | Tab Bucket: Want to watch, tombol Plan, film hilang saat Finish | ✅ Done (Fase 4) | `data/supabase/bucket_repository.dart`, `providers/bucket_provider.dart`, `ui/widgets/bucket_card.dart`, `ui/screens/bucket` |
| FR-15 | Top 4: pilih film, hapus slot, drag reorder | ✅ Done (Fase 4) | `supabase/migrations/008_save_top4.sql`, `data/supabase/top4_repository.dart`, `providers/top4_provider.dart`, `ui/widgets/top4_grid.dart`, `ui/screens/bucket` |
| FR-16 | Tab Journal: plan Finished, tombol Review/See review | ✅ Done (Fase 7) | `ui/screens/bucket/bucket_screen.dart`, `providers/review_provider.dart` |
| FR-17 | Form Create Plan: MOVIE/TYPE/DATE/TIME/LOCATION/Note validasi | ✅ Done (Fase 5) | `ui/screens/create_plan/create_plan_screen.dart`, `providers/create_plan_provider.dart` |
| FR-18 | Plan Personal: host langsung Accepted, tanpa Accept/Decline | ✅ Done (Fase 5) | `supabase/migrations/005_functions.sql`, `ui/screens/create_plan/create_plan_screen.dart` |
| FR-19 | Plan Group: TAG MATES exact match via find_profile | ✅ Done (Fase 5) | `supabase/migrations/005_functions.sql`, `data/supabase/plan_repository.dart`, `providers/create_plan_provider.dart` |
| FR-20 | Save plan → upsert movies + create_plan RPC → Schedule | ✅ Done (Fase 5) | `supabase/migrations/005_functions.sql`, `data/supabase/plan_repository.dart`, `providers/create_plan_provider.dart` |
| FR-21 | Pop Schedule: kalender + list Accepted+Finished-belum-review | ✅ Done (Fase 6A) | `lib/ui/screens/pop_schedule/pop_schedule_screen.dart`, `core/ticket_rules.dart` |
| FR-22 | Cancel → cancel_plan RPC, konfirmasi dialog | ✅ Done (Fase 6A) | `data/supabase/ticket_repository.dart`, `ui/screens/pop_schedule` |
| FR-23 | Finish → finish_plan RPC, disabled sebelum start_at | ✅ Done (Fase 6A) | `data/supabase/ticket_repository.dart`, `core/ticket_rules.dart`, `ui/screens/pop_schedule` |
| FR-24 | Kartu Finished di Schedule → Review; hilang setelah review | ✅ Done (Fase 6A & 7) | `core/ticket_rules.dart`, `ui/widgets/ticket_card_widget.dart` |
| FR-25 | Ticket Box: semua kartu + tab filter | ✅ Done (Fase 6B) | `ui/screens/ticket_box/ticket_box_screen.dart` |
| FR-26 | Accept/Decline → respond_invite RPC | ✅ Done (Fase 6B) | `data/supabase/ticket_repository.dart`, `ui/screens/ticket_box` |
| FR-27 | pg_cron expire Pending otomatis tiap menit | ✅ Done (Fase 1: SQL cron) | `supabase/migrations/006_cron.sql` |
| FR-28 | State selain Pending = tampil saja di Ticket Box | ✅ Done (Fase 6B) | `ui/widgets/ticket_card_widget.dart`, `ui/screens/ticket_box` |
| FR-29 | Pop Pass: badge state, tiket, daftar mates, Accept/Decline bila Pending | ✅ Done (Fase 6C) | `lib/ui/screens/pop_pass/pop_pass_screen.dart`, `core/ticket_rules.dart`, `data/models/pop_pass_data.dart` |
| FR-30 | Write Review: bintang 1–10 wajib, teks opsional | ✅ Done (Fase 7) | `ui/screens/write_review/write_review_screen.dart`, `core/review_rules.dart` |
| FR-31 | Peserta review dari plan otomatis (Solo / Group) | ✅ Done (Fase 7) | `ui/screens/write_review/write_review_screen.dart`, `data/supabase/review_repository.dart` |
| FR-32 | Review final, tidak bisa edit/hapus | ✅ Done (Fase 1: no UPDATE/DELETE, Fase 7 UI) | `supabase/migrations/003_rls.sql`, `ui/screens/write_review` |
| FR-33 | Mates Review: info film, kartu tiap peserta, Average from N | ✅ Done (Fase 7) | `ui/screens/mates_review/mates_review_screen.dart`, `core/review_rules.dart` |
| FR-34 | Satu review per user per plan; satu mandiri per user per film | ✅ Done (Fase 1 & 7) | `supabase/migrations/001_tables.sql`, `data/supabase/review_repository.dart` |
| FR-35 | Profile: username, email, Watched, Reviews, Top 4, Reset, Log out | ✅ Done (Fase 7) | `ui/screens/profile/profile_screen.dart`, `providers/profile_provider.dart` |
| FR-36 | Badge tab Tickets = jumlah Pending, Realtime | ✅ Done (Fase 6B) | `providers/ticket_provider.dart`, `ui/widgets/main_shell.dart` |
| FR-37 | State hanya berubah saat tombol ditekan (kecuali FR-27) | ✅ Done (Fase 1: RLS + RPC) | `supabase/migrations/003_rls.sql`, `005_functions.sql` |
| FR-38 | State Finished/Canceled/Declined final | ✅ Done (Fase 6C) | `lib/ui/screens/pop_pass/pop_pass_screen.dart`, `supabase/migrations/005_functions.sql` |
| FR-39 | Saran username awal dari email (`suggestUsername` + sufiks angka acak bila dipakai) | ✅ Done (Revisi Fase 2 - v2.1) | `core/validators.dart`, `providers/auth_provider.dart` |
| FR-40 | Penanganan error Google Sign-In (dibatalkan, jaringan, ditolak); tanpa Reset password | ✅ Done (Revisi Fase 2 - v2.1) | `data/supabase/auth_repository.dart`, `ui/screens/login/login_screen.dart` |

---

## Non-Functional Requirements

| ID | Kategori | Status | Catatan |
|----|----------|--------|---------|
| NFR-01 | Platform Android | ✅ Done (Fase 0) | `--platforms=android`, org `com.popmates` |
| NFR-02 | Performa ≤3 detik, skeleton | 🔄 Partial | Skeleton widget ada; implementasi per-layar di fase berikutnya |
| NFR-03 | RLS + keamanan | ⬜ TODO | SQL migrations belum ditulis |
| NFR-04 | Realtime Ticket Box + badge | ✅ Done (Fase 6B) | `providers/ticket_provider.dart`, `ui/widgets/main_shell.dart` |
| NFR-05 | Satu TicketCard, satu MovieSearchPicker | ✅ Done (Fase 6A/6B) | `ui/widgets/ticket_card_widget.dart`, `ui/widgets/movie_search_picker.dart` |
| NFR-06 | Error + retry semua daftar | 🔄 Partial | `ErrorRetry` widget terpasang di Now Popping, Search, Details |
| NFR-07 | Privasi: review Solo hanya penulis | ✅ Done (Fase 1: RLS) | `supabase/migrations/003_rls.sql` |
| NFR-08 | Layer UI/provider/repository | ✅ Done (Fase 7) | Architecture pattern followed across all feature screens |
| NFR-09 | Data TMDB minimal (upsert) | ✅ Done (Fase 4) | `data/supabase/movie_store_repository.dart` |
| NFR-10 | Unit + widget test | ✅ Done (Fase 7) | 132 unit & widget tests lulus |
| NFR-11 | APK build | ⬜ TODO | `flutter build apk --release` di fase akhir |
| NFR-12 | Token + `GOOGLE_WEB_CLIENT_ID` via `--dart-define`, tanpa `SKIP_AUTH` | ✅ Done (Revisi Fase 2 - v2.1) | `config.dart`, `.env.example`, `.vscode/launch.json` |
| NFR-13 | Supabase operasional | ⬜ TODO | Manual setup sebelum presentasi |
| NFR-14 | Autentikasi Google (Google Cloud + provider Google Supabase, tanpa SMTP) | 🔄 Partial (Kode & docs siap; verifikasi konsol manual) | `README.md`, `supabase/README.md` |
