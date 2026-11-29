# Popmates – Decisions Log

> Setiap keputusan desain atau ambiguitas yang diselesaikan dicatat di sini.
> Format: `KEPUTUSAN-NNN | Fase | Topik | Keputusan | Alasan`

---

## KEPUTUSAN-001 | Fase 0 | Warna "abu" state Canceled

**Keputusan:** Menggunakan `WarmGray #F4F1ED` untuk warna kartu Canceled.

**Alasan:** SRS Tabel 11 menyebut "Abu" tanpa kode hex eksplisit. Design token yang terdefinisi paling mendekati abu adalah WarmGray. Akan divalidasi saat membaca frame Figma `09e-Ticket-Box-Canceled-abu.svg`.

---

## KEPUTUSAN-002 | Fase 0 | Kode tiket di Pop Pass

**Keputusan:** Sementara menggunakan 8 karakter pertama dari `plan_id` (UUID) sebagai kode tiket ditampilkan di Pop Pass.

**Alasan:** SRS FR-29 menyebut "kode" tapi tidak ada kolom `code` di skema tabel `plans` (Lampiran A). Default paling sederhana adalah memotong UUID. Jika user mengkonfirmasi ingin kolom tersendiri, akan ditambahkan migration baru.

---

## KEPUTUSAN-003 | Fase 0 | Filter Comedy di Search tidak ada frame Figma

**Keputusan:** Tetap mengimplementasikan filter Comedy (SRS FR-07 menyebutnya secara eksplisit). Frame Figma `04d` hanya menampilkan Animation; Comedy tidak memiliki frame tersendiri.

**Alasan:** SRS menang atas Figma (SRS §"Jika SRS dan Figma berbeda, SRS menang"). Filter Comedy tetap ada di UI.

---

## KEPUTUSAN-004 | Fase 0 | MovieSearchPicker sebagai modal/bottom-sheet

**Keputusan:** `MovieSearchPicker` diimplementasikan sebagai satu komponen yang dapat dipanggil sebagai modal bottom-sheet dari konteks manapun (Search layar penuh, Top 4, Create Plan).

**Alasan:** Frame Figma `06k–06p` menunjukkan Picker di konteks Top 4; frame `08c–08d` menunjukkan Picker di Create Plan. Agar memenuhi NFR-05 (satu komponen), modal bottom-sheet adalah cara paling fleksibel.

---

## KEPUTUSAN-005 | Fase 0 | Supabase Realtime – default pull-to-refresh

**Keputusan:** Implementasikan Realtime stream untuk badge Tickets (FR-36) sejak awal, tetapi tambahkan fallback pull-to-refresh pada semua layar data karena Realtime belum dikonfirmasi andal (SRS Lampiran B.3).

**Alasan:** Mencegah refactor besar jika Realtime stream bermasalah di production.

---

## KEPUTUSAN-006 | Fase 0 | Filter genre Search: client-side contains

**Keputusan:** Filter genre di Search dilakukan di klien dengan `movie.genreIds.contains(genreId)` (bukan AND – cukup genre_ids mengandung id tersebut).

**Alasan:** SRS FR-07 "disaring di klien lewat genre_ids". Interpretasi contains (OR-like) menghasilkan lebih banyak hasil; sejalan dengan spirit "minimal 10 hasil".

---

## KEPUTUSAN-007 | Fase 1 | RPC is_username_available untuk pre-check register

**Keputusan:** Menambahkan fungsi RPC `is_username_available(p_username text) returns boolean` (security definer, search_path = public) dengan hak eksekusi untuk `anon` dan `authenticated`.

**Alasan:** Memungkinkan layar Register memeriksa ketersediaan username dan memvalidasi formatnya secara instan sebelum memanggil `signUp` (FR-02, Frame 02f).

---

## KEPUTUSAN-008 | Fase 1 | Batas karakter review di database

**Keputusan:** Menambahkan check constraint `check (body is null or char_length(body) <= 500)` pada tabel `reviews`.

**Alasan:** Figma Frame 11 (Write Review) menyertakan counter karakter ulasan teks (0/500). Menjaga integritas data di level database.

---

## KEPUTUSAN-009 | Fase 1 | Policy RLS eksplisit untuk bucket_items & top4_items

**Keputusan:** Melengkapi policy RLS eksplisit untuk `bucket_items` (SELECT, INSERT, DELETE untuk `user_id = auth.uid()`) dan `top4_items` (SELECT, INSERT, UPDATE, DELETE untuk `user_id = auth.uid()`).

**Alasan:** Draf Lampiran A.3 SRS hanya menuliskan catatan dalam tanda kurung. Kebijakan eksplisit menjamin tidak ada kebocoran data antar-pengguna.

---

## KEPUTUSAN-010 | Fase 1 | Pembatalan Plan oleh Host (cancel_plan)

**Keputusan:** Saat Host membatalkan plan Group, hanya tiket berstatus `pending` dan `accepted` yang diubah ke `canceled`. Tiket anggota yang sudah `finished` tetap dipertahankan.

**Alasan:** Mengikuti spesifikasi SRS Bab 5.4: anggota yang telah selesai menonton tidak terpengaruh oleh pembatalan yang dilakukan belakangan oleh Host.

---

## KEPUTUSAN-011 | Fase 3 | Upgrade skeletonizer ke 3.0.0

**Keputusan:** Menggunakan `skeletonizer: ^3.0.0` (menggantikan ^1.4.3).

**Alasan:** Versi Flutter SDK saat ini menambahkan metode `Canvas.clipRSuperellipse` dan `Canvas.drawRSuperellipse` yang belum diimplementasikan pada Skeletonizer 1.4.3, sehingga upgrade ke 3.0.0 wajib agar kompilasi dan testing lulus.

---

## KEPUTUSAN-012 | Fase 3 | Multiple Active Vibe Chips & Title

**Keputusan:** Chip "Pick a vibe" mendukung multi-selection; parameter `with_genres` menggabungkan ID genre dengan pemisah `|` (OR). Judul section menyesuaikan menjadi "Popular in <Vibe1>, <Vibe2>". Bila semua chip dimatikan, section kembali menampilkan "Now Popping" (trending/movie/week).

**Alasan:** Memenuhi ketentuan SRS FR-08 dan Figma frames 03a/03d/03e.

---

## KEPUTUSAN-013 | Fase 3 | Sapaan di Now Popping & Lonceng Dihapus

**Keputusan:** Sapaan di Layar 03 menampilkan "Hi, <username>" (membaca username dari `userMetadata['username']` di sesi Supabase Auth, fallback "Mates" jika belum login). Ikon lonceng notifikasi dihilangkan total.

**Alasan:** SRS Tabel 5 secara eksplisit menentukan penyesuaian: lonceng notifikasi dihapus karena fitur Notifikasi (layar 13) berada di luar lingkup.

---

## KEPUTUSAN-014 | Fase 3 | Flag Debug SKIP_AUTH Sementara

**Keputusan:** Menambahkan flag compile-time `--dart-define=SKIP_AUTH=true` yang hanya berlaku bila `kDebugMode` bernilai true (`AppConfig.isAuthBypassed`).
- Router tidak me-redirect ke `/login` melainkan langsung ke `/popping`.
- Sapaan di Layar 03 menggunakan nama "daffa".
- Inisialisasi Supabase di `main()` dilewati bila `SUPABASE_URL` belum diisi (aplikasi tidak crash).

**Perhatian:** Bypass ini bersifat **SEMENTARA** untuk memfasilitasi preview antarmuka penemuan film tanpa login, dan **WAJIB DIHAPUS** setelah Fase 2 (Pop Access / Auth) selesai diimplementasikan.



