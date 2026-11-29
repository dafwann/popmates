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

---

## KEPUTUSAN-015 | Fase 4 | RPC save_top4 untuk Update Atomik Top 4

**Keputusan:** Dibuat migration `supabase/migrations/008_save_top4.sql` dengan RPC `save_top4(p_movie_ids int[])` untuk menyimpan susunan 4 slot Top 4 pengguna.

**Alasan:** Tabel `top4_items` memiliki constraint `unique (user_id, movie_id) deferrable initially deferred`. Saat pengguna menukar posisi slot (reorder) atau mengosongkan lalu mengganti slot, pengubahan baris per baris lewat HTTP REST rentan memicu konflik unique constraint atau meninggalkan data dalam keadaan tidak konsisten bila jaringan terputus di tengah jalan. RPC `save_top4` mengeksekusi penghapusan dan pemasukan slot dalam satu transaksi atomik. Di sisi Dart, `Top4Repository` tetap menyediakan fallback aman untuk skenario testing/offline.

---

## KEPUTUSAN-016 | Fase 4 | Komponen Reusable Top4Grid (2x2 Grid Interaktif)

**Keputusan:** Membuat widget reusable `Top4Grid` di `lib/ui/widgets/top4_grid.dart` yang mengimplementasikan layout 2x2 sesuai frame Figma 06e–06j dan 14a–14b.
- Pada mode normal: Menampilkan poster, nomor urut slot (1..4), judul film, dan navigasi ke Movie Details.
- Pada mode edit: Menampilkan tombol silang `x` untuk mengosongkan slot, petunjuk drag handle, dan slot kosong dengan border putus-putus (`_DashedBorderPainter`) serta tombol `Add film` yang memanggil `MovieSearchPicker`.
- Drag & Drop: Diimplementasikan menggunakan `LongPressDraggable<int>` dan `DragTarget<int>` bawaan Flutter tanpa menambahkan paket eksternal.

**Alasan:** Memenuhi ketentuan FR-15 dan spesifikasi Fase 4 bahwa komponen Top 4 harus dapat dipakai ulang pada Layar 14 (Profile) di Fase 7.

---

## KEPUTUSAN-017 | Fase 5 | Tag Mates Exact Match UX (FR-19)

**Keputusan:** Mengikuti ketentuan FR-19 dan alur frame 08h..08n:
- Input username di-debounce (~300ms) sebelum memanggil RPC `find_profile`.
- Hasil pencarian ditampilkan sebagai tile search result (08j) dengan inisial avatar dan label `Tap to add`. Username TIDAK otomatis menjadi chip sebelum pengguna menekan tile tersebut (08i).
- Penolakan ditampilkan sebagai teks peringatan merah: diri sendiri (08m), tidak ditemukan (08l), dan duplikat (08n).
- Setelah ditekan, username menjadi chip merah dengan ikon silang `x` untuk menghapus (08k).

**Alasan:** Menjaga privasi agar tidak menampilkan daftar pengguna (mencegah enumerasi user), serta memastikan akurasi pengguna yang diundang ke plan Group.

---

## KEPUTUSAN-018 | Fase 5 | Validasi Waktu Masa Lalu Klien & Server (FR-17)

**Keputusan:** Validasi tanggal dan jam masa lalu dilakukan secara responsif di sisi klien: jika gabungan tanggal dan waktu yang dipilih < waktu perangkat, teks peringatan `Tanggal dan jam tidak boleh sudah lewat` ditampilkan (08o) dan tombol Save plan dinonaktifkan. Server PostgreSQL tetap menjadi penentu akhir saat RPC `create_plan` dijalankan (`p_start_at <= now()`).

**Alasan:** Memberikan feedback instan yang ramah di antarmuka (mencegah kegagalan HTTP roundtrip yang tidak perlu) sekaligus menjamin integritas data di level database.

---

## KEPUTUSAN-019 | Fase 5 | Preservasi Data Form saat Gagal Simpan (FR-20 / 08q)

**Keputusan:** Jika RPC `create_plan` gagal (akibat jaringan atau error server), banner/toast merah `Gagal menyimpan plan. Coba lagi.` ditampilkan di atas tombol Save plan, sementara seluruh data form (film yang dipilih, tipe, tanggal, waktu, lokasi, daftar mates, dan catatan) tetap utuh dipertahankan.

**Alasan:** Sesuai spesifikasi frame Figma 08q agar pengguna tidak perlu mengisi ulang form dari awal jika terjadi gangguan koneksi sesaat.

---

## KEPUTUSAN-020 | Fase 6A | Penyaringan Klien untuk Pop Schedule (FR-21)

**Keputusan:** Pop Schedule mengambil seluruh tiket pengguna dari view `ticket_cards` lalu menyaring tiket di sisi klien: hanya tiket dengan status `accepted` dan `finished` dengan `reviewed = false` yang ditampilkan pada jadwal dan titik kalender. Tiket berstatus `pending`, `declined`, dan `canceled` disaring keluar.

**Alasan:** Memenuhi ketentuan FR-21 dan menyederhanakan sinkronisasi antara Pop Schedule dan Ticket Box dengan satu sumber data `TicketProvider`.

---

## KEPUTUSAN-021 | Fase 6A | Warna State Canceled & Role Host Meta Label

**Keputusan:** Warna kartu dan badge `Canceled` menggunakan border abu `#B8B1AB` / `#CFC8C2` dengan fill `#EFEBE7` (sesuai SVG Figma frame 09e dan 10f). Meta label tiket Group menampilkan `GROUP · HOST (YOU)` bila user saat ini adalah host, atau `GROUP` bila host adalah user lain (karena kolom `host_username` tidak langsung ada di view `ticket_cards` 004_views.sql).

**Alasan:** Menjaga kesetiaan desain terhadap frame Figma 09e dan 10f tanpa memerlukan modifikasi migrasi SQL skema view yang sudah stabil.

---

## KEPUTUSAN-022 | Fase 6B | Supabase Realtime Fallback & Polling Ringan (FR-36, NFR-04)

**Keputusan:** `TicketProvider` mendengarkan perubahan realtime pada tabel `plan_members` dengan filter `user_id = auth.uid()`. Bila koneksi realtime mengalami kegagalan, timeout, atau lingkungan tidak mendukung web socket (misal pada unit/widget test), provider tidak mengalami crash melainkan jatuh ke fallback polling ringan (setiap 30 detik) serta menyediakan pull-to-refresh pada UI.

**Alasan:** Memenuhi ketentuan FR-36 dan NFR-04 serta mencegah kegagalan aplikasi akibat instabilitas jaringan socket di perangkat mobile.

---

## KEPUTUSAN-023 | Fase 6B | Dynamic Pending Badge pada Bottom Navigation

**Keputusan:** Badge jumlah undangan Pending pada tab Tickets dihitung langsung dari `TicketProvider.pendingCount` (jumlah tiket berstatus `pending`) dan diintegrasikan secara reaktif ke `MainShell` melalui `context.watch<TicketProvider?>()?.pendingCount ?? 0`.

**Alasan:** Memastikan badge jumlah undangan tertunda tampil secara konsisten di seluruh 5 tab navigasi utama tanpa duplikasi pemanggilan database.

---

## KEPUTUSAN-024 | Fase 6C | Implementasi Pop Pass (Screen 10) & Format Kode Tiket

**Keputusan:** 
1. Format kode tiket (FR-29, UC18) dihitung secara murni di klien menggunakan fungsi `generateTicketCode(planId, hostUsername)` dengan struktur `POP-<4_HEX_PLAN_ID>-<HOST_USERNAME_UPPERCASE>`, contoh `POP-0421-ALEX`.
2. Halaman Pop Pass menampilkan tiket terperinci dengan area poster & status badge, garis perforasi berlekuk (notch cutout), tag ADMIT · MATES (untuk Group) atau ADMIT · ONE (untuk Personal), detail tayang & lokasi, daftar Mates (avatar & status), grafik barcode (berwarna `#B8B1AB` jika Canceled/Declined atau `#292525` untuk status aktif/finished), serta kode tiket unik.
3. Bagian bawah tiket menyediakan aksi kontekstual: tombol Accept & Decline pada status Pending (dengan handling loading dan error jam tayang lewat); catatan "Cancel dan Finish dilakukan di Pop Schedule" pada status Accepted; dan catatan "Status ini final dan tidak dapat diubah" pada status final (Declined, Canceled, Finished).
4. Navigasi menuju Pop Pass diarahkan dari tap kartu tiket di Ticket Box maupun Pop Schedule ke rute `/tickets/:planId`.

**Alasan:** Memenuhi FR-29, FR-38, dan frame 10a-10i secara presisi sesuai spesifikasi SRS dan Figma.








