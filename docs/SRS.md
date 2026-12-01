**POPMATES**

**Software Requirements Specification (SRS)**

Aplikasi Mobile Perencana Jadwal Menonton Film Bersama Teman

| **Keterangan** | **Isian** |
| --- | --- |
| Mata Kuliah | Pemrograman Mobile |
| Nama Aplikasi | PopMates (Flutter dan Dart) |
| Teknologi | Flutter, Dart, Provider, Supabase (Auth, PostgreSQL, Realtime, pg_cron), TMDB API |
| Versi Dokumen | 2.2 (memperbarui v2.1 sesuai implementasi terbaru: UI Full English, Plan Movie Time, 15 genre, 10 vibe, Journal solo + ★ x/10, Ticket Box Accept/Decline, Top 4 auto-save, ikon PopMates) |
| Tanggal | 30 November 2026 |
| Acuan Desain | Popmates UI/UX Figma dan prototipe popmates-v3 (acuan tampilan; penyesuaian di Tabel 5) serta dokumen GAMBARAN_POPMATES |

**Daftar Isi**

1. Pendahuluan (termasuk ringkasan perubahan dari versi 1.0)

2. Deskripsi Umum

3. Kebutuhan Antarmuka Eksternal

4. Kebutuhan Fungsional

5. Aturan Bisnis dan Model State

6. Kebutuhan Non-Fungsional

7. Pemodelan Sistem (Use Case, Flowchart per Halaman, DFD, ERD, Rancangan Database)

Lampiran A. Draf SQL Inti Supabase

Lampiran B. Keputusan dan Hal yang Perlu Diverifikasi

# 1. Pendahuluan

## 1.1 Tujuan

Dokumen ini menjabarkan kebutuhan perangkat lunak aplikasi mobile Popmates secara lengkap: fungsi setiap halaman, perilaku setiap tombol beserta state-nya, aturan bisnis, serta model sistem berupa use case, flowchart, DFD, dan ERD. Dokumen menjadi acuan bersama anggota kelompok dalam perancangan, implementasi, dan pengujian.

Versi 2.2 menyelaraskan SRS v2.1 dengan implementasi kode terbaru: seluruh antarmuka (UI) menggunakan Bahasa Inggris, tombol autentikasi `"Continue with Google"` dan layar `"Choose username"`, penamaan `"Plan Movie Time"`, 15 filter genre pencarian, 10 opsi *Pick a vibe*, pengayaan rating TMDB di Bucket, auto-save Top 4, penggabungan review solo `"Watched before"` ke Journal dengan format rating `★ X/10`, pembatasan tombol Ticket Box hanya `Accept`/`Decline`, pengurutan terbaru di Schedule & Ticket Box, tampilan username host pada plan Group, serta ikon launcher dan label aplikasi `PopMates`. Versi 2.1 sebelumnya mengganti autentikasi email-password v2.0 menjadi Google Sign-In native Android. Ringkasan perubahan ada di bagian 1.6.

## 1.2 Lingkup Produk

Popmates membantu pengguna menemukan film, merencanakan jadwal menonton (sendiri atau bersama teman melalui tag username), mengelola undangan, menandai film selesai ditonton, lalu menulis ulasan dan rating. Data film, poster, dan rating umum berasal dari TMDB API. Data akun, jadwal, undangan, dan ulasan disimpan di Supabase. Aplikasi dikemas sebagai file APK/AAB Android; tidak ada server buatan sendiri yang perlu di-hosting.

## 1.3 Definisi, Akronim, dan Istilah

**Tabel 1. Daftar istilah**

| **Istilah** | **Arti** |
| --- | --- |
| Pop Access | Fitur autentikasi: Login dengan Google ("Continue with Google"), Choose username (pertama kali), Log out |
| Now Popping | Beranda berisi film populer minggu ini, pencarian, Plan Movie Time, Pick a vibe, dan Can't decide |
| Popcorn Bucket | Halaman berisi tab Bucket (Want to watch), Top 4, dan Journal |
| Pop Schedule | Kalender dan daftar jadwal yang sudah pasti (Accepted) serta Finished yang belum di-review |
| Ticket Box | "Surat masuk": seluruh kartu plan milik user dengan state dan tab filter (hanya aksi Accept/Decline) |
| Pop Pass | Tiket digital berisi detail plan dan daftar mates |
| Mates Review | Halaman hasil review (Solo maupun Group) |
| Pick a vibe / Picks | 10 chip mood (Laugh, Thrill, Feel, Wonder, Chill, Mind-Bending, Romantic, Nostalgic, Adrenaline, Cozy) yang dipetakan ke genre TMDB |
| Plan | Rencana menonton satu film pada tanggal dan jam tertentu; tipe Personal atau Group |
| Host / Mate | Pembuat plan / user yang ditag di plan Group |
| State | Status tiket anggota plan: Pending, Accepted, Declined, Canceled, Finished |
| MovieSearchPicker | Satu komponen pencarian film yang dipakai ulang di Search, Top 4, dan Create Plan |
| Supabase | Backend-as-a-Service (Auth, PostgreSQL, Realtime, pg_cron) yang di-host oleh Supabase |
| RLS | Row Level Security: aturan akses per baris di PostgreSQL; satu-satunya penjaga data karena anon key berada di aplikasi |
| RPC | Pemanggilan fungsi database dari aplikasi (rpc() di supabase_flutter); dijalankan sebagai satu transaksi |
| TMDB | The Movie Database, sumber data film dan rating umum |
| SRS, FR, NFR, UC | Software Requirements Specification, Functional Requirement, Non-Functional Requirement, Use Case |
| Google Sign-In | Login memakai akun Google lewat pemilih akun bawaan Android; Google memberi ID token yang ditukar Supabase menjadi sesi (signInWithIdToken), tanpa browser dan tanpa deep link |
| Web client ID | Client ID OAuth jenis Web dari Google Cloud; dipakai sebagai serverClientId di aplikasi dan didaftarkan di Supabase (bukan rahasia). Client secret hanya di Supabase |

## 1.4 Referensi

- GAMBARAN_POPMATES (dokumen gambaran aplikasi kelompok)

- Popmates UI/UX Figma dan prototipe popmates-v3 (acuan tampilan; belum final, lihat Tabel 5 untuk penyesuaian)

- Dokumentasi TMDB API (trending, search, discover, movie details dengan credits)

- Dokumentasi Supabase (Auth, Row Level Security, Database Functions, Realtime, pg_cron) dan paket supabase_flutter

## 1.5 Sistematika Dokumen

Bab 2 memberi gambaran umum, Bab 3 antarmuka, Bab 4 kebutuhan fungsional, Bab 5 aturan bisnis dan state, Bab 6 kebutuhan non-fungsional, dan Bab 7 seluruh diagram pemodelan serta rancangan database. Lampiran A memuat draf SQL inti dan Lampiran B memuat keputusan serta hal yang masih harus diverifikasi.

## 1.6 Ringkasan Perubahan dari Versi 1.0 dan 2.0

**Tabel 2a. Perubahan versi 2.1 (autentikasi Google)**

| **Aspek** | **Versi 2.0** | **Versi 2.1 (final)** |
| --- | --- | --- |
| Cara masuk | Register dan Login email + password | Satu tombol "Lanjut dengan Google"; Register = Login |
| Username | Diisi saat Register | Dipilih sekali di layar 02 Pilih username setelah login Google pertama; diberi saran otomatis dari email |
| Verifikasi email | Email verifikasi Supabase Auth | Ditangani Google; tidak ada email dari aplikasi |
| Reset password | OTP 6 digit dari Login dan Profile | Dihapus (tidak ada password Popmates) |
| Pembuatan profil | Trigger handle_new_user | RPC create_profile (security definer); trigger dihapus |
| SMTP | Batas kirim email diuji, SMTP sendiri bila perlu | Tidak diperlukan |
| Konfigurasi | URL dan anon key Supabase | Ditambah GOOGLE_WEB_CLIENT_ID (dart-define); provider Google di Supabase; client ID Android per SHA-1 developer di Google Cloud |

Alasan keputusan: menghindari ketergantungan SMTP dan batas kirim email, memakai verifikasi identitas Google, serta menyederhanakan alur. Username tetap diperlukan karena teman men-tag lewat username (exact match), sedangkan Google hanya menyediakan email dan nama.


**Tabel 2. Perubahan utama versi 2.0**

| **Aspek** | **Versi 1.0** | **Versi 2.0 (final)** |
| --- | --- | --- |
| Backend | Firebase Authentication + Cloud Firestore | Supabase: Auth + PostgreSQL + Realtime + pg_cron |
| Hosting | Tidak dibahas | Frontend langsung di APK/AAB; backend sudah di-host Supabase; tidak ada server sendiri |
| Login | Username + Password (username dipetakan ke email internal) | Google Sign-In (v2.1; sebelumnya Email + Password pada v2.0) |
| Register | Display name, Username, Password | Tidak ada layar Register; pengguna baru memilih username di layar 02 Pilih username (v2.1) |
| Identitas | Display name dan @username | Hanya username (tampil di app); email tampil di Profile |
| Reset password | Tidak ada | Tidak ada (v2.1: tidak ada password Popmates) |
| Data film di database | Snapshot di tiap dokumen | Satu tabel movies (id, title, poster_path, release_date); tabel lain menyimpan movie_id |
| Daftar film | Film populer (tidak spesifik) | trending/movie/week tanpa toggle; chip memakai discover |
| Search | Cari dengan filter All, Sci-Fi, Animation, Comedy | search/movie + saring genre di klien (minimal 10 hasil, maks 3 halaman); satu MovieSearchPicker dipakai ulang |
| Rating | TMDB per 10, rating user 1 sampai 5 | Semua tampil sebagai bintang skala 10; rating user 1 sampai 10; rating TMDB 0.0 tetap tampil |
| Movie Details | Judul, tahun, durasi, rating, genre, sinopsis | Ditambah sutradara dan maksimal 5 aktor (baris teks) |
| Tag mates | Cari username di Firestore | Exact match lewat fungsi database; hasil harus muncul dulu baru bisa dipilih |
| Finish dan Bucket | Dua penulisan terpisah | Satu fungsi database finish_plan (cek jam server, ubah status, hapus dari Bucket) dalam satu transaksi |
| Pending kedaluwarsa (FR-27) | Ditulis saat Ticket Box dibuka | Otomatis oleh pg_cron tiap menit; Accept ditolak server bila jam mulai lewat |
| Cancel dan Finish plan lewat | Tidak dijelaskan | Boleh, tanpa penanda |
| Profile | Nama, @username, bio, Watched, Reviews, Mates, Top 4 | Username, email, Watched, Reviews, Top 4, detail akun; Mates, nama, bio, dan reset password dihapus |
| Review mandiri | Beberapa review per film | Satu review mandiri per user per film |
| Platform | Android dan iOS | Android (APK/AAB lewat GitHub Release) |
| NFR baru | - | Testing (unit dan widget), deployment, token TMDB lewat --dart-define, operasional Supabase, autentikasi Google (Google Cloud, web client ID, SHA-1) |

# 2. Deskripsi Umum

## 2.1 Perspektif Produk

Popmates adalah aplikasi mobile mandiri (Flutter, dirilis untuk Android) dengan arsitektur klien yang berbicara langsung ke dua layanan eksternal: Supabase (akun, data aplikasi, real-time terbatas) dan TMDB API (data film). Seluruh kode antarmuka, provider, dan repository berjalan di HP pengguna setelah APK dipasang. State aplikasi dikelola dengan Provider.

*Gambar 1. Arsitektur sistem Popmates*

## 2.2 Fungsi Utama Produk

**Tabel 3. Fungsi utama dan layar terkait**

| **Fitur (nama di UI)** | **Fungsi** | **Layar** |
| --- | --- | --- |
| Pop Access | Login dengan Google, Pilih username (pertama kali), Log out | 01 Login, 02 Pilih username, 14 Profile |
| Now Popping | Film populer minggu ini, pencarian, filter genre, Pick a vibe, Can't decide | 03 Now Popping, 04 Search, 05 Movie Details |
| Popcorn Bucket | Want to watch, Top 4 (4 kartu film pilihan user), Journal (riwayat Finished) | 06 Popcorn Bucket |
| Pop Schedule | Kalender dan list plan Accepted, tombol Cancel dan Finish, Review untuk Finished | 07 Pop Schedule, 08 Create Plan |
| Ticket Box | Surat masuk: semua kartu plan per state; Accept/Decline untuk undangan | 09 Ticket Box, 10 Pop Pass |
| Mates Review | Menulis dan melihat ulasan dengan rating bintang 1 sampai 10 | 11 Write Review, 12 Mates Review |
| Profile | Username, email, statistik, Top 4, Log out | 14 Profile |

## 2.3 Karakteristik Pengguna

**Tabel 4. Aktor sistem**

| **Aktor** | **Deskripsi** |
| --- | --- |
| Pengguna | Penonton film berusia remaja sampai dewasa yang sudah memiliki akun. Aktor umum untuk seluruh fungsi. |
| Host | Pengguna yang membuat plan. Pada plan Group dapat men-tag mates dan membatalkan plan untuk semua. |
| Mate | Pengguna yang ditag host. Dapat Accept atau Decline undangan, lalu Cancel, Finish, dan Review pada tiketnya sendiri. |
| TMDB API | Aktor sekunder: penyedia data film, poster, dan rating umum |
| Supabase | Aktor sekunder: autentikasi, penyimpanan data, aturan akses (RLS), dan tugas terjadwal (pg_cron) |

## 2.4 Batasan

- Dibangun dengan Flutter dan Dart; state management Provider; backend Supabase.

- Data film bergantung pada ketersediaan dan batas pemakaian TMDB API.

- Perubahan state plan hanya terjadi lewat tombol, dengan satu pengecualian yang dijalankan sistem (FR-27).

- Seluruh pengguna harus memiliki akun; tidak ada mode tamu.

- Aplikasi memerlukan internet untuk semua fitur; tidak ada mode offline (data tidak disimpan lokal).

- Proyek Supabase gratis dapat otomatis di-pause bila lama tidak aktif; job pg_cron ikut berhenti saat itu.

## 2.5 Asumsi dan Ketergantungan

- Perangkat Android terhubung internet saat memuat film dan menyimpan data.

- Login memakai akun Google yang ada di perangkat (Google Play Services wajib; emulator harus memakai image Google Play). Verifikasi email ditangani Google, sehingga aplikasi tidak mengirim email apa pun. Aplikasi mendaftarkan web client ID di dart-define dan client ID Android (package name + SHA-1 tiap developer) di Google Cloud. Status OAuth consent screen harus In production agar pengguna di luar daftar test user dapat login (Lampiran B).

- Username disimpan huruf kecil dan dijamin unik oleh constraint UNIQUE di tabel profiles. Baris profiles dibuat oleh RPC create_profile setelah pengguna memilih username (tanpa trigger). Email tidak disimpan di tabel profiles (hanya di auth.users) agar tidak dapat dibaca user lain.

- Anon key Supabase berada di aplikasi dan memang dirancang demikian; keamanan data sepenuhnya bergantung pada RLS yang aktif di semua tabel. Service_role key tidak boleh masuk aplikasi maupun repository.

- Waktu mulai plan disimpan sebagai timestamptz dan ditampilkan sesuai zona waktu perangkat (WITA di Makassar).

## 2.6 Di Luar Lingkup Versi Ini

- Notifications (layar 13) dan push notification. Pengganti ringan: badge angka Pending pada tab Tickets.

- Spin & Watch (roda acak). Fungsi acak dipenuhi oleh Can't decide.

- Edit plan, edit atau hapus review, edit profil (username tidak dapat diganti), dan membatalkan state Finished, Canceled, atau Declined (bersifat final).

- Statistik Mates, nama tampilan, dan bio di Profile.

- Mode offline dan database lokal (sqflite atau Hive).

- Rilis iOS. Autocomplete username pada tag mates adalah bonus bila waktu cukup (versi wajib: exact match).

# 3. Kebutuhan Antarmuka Eksternal

## 3.1 Antarmuka Pengguna

Desain mengikuti Figma: frame mobile 390 x 844, font Bricolage Grotesque, tombol dan field berbentuk pill, kartu radius 18 sampai 24. Warna: Red #C9182B, Bright red #E52B38, Cream #FFF0D8, Butter #FFD36A, Background #FFF9F3, Ink #292525, Muted #817B78, Line #E9E2DC, Green #3B7D62. Navigasi bawah 5 tab: Popping, Bucket, Schedule, Tickets, Profile (tab aktif merah). Rating di seluruh aplikasi tampil sebagai bintang; rating TMDB berbentuk ikon bintang dan angka skala 10 (mis. ★ 7.8).

**Tabel 5. Penyesuaian Figma dan prototipe terhadap keputusan versi 2.0 dan 2.1**

| **Layar** | **Di Figma/prototipe sekarang** | **Harus diubah menjadi** |
| --- | --- | --- |
| 01 Login | Field Username; teks "Demo: demo / demo" | Maskot ember popcorn animasi dan judul Popmates, satu tombol "Continue with Google"; hapus field, teks demo, tautan Register dan Lupa password. State: default, loading, error (dibatalkan, jaringan, akun ditolak) |
| 02 Register | Display name, Username, Password | Ganti menjadi 02 Choose username (layar baru, belum ada di Figma): satu field username bergaya field Register lama (anti-spasi), hint aturan, saran otomatis dari email, status ketersediaan, tombol Save disabled sampai valid |
| 03 Now Popping | Sapaan memakai nama; ikon lonceng | Sapaan memakai username; lonceng dihapus; banner "Plan Movie Time" dengan maskot popcorn animasi; 10 chip Pick a vibe; judul "Now Popping" = trending minggu ini |
| 11 Write Review | Bintang "4 / 5"; bagian TAG MATES | Bintang 1 sampai 10 ("7 / 10"); bagian TAG MATES dihapus (peserta ditentukan otomatis, FR-31) |
| 12 Mates Review | Average dari bintang 5 | Average from N mates skala 10 |
| 14 Profile | Nama, @demo, bio, statistik Watched, Reviews, Mates; tombol Notifications | Username, email, statistik Watched dan Reviews saja; bagian Detail akun dan Log out; hapus Mates, nama, bio, Notifications, dan tombol Reset password |
| Kartu film | Menampilkan tahun, genre, dan rating | Hapus teks genre dari kartu; tampilkan tahun dan rating ★ skala 10 (0.0 tetap tampil). Genre hanya di Movie Details |
| Reset password | Tidak ada layar | Frame Reset password dan tautan terkait dihapus (tidak ada password Popmates) |
| Semua daftar | Data contoh statis | Data dari TMDB dan Supabase; skeleton saat loading; pesan error dan Retry |

**Tabel 6. Daftar layar aktif dan keterkaitan kebutuhan**

| **Layar** | **Elemen utama** | **Fungsi** | **FR** |
| --- | --- | --- | --- |
| 01 Login | Maskot popcorn animasi, tombol Continue with Google | Masuk dengan akun Google | FR-01, 04, 40 |
| 02 Choose username | Field username (anti-spasi), hint, status ketersediaan, Save | Membuat profil pengguna baru | FR-02, 03, 39 |
| 03 Now Popping | Find a movie..., Plan Movie Time, Now Popping, 10 Pick a vibe, Can't decide | Beranda penemuan film | FR-06 s.d. 10 |
| 04 Search | Kolom cari, 15 filter genre TMDB scroll horizontal | Mencari film | FR-07 |
| 05 Movie Details | Info film, sutradara, aktor, Plan to watch, Review / See review | Detail film | FR-11 s.d. 13 |
| 06 Popcorn Bucket | Tab Bucket, Journal, Top 4; Want to watch; Plan | Daftar tonton, Top 4, riwayat | FR-14 s.d. 16 |
| 07 Pop Schedule | Kalender, filter Personal/Group, kartu, Cancel, Finish, Review | Jadwal pasti | FR-21 s.d. 24 |
| 08 Create Plan | MOVIE, TYPE, DATE, TIME, LOCATION, TAG MATES (username), Note, Save plan | Membuat plan | FR-17 s.d. 20 |
| 09 Ticket Box | Tab All, Pending, Accepted, Declined, Canceled, Finished; Accept, Decline | Surat masuk | FR-25 s.d. 28, 36 |
| 10 Pop Pass | Badge state, tiket, daftar mates, Accept/Decline (Pending) | Detail tiket | FR-29 |
| 11 Write Review | Bintang 1 sampai 10, ulasan, Post review | Menulis review | FR-30 s.d. 32 |
| 12 Mates Review | Info film, Average from N mates, kartu review | Hasil review | FR-33, 34 |
| 14 Profile | Username, email, statistik, Top 4 Edit, Log out | Profil user | FR-05, 35 |

## 3.2 Antarmuka Perangkat Lunak

**Tabel 7. Antarmuka layanan eksternal**

| **Layanan** | **Penggunaan** |
| --- | --- |
| TMDB API | trending/movie/week (Now Popping); search/movie (Search, MovieSearchPicker); discover/movie dengan with_genres dan sort_by=popularity.desc (Pick a vibe), serta page acak 1 sampai 20 dan vote_count.gte=200 (Can't decide); movie/{id} dengan append_to_response=credits (Movie Details) |
| Supabase Auth | Login Google lewat signInWithIdToken (provider Google), Log out, sesi pengguna. Pemilih akun lewat paket google_sign_in |
| Supabase Database (PostgreSQL) | Tabel profiles, movies, bucket_items, top4_items, plans, plan_members, reviews; view; fungsi (RPC); trigger pembuat profil; aturan akses RLS |
| Supabase Realtime | Pembaruan Ticket Box dan badge undangan (FR-36) lewat stream pada plan_members milik user |
| pg_cron (ekstensi Supabase) | Job tiap menit yang mengubah undangan Pending yang jam mulainya sudah lewat menjadi Declined (FR-27) |

## 3.3 Antarmuka Komunikasi

Semua komunikasi memakai HTTPS. Atribusi TMDB ditampilkan sesuai ketentuan penggunaan TMDB. Token TMDB dan konfigurasi sensitif diberikan saat build lewat --dart-define dan tidak di-commit ke repository.

# 4. Kebutuhan Fungsional

Kebutuhan bernomor FR-39 dan FR-40 adalah tambahan versi 2.0 dan didefinisikan ulang di versi 2.1; nomor lain dipertahankan dari versi 1.0 agar rujukan tetap konsisten.

## 4.1 Pop Access

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-01 | Sistem menyediakan Login dengan Google (satu tombol "Continue with Google" di 01 Login) memakai google_sign_in dan Supabase Auth signInWithIdToken. Login dan Register adalah satu alur. Tombol menampilkan loading selama proses dan dinonaktifkan agar tidak ditekan ganda. | Wajib |
| FR-02 | Setelah login berhasil, sistem membaca baris profiles untuk auth.uid(). Bila belum ada, pengguna diarahkan ke 02 Choose username. Aturan username: 3 sampai 15 karakter, satu kata, hanya huruf dan angka (tanpa spasi di awal, tengah, maupun akhir, dan tanpa simbol/garis bawah); input diubah otomatis ke huruf kecil dan memblokir spasi. Tombol Save disabled sampai format valid dan username tersedia (dicek lewat is_username_available dengan debounce); hint aturan tampil di bawah field. | Wajib |
| FR-03 | Username harus unik (constraint UNIQUE). Profil dibuat lewat RPC create_profile, yang memvalidasi format dan membaca auth.uid() dari sesi (aplikasi tidak mengirim id). Error "username taken" dan "invalid username" ditampilkan sebagai pesan ramah. Tidak ada policy INSERT langsung pada profiles. | Wajib |
| FR-04 | Sesi login dipertahankan oleh supabase_flutter. Router mengarahkan berdasarkan sesi dan keberadaan profil: belum login ke 01 Login; login tanpa profil ke 02 Pilih username; lengkap ke 03 Now Popping. | Wajib |
| FR-05 | Log out dari 14 Profile memanggil signOut Supabase dan GoogleSignIn.signOut, lalu kembali ke 01 Login. | Wajib |
| FR-39 | Layar 02 Pilih username mengisi field awal dengan saran dari bagian depan email (huruf kecil, hanya huruf dan angka; ditambah "pop" bila kurang dari 3 karakter; dipotong 15 karakter) dan memeriksa ketersediaannya otomatis. Bila sudah dipakai, ditambahkan 2 sampai 3 angka acak yang tetap menjaga panjang maksimal 15. Pengguna boleh mengganti saran. | Wajib |
| FR-40 | Penanganan kegagalan login: pembatalan pemilih akun, gagal jaringan, dan akun ditolak menampilkan pesan di 01 Login tanpa menutup aplikasi; pengguna dapat mencoba lagi. Tidak ada kebutuhan verifikasi email dan Reset password. | Wajib |

## 4.2 Now Popping, Search, Movie Details

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-06 | Menampilkan film trending minggu ini dari TMDB (trending/movie/week, tanpa toggle hari/minggu) berupa poster, judul, dan rating TMDB sebagai ★ skala 10 (rating 0.0 tetap ditampilkan), serta tautan See all. Paging trending sudah terkonfirmasi lewat tes Postman (halaman 2 berisi film berbeda dari halaman 1; TMDB membatasi maksimal 500 halaman, 20 film per halaman): See all menampilkan daftar yang memuat halaman berikutnya saat pengguna menggulir ke bawah (infinite scroll). Kartu film tidak menampilkan teks genre (genre hanya di Movie Details). Loading memakai skeleton; gagal memuat menampilkan pesan dan tombol retry. | Wajib |
| FR-07 | Find a movie... membuka 04 Search memakai komponen MovieSearchPicker (dipakai ulang di Top 4 dan Create Plan). Pencarian memakai search/movie dengan 15 filter genre TMDB scroll horizontal (All, Action, Adventure, Animation, Comedy, Crime, Documentary, Drama, Family, Fantasy, Horror, Mystery, Romance, Sci-Fi, Thriller) yang disaring di klien lewat genre_ids. Bila hasil tersaring kurang dari 10, sistem memuat halaman berikutnya secara otomatis sampai minimal 10 film atau maksimal 3 halaman. Hasil kosong menampilkan empty state. | Wajib |
| FR-08 | Pick a vibe (10 opsi: Laugh, Thrill, Feel, Wonder, Chill, Mind-Bending, Romantic, Nostalgic, Adrenaline, Cozy): tiap chip dipetakan ke genre TMDB (Tabel 8). Chip dapat dinyalakan dan dimatikan secara horizontal; chip aktif memuat daftar film dari discover/movie dengan with_genres dan sort_by=popularity.desc. Bila tidak ada chip aktif, daftar kembali ke trending. | Wajib |
| FR-09 | Can't decide: sistem mengambil 1 film acak dari discover/movie dengan page acak 1 sampai 20 dan vote_count.gte=200 (supaya film tidak asing), memakai genre chip Pick a vibe yang aktif (semua genre bila tidak ada), lalu menampilkannya sebagai 1 kartu film. Tap kartu membuka 05 Movie Details; menekan tombol lagi mengacak ulang. | Wajib |
| FR-10 | Banner Plan Movie Time (dilengkapi maskot popcorn animasi) membuka 08 Create Plan. | Wajib |
| FR-11 | Movie Details menampilkan data TMDB: judul, tahun, durasi, rating TMDB (★ skala 10, 0.0 tetap tampil), genre, sinopsis (Story), sutradara, dan maksimal 5 aktor sebagai baris teks. Data diambil dengan movie/{id}?append_to_response=credits dan tidak disimpan di database. | Wajib |
| FR-12 | Plan to watch menyisipkan film ke tabel movies (upsert tanpa menimpa data yang sudah ada), lalu menambahkannya ke Want to watch; film yang sudah ada di Bucket tidak diduplikasi. | Wajib |
| FR-13 | Tombol Review membuka 11 Write Review (mode Solo - Watched before) bila film belum pernah di-review mandiri oleh user; setelah review diposting tombol berubah menjadi See review (ke 12). | Wajib |

**Tabel 8. Pemetaan Pick a vibe ke genre TMDB**

| **Chip** | **Genre TMDB (id)** | **Keterangan** |
| --- | --- | --- |
| Laugh | Comedy (35) |  |
| Thrill | Thriller (53), Horror (27) | Genre digabung dengan OR (pemisah │) |
| Feel | Drama (18), Romance (10749) | Genre digabung dengan OR |
| Wonder | Fantasy (14), Science Fiction (878), Adventure (12) | Genre digabung dengan OR |
| Chill | Family (10751), Animation (16) | Genre digabung dengan OR |
| Mind-Bending | Science Fiction (878), Mystery (9648) | Genre digabung dengan OR |
| Romantic | Romance (10749), Drama (18) | Genre digabung dengan OR |
| Nostalgic | History (36), Music (10402), Family (10751) | Genre digabung dengan OR |
| Adrenaline | Action (28), Adventure (12), Thriller (53) | Genre digabung dengan OR |
| Cozy | Animation (16), Comedy (35), Family (10751) | Genre digabung dengan OR |
| Filter Search | Action (28), Adventure (12), Animation (16), Comedy (35), Crime (80), Documentary (99), Drama (18), Family (10751), Fantasy (14), Horror (27), Mystery (9648), Romance (10749), Sci-Fi (878), Thriller (53) | 15 opsi (+ All) disaring di klien dari genre_ids hasil search/movie |

## 4.3 Popcorn Bucket

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-14 | Tab Bucket menampilkan Want to watch (judul, tahun, rating TMDB yang diperkaya dari TMDB API bila tabel movies belum menyimpan nilai rating, serta tombol Plan untuk membuka 08 dengan MOVIE terisi). Film keluar dari Bucket saat user menekan Finish pada plan film tersebut: baris Bucket dihapus oleh fungsi finish_plan dalam transaksi yang sama dengan perubahan status (FR-23). | Wajib |
| FR-15 | Top 4: mengetuk slot kosong (+ Add film) membuka MovieSearchPicker lalu langsung menyimpan pilihan ke Supabase (save_top4 / fallback upsert) secara otomatis; mode Edit memungkinkan kosongkan slot (x), urutkan (drag), dan Save. Satu film tidak boleh di 2 slot; film di-upsert ke movies lebih dulu. | Wajib |
| FR-16 | Tab Journal menampilkan semua plan Finished milik user (solo maupun group) DAN ulasan solo "Watched before" (plan_id IS NULL), urut terbaru di atas, dengan lebar kartu penuh seragam dengan Schedule/Ticket Box serta nama host pada plan Group. Kartu belum di-review memiliki tombol Review (ke 11); kartu sudah di-review memiliki tombol See review (ke 12) dan format rating 1 ikon bintang + angka/10 (★ X/10). | Wajib |

## 4.4 Create Plan

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-17 | Form berisi MOVIE (dipilih lewat MovieSearchPicker), TYPE (Group/Personal), DATE, TIME, LOCATION, dan Note. MOVIE, DATE, TIME wajib; tanggal dan jam yang sudah lewat ditolak. Save plan disabled bila belum valid. | Wajib |
| FR-18 | Plan Personal: host langsung berstatus Accepted dan tanpa tombol Accept/Decline. | Wajib |
| FR-19 | Plan Group: kolom TAG MATES wajib minimal 1. Host mengetik username secara lengkap (exact match). Sistem mencari lewat fungsi database find_profile dan menampilkan hasilnya; hasil harus muncul lebih dulu, baru dapat di-klik untuk ditambahkan sebagai chip. Ditolak bila tidak ditemukan, sama dengan diri sendiri, atau duplikat. Chip dapat dihapus. Pencarian tidak mengembalikan daftar user (mencegah penelusuran). | Wajib |
| FR-20 | Save plan menyisipkan film ke movies (upsert), lalu memanggil fungsi create_plan yang menulis plan dan plan_members dalam satu transaksi: host Accepted, tiap mate Pending. Kartu muncul di Ticket Box mate. Setelah berhasil kembali ke 07 Pop Schedule. | Wajib |

## 4.5 Pop Schedule

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-21 | Menampilkan kalender (tanggal berisi kartu diberi titik) dan list terurut dari plan yang paling baru dibuat di paling atas. List hanya berisi kartu milik user aktif (user_id = auth.uid()) berstatus Accepted serta Finished yang belum di-review, dengan filter Personal dan Group, serta label GROUP · HOST <USERNAME> / HOST (YOU). Plan Pending, Declined, dan Canceled tidak tampil di sini. | Wajib |
| FR-22 | Kartu Accepted memiliki tombol Cancel yang selalu tampil, termasuk untuk plan yang jam mulainya sudah lewat (tanpa penanda khusus). Setelah konfirmasi, fungsi cancel_plan mengubah state menjadi Canceled. Host group yang Cancel mengubah semua anggota Pending/Accepted menjadi Canceled (yang sudah Finished tidak terpengaruh); mate yang Cancel hanya mengubah tiketnya sendiri. | Wajib |
| FR-23 | Kartu Accepted memiliki tombol Finish yang disabled sampai jam mulai (hint: Available at showtime). Setelah jam mulai, Finish memanggil fungsi finish_plan yang dalam satu transaksi: memeriksa state Accepted dan now() >= start_at memakai jam server (bukan jam HP), mengubah state menjadi Finished, dan menghapus film itu dari Bucket user. Finish boleh untuk plan yang sudah lewat tanpa penanda. Untuk plan group, tiap peserta menekan Finish sendiri dan hanya Bucket miliknya yang terhapus. | Wajib |
| FR-24 | Kartu Finished menampilkan tombol Review (ke 11). Setelah review diposting, kartu hilang dari Schedule dan tetap ada di Journal. Status "sudah di-review" tidak disimpan sebagai flag, melainkan dihitung dari ada atau tidaknya baris review. | Wajib |

## 4.6 Ticket Box dan Pop Pass

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-25 | Ticket Box menampilkan seluruh kartu plan milik user yang sedang login (difilter ketat user_id = auth.uid(), mengecualikan Host dari daftar undangan Pending) berwarna sesuai state, terurut dari plan terbaru dibuat di paling atas, dengan tab All, Pending, Accepted, Declined, Canceled, Finished dan label host GROUP · HOST <USERNAME>. | Wajib |
| FR-26 | Kartu Pending milik mate memiliki tombol Accept dan Decline yang memanggil fungsi respond_invite. Accept mengubah state menjadi Accepted dan kartu masuk Schedule; Decline mengubah state menjadi Declined. Server menolak Accept bila start_at sudah lewat. | Wajib |
| FR-27 | Undangan Pending yang jam mulainya sudah lewat otomatis menjadi Declined tanpa aksi user dan tanpa perlu user membuka aplikasi. Perubahan dilakukan job pg_cron di Supabase yang berjalan tiap menit dan menyimpan state Declined ke database; jeda maksimal sekitar 1 menit. Job hanya berjalan selama proyek Supabase aktif. | Wajib |
| FR-28 | Kartu di Ticket Box hanya menampilkan tombol Accept dan Decline untuk undangan Pending milik mate (tidak ada tombol Cancel, Finish, Review, maupun See review). Cancel, Finish, dan Review dilakukan lewat Pop Schedule atau Journal. | Wajib |
| FR-29 | Pop Pass menampilkan badge state, tiket (film, tanggal, lokasi, kode), dan daftar mates (@username beserta statusnya). Accept/Decline hanya tampil bila Pending. | Wajib |
| FR-36 | Ikon tab Tickets menampilkan badge angka undangan Pending, diperbarui lewat Supabase Realtime. | Sebaiknya |

## 4.7 Review

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-30 | Write Review: rating bintang 1 sampai 10 wajib dan ulasan teks opsional. Tombol Post review disabled sebelum bintang dipilih. Film disisipkan ke movies (upsert) bila belum ada. | Wajib |
| FR-31 | Peserta review ditentukan otomatis dari plan: Solo hanya penulis; Group mates yang Accepted. Tidak ada field tag. Review mandiri dari Movie Details berlabel Solo - Watched before. | Wajib |
| FR-32 | Review yang sudah diposting tidak dapat diedit atau dihapus (database tidak menyediakan policy update dan delete). | Wajib |
| FR-33 | Mates Review menampilkan info film, kartu review tiap peserta (bintang adalah rating user skala 10, bukan rating TMDB), dan Average from N mates yang dihitung dari peserta yang sudah review. | Wajib |
| FR-34 | Satu plan Finished memiliki satu review per user (unik pada plan dan penulis). Review mandiri bersifat terpisah dari review plan dan dibatasi satu review per user per film (unik pada penulis dan film). Menonton ulang dilakukan lewat plan baru. | Wajib |

## 4.8 Profile dan Aturan Umum

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-35 | Profile menampilkan username dan email (dibaca dari sesi login), statistik Watched (jumlah tiket Finished) dan Reviews (jumlah review pada plan yang tampil di Journal), Top 4 dengan tombol Edit, bagian detail akun dan Log out. Review mandiri (Watched before) tidak dihitung dalam Reviews. Statistik Mates, nama, dan bio tidak ada. | Wajib |
| FR-37 | State plan hanya berubah saat tombol ditekan, kecuali FR-27 yang dijalankan sistem (pg_cron). | Wajib |
| FR-38 | State Finished, Canceled, dan Declined bersifat final dan tidak dapat dikembalikan. | Wajib |

# 5. Aturan Bisnis dan Model State

State melekat pada tiket tiap anggota plan (plan_members), bukan pada plan secara keseluruhan. Plan Personal memiliki 1 tiket (host); plan Group memiliki 1 tiket per orang.

## 5.1 Definisi State

**Tabel 9. Definisi state**

| **State** | **Arti** | **Awal terbentuk** |
| --- | --- | --- |
| Pending | Undangan menunggu respons mate | Mate ditag di plan Group |
| Accepted | Plan pasti akan ditonton | Plan Personal, host group, atau mate menekan Accept |
| Declined | Undangan ditolak | Mate menekan Decline, atau job pg_cron setelah jam mulai lewat saat masih Pending |
| Canceled | Plan dibatalkan | Cancel pada Accepted (boleh walau jam sudah lewat), atau host membatalkan plan Group |
| Finished | Film sudah ditonton | Finish pada Accepted, sejak jam mulai (boleh walau jam sudah lewat) |

## 5.2 Aturan Tombol

**Tabel 10. Aturan tombol dan state**

| **Tombol** | **Lokasi** | **Kondisi** | **Hasil (fungsi server)** |
| --- | --- | --- | --- |
| Accept / Decline | Ticket Box, Pop Pass | State Pending; Accept ditolak bila jam mulai lewat | Accepted / Declined (respond_invite) |
| Cancel | Pop Schedule (kartu Accepted) | Selalu tampil, dengan konfirmasi; boleh walau jam sudah lewat | Canceled (cancel_plan) |
| Finish | Pop Schedule (kartu Accepted) | Aktif sejak jam mulai (jam server); sebelum itu disabled | Finished + film keluar dari Bucket (finish_plan) |
| Review | Schedule (Finished, belum review); Journal (Finished, belum review) | State Finished | Ke 11 Write Review |
| See review | Journal (sudah review); Movie Details (review mandiri) | Review sudah ada | Ke 12 Mates Review |
| Review (Movie Details) | 05 Movie Details | Belum ada review mandiri | Ke 11, mode Solo - Watched before |
| Continue with Google | 01 Login | Selalu tampil; disabled saat loading | Sesi Supabase; ke 02 Choose username bila profil belum ada, selain itu ke 03 |
| Save (username) | 02 Choose username | Format valid (tanpa spasi) dan username tersedia | create_profile; ke 03 Now Popping |

## 5.3 Visibilitas Kartu per Halaman

**Tabel 11. Visibilitas kartu**

| **State** | **Pop Schedule** | **Ticket Box** | **Journal** | **Warna kartu** |
| --- | --- | --- | --- | --- |
| Pending | Tidak | Ya | Tidak | Butter |
| Accepted | Ya | Ya | Tidak | Hijau #3B7D62 |
| Declined | Tidak | Ya | Tidak | Merah |
| Canceled | Tidak | Ya | Tidak | Abu |
| Finished | Ya, sampai di-review | Ya | Ya, selalu | Ink #292525 |

## 5.4 Aturan Plan Group

- Host selalu Accepted sejak plan dibuat; setiap mate Pending sampai merespons.

- Finish dan review dilakukan sendiri-sendiri oleh tiap peserta.

- Host Cancel mengubah anggota Pending dan Accepted menjadi Canceled; anggota Finished tidak terpengaruh. Mate Cancel hanya memengaruhi dirinya.

- Plan yang semua mate-nya Declined tetap berstatus Accepted bagi host.

- Review Solo hanya dilihat penulisnya; review Group dilihat peserta plan.

## 5.5 Aturan Transaksi di Server

Perubahan yang menyentuh lebih dari satu baris atau milik orang lain tidak ditulis langsung dari aplikasi, melainkan lewat fungsi database (rpc()) yang berjalan sebagai satu transaksi: bila satu langkah gagal, semuanya dibatalkan. Aplikasi tidak diberi izin UPDATE langsung pada plans dan plan_members.

**Tabel 12. Fungsi database dan job terjadwal**

| **Nama** | **Dipanggil dari** | **Isi** |
| --- | --- | --- |
| create_plan | Save plan (FR-20) | Validasi waktu dan mates; tulis plans dan plan_members (host Accepted, mate Pending) dalam satu transaksi |
| respond_invite | Accept / Decline (FR-26) | Ubah tiket Pending milik pemanggil; tolak Accept bila start_at sudah lewat |
| cancel_plan | Cancel (FR-22) | Mate: tiket sendiri. Host: semua tiket Pending/Accepted pada plan |
| finish_plan | Finish (FR-23) | Cek Accepted dan now() >= start_at; ubah ke Finished; hapus baris Bucket milik pemanggil untuk film itu |
| find_profile | Tag mates (FR-19) | Kembalikan id dan username bila username cocok persis dan bukan milik pemanggil |
| is_username_available | Pilih username (FR-02) | Kembalikan true bila username (dinormalkan huruf kecil) belum dipakai; hanya untuk user login |
| create_profile | Simpan di 02 Pilih username (FR-03) | Validasi format, isi profiles (id = auth.uid()); error "username taken" bila bentrok. Menggantikan trigger handle_new_user |
| expire-pending-invites (pg_cron) | Tiap menit (FR-27) | Ubah tiket Pending yang plan-nya start_at < now() menjadi Declined |

## 5.6 Diagram State

Transisi state sebuah anggota plan (tiket) milik satu user. Garis putus-putus merah adalah transisi otomatis oleh sistem (FR-27).

*Gambar 2. Diagram state plan_members*

# 6. Kebutuhan Non-Fungsional

**Tabel 13. Kebutuhan non-fungsional**

| **ID** | **Kategori** | **Kebutuhan** |
| --- | --- | --- |
| NFR-01 | Platform | Target rilis Android (APK/AAB) dengan Flutter; layout acuan 390 x 844 dan responsif pada ukuran layar Android lain. Rilis iOS di luar lingkup. |
| NFR-02 | Kinerja (target) | Daftar film tampil maksimal 3 detik pada koneksi normal; loading memakai skeleton. Kartu Bucket, Journal, dan Ticket Box dibaca dari database dengan join ke movies sehingga tidak memanggil TMDB per kartu. |
| NFR-03 | Keamanan | RLS aktif di semua tabel dan merupakan satu-satunya penjaga data (anon key ada di aplikasi). Ringkasan policy ada di 7.10. Aplikasi tidak memiliki izin UPDATE langsung pada plans dan plan_members; perubahan lewat fungsi database. Review tidak memiliki policy update dan delete. Service_role key tidak boleh masuk aplikasi atau repository. Identitas dikelola Google dan Supabase Auth; email tidak disimpan di tabel profiles. |
| NFR-04 | Real-time | Supabase Realtime hanya dipakai untuk Ticket Box dan badge undangan (FR-36): aplikasi men-stream tabel plan_members milik user lalu memuat ulang detail kartu saat ada perubahan. Layar lain dimuat saat dibuka dan dapat di-refresh dengan tarik-untuk-refresh. Perilaku stream() harus diuji di proyek sebelum dianggap final (Lampiran B). |
| NFR-05 | Konsistensi UI | Satu komponen kartu untuk Schedule, Ticket Box, dan Journal; satu MovieSearchPicker untuk Search, Top 4, dan Create Plan; warna state seragam; mengikuti design token Figma. |
| NFR-06 | Keandalan | Kegagalan jaringan menampilkan pesan dan retry. Operasi yang mengubah lebih dari satu data (create_plan, finish_plan, cancel_plan) dikerjakan sebagai satu transaksi database sehingga tidak ada keadaan setengah jadi. |
| NFR-07 | Privasi | Review Solo hanya terlihat penulis; review Group hanya terlihat peserta plan (ditegakkan RLS). Pengguna tidak dapat menelusuri daftar user; username hanya dapat dicari dengan exact match. |
| NFR-08 | Pemeliharaan | Kode dipisah menjadi layer UI, provider, dan repository (TMDB dan Supabase) agar mudah diuji. Skema database (tabel, constraint, RLS, fungsi, cron) ditulis sebagai file .sql di repository dan dijalankan di SQL Editor Supabase. |
| NFR-09 | Data eksternal | Data film TMDB tidak disalin penuh. Tabel movies hanya berisi film yang pernah dipakai fitur penyimpan (Plan to watch, Top 4, Save plan, Post review) dengan kolom id, title, poster_path, release_date. Penyisipan memakai upsert dengan ignoreDuplicates sehingga baris yang ada tidak berubah; user hanya dapat insert, bukan update. Atribusi TMDB ditampilkan. |
| NFR-10 | Pengujian | Unit test untuk logika murni (validasi username, pemetaan genre, penyaringan hasil search, status tombol) dan widget test untuk komponen utama (kartu, MovieSearchPicker, layar Login dan Pilih username; validasi username; provider auth dengan repository tiruan). Fungsi database diuji manual dengan skenario di SQL Editor. |
| NFR-11 | Deployment | Aplikasi dibangun dengan flutter build apk --release (atau appbundle untuk AAB) lalu diunggah ke GitHub Release sebagai tempat unduhan. Tidak ada deployment server. |
| NFR-12 | Konfigurasi dan rahasia | Token TMDB dan GOOGLE_WEB_CLIENT_ID diberikan lewat --dart-define (.env.local, tidak di-commit). URL dan anon key Supabase boleh ada di aplikasi; service_role key dan client secret Google tidak boleh. Hapus bypass SKIP_AUTH sebelum rilis. |
| NFR-13 | Operasional Supabase | Satu proyek dipakai bersama untuk pengembangan dan demo. Ditetapkan satu pemilik proyek dan siapa yang boleh mengubah skema. Pastikan proyek aktif (tidak ter-pause) dan job pg_cron berjalan sebelum presentasi Pekan 16. |
| NFR-14 | Autentikasi Google | Google Cloud: OAuth consent screen status In production, client ID Web (didaftarkan di Supabase) dan client ID Android per SHA-1 developer (SHA-1 debug berbeda tiap laptop). Provider Google diaktifkan di Supabase. Tidak ada kebutuhan SMTP. |

# 7. Pemodelan Sistem

## 7.1 Use Case Diagram

Diagram dibagi dua agar terbaca: A untuk akun, film, dan profil; B untuk plan, Ticket Box, dan review. Host dan Mate mewarisi aktor Pengguna.

### Use case A: Akun, Film, dan Profil

UC01 sampai UC09, UC21, dan UC22.

*Gambar 3. Use case diagram A*

### Use case B: Plan, Ticket Box, dan Review

UC10 sampai UC20.

*Gambar 4. Use case diagram B*

## 7.2 Daftar Use Case

**Tabel 14. Daftar use case**

| **ID** | **Nama** | **Aktor** | **Kebutuhan** |
| --- | --- | --- | --- |
| UC01 | Login dengan Google | Pengguna, Google, Supabase | FR-01, 04, 40 |
| UC02 | Pilih username | Pengguna, Supabase | FR-02, 03, 39 |
| UC03 | Log out | Pengguna | FR-05 |
| UC04 | Cari film | Pengguna, TMDB | FR-07 |
| UC05 | Lihat detail film | Pengguna, TMDB | FR-11 |
| UC06 | Filter Pick a vibe | Pengguna, TMDB | FR-08 |
| UC07 | Can't decide | Pengguna, TMDB | FR-09 |
| UC08 | Plan to watch | Pengguna | FR-12, 14 |
| UC09 | Atur Top 4 | Pengguna | FR-15 |
| UC10 | Lihat Journal | Pengguna | FR-16 |
| UC11 | Buat plan Personal | Pengguna | FR-17, 18 |
| UC12 | Buat plan Group (tag username) | Host | FR-17, 19, 20 |
| UC13 | Lihat Pop Schedule | Pengguna | FR-21 |
| UC14 | Cancel plan | Pengguna (Host/Mate) | FR-22 |
| UC15 | Finish plan | Pengguna | FR-23 |
| UC16 | Lihat Ticket Box dan Pop Pass | Pengguna | FR-25, 28, 29, 36 |
| UC17 | Accept undangan | Mate | FR-26 |
| UC18 | Decline undangan | Mate, sistem (pg_cron) | FR-26, 27 |
| UC19 | Tulis review | Pengguna | FR-30 s.d. 32, 34 |
| UC20 | Lihat review (See review) | Pengguna | FR-33 |
| UC21 | Lihat Profile | Pengguna | FR-35 |
| UC22 | (dihapus pada v2.1) | - | - |

## 7.3 Spesifikasi Use Case Terpilih

| **UC01** | **Login dengan Google** |
| --- | --- |
| Aktor | Pengguna, Google, Supabase Auth |
| Pra-kondisi | Pengguna berada di 01 Login; perangkat memiliki akun Google |
| Alur utama | 1. Pengguna menekan Lanjut dengan Google. 2. Pemilih akun Google Android tampil; pengguna memilih akun. 3. Google mengembalikan ID token. 4. Sistem memanggil signInWithIdToken; Supabase membuat atau memakai pengguna di auth.users dan mengembalikan sesi. 5. Sistem membaca profiles untuk auth.uid(): bila ada, buka 03 Now Popping; bila tidak, buka 02 Pilih username (UC02). |
| Alur alternatif | Pemilih dibatalkan, jaringan gagal, atau akun ditolak: pesan error di 01 Login, tombol aktif kembali. |
| Pasca-kondisi | Sesi aktif tersimpan di perangkat |

| **UC02** | **Pilih username** |
| --- | --- |
| Aktor | Pengguna, Supabase |
| Pra-kondisi | Pengguna sudah login Google tetapi belum memiliki baris profiles |
| Alur utama | 1. Layar menampilkan saran username dari email. 2. Pengguna menerima atau mengganti; format dicek dan ketersediaan dicek lewat is_username_available (debounce). 3. Simpan aktif; pengguna menekannya. 4. Sistem memanggil create_profile. 5. Profil terbentuk; sistem membuka 03 Now Popping. |
| Alur alternatif | Format tidak valid atau username dipakai: Simpan disabled dan pesan tampil. Bentrok saat simpan ("username taken"): pesan ramah dan saran baru. |
| Pasca-kondisi | Baris profiles terbentuk untuk pengguna |

| **UC07** | **Can****'****t decide** |
| --- | --- |
| Aktor | Pengguna, TMDB API |
| Pra-kondisi | Berada di 03 Now Popping |
| Alur utama | 1. Pengguna (opsional) mengaktifkan chip Pick a vibe. 2. Pengguna menekan Can't decide. 3. Sistem mengumpulkan genre chip aktif; bila tidak ada, memakai semua genre. 4. Sistem memanggil discover dengan page acak 1 sampai 20 dan vote_count.gte=200, mengambil 1 film acak, dan menampilkan 1 kartu film. 5. Pengguna menekan kartu untuk membuka 05 Movie Details. |
| Alur alternatif | Pengguna menekan tombol lagi: film diacak ulang. Gagal memuat: pesan error dan retry. |
| Pasca-kondisi | Tidak ada data yang disimpan |

| **UC12** | **Buat plan Group (tag username)** |
| --- | --- |
| Aktor | Host, Supabase |
| Pra-kondisi | Host login; berada di 08 Create Plan |
| Alur utama | 1. Host memilih MOVIE lewat MovieSearchPicker, mengisi DATE, TIME, LOCATION, Note, dan memilih TYPE Group. 2. Host mengetik username mate secara lengkap di TAG MATES. 3. Sistem memanggil find_profile; hasil exact match muncul. 4. Host menekan hasil tersebut sehingga menjadi chip. Ulangi langkah 2 sampai 4 sesuai kebutuhan, lalu tekan Save plan. 5. Sistem melakukan upsert film ke movies, lalu memanggil create_plan: plan dan anggota ditulis dalam satu transaksi (host Accepted, mate Pending). 6. Sistem kembali ke 07 Pop Schedule; kartu muncul di Ticket Box tiap mate. |
| Alur alternatif | Username tidak ditemukan, milik sendiri, atau duplikat: ditolak. Hasil belum muncul: chip tidak dapat ditambahkan. Form tidak valid atau tidak ada mate: Save plan disabled. Gagal menulis: seluruh transaksi dibatalkan, pesan error, coba lagi. |
| Pasca-kondisi | Plan tersimpan; mate berstatus Pending |

| **UC14** | **Cancel plan** |
| --- | --- |
| Aktor | Pengguna (Host atau Mate) |
| Pra-kondisi | Kartu berstatus Accepted di 07 Pop Schedule (jam mulai boleh sudah lewat) |
| Alur utama | 1. Pengguna menekan Cancel. 2. Sistem menampilkan dialog konfirmasi. 3. Pengguna menyetujui; sistem memanggil cancel_plan. 4. Mate/solo: state tiket menjadi Canceled. Host group: seluruh anggota Pending/Accepted menjadi Canceled. 5. Kartu hilang dari Schedule dan tampil abu di Ticket Box. |
| Alur alternatif | Pengguna membatalkan dialog: tidak ada perubahan. |
| Pasca-kondisi | State Canceled (final) |

| **UC15** | **Finish plan** |
| --- | --- |
| Aktor | Pengguna, Supabase |
| Pra-kondisi | Kartu Accepted di 07 Pop Schedule |
| Alur utama | 1. Jam mulai tercapai; tombol Finish aktif. 2. Pengguna menekan Finish; sistem memanggil finish_plan. 3. Server memeriksa state Accepted dan jam server, mengubah state menjadi Finished, dan menghapus film dari Want to watch dalam satu transaksi. 4. Kartu menampilkan tombol Review; film tampil di tab Journal. |
| Alur alternatif | Sebelum jam mulai: Finish disabled dengan hint waktu; bila dipanggil lebih awal (mis. jam HP diubah), server menolak. Plan yang sudah lewat tetap dapat di-Finish. Transaksi gagal: tidak ada perubahan. |
| Pasca-kondisi | State Finished (final); film tidak lagi di Bucket user |

| **UC17** | **Accept undangan** |
| --- | --- |
| Aktor | Mate |
| Pra-kondisi | Kartu Pending di 09 Ticket Box atau 10 Pop Pass dan jam mulai belum lewat |
| Alur utama | 1. Mate membuka Ticket Box dan melihat kartu Pending. 2. Mate menekan Accept; sistem memanggil respond_invite. 3. State menjadi Accepted dan terbaca real-time oleh host. 4. Kartu masuk list 07 Pop Schedule. |
| Alur alternatif | Mate menekan Decline: Declined. Jam mulai lewat sebelum Mate merespons: job pg_cron mengubah menjadi Declined (FR-27) dan server menolak Accept. |
| Pasca-kondisi | State Accepted atau Declined |

| **UC19** | **Tulis review** |
| --- | --- |
| Aktor | Pengguna, Supabase |
| Pra-kondisi | Kartu Finished di Schedule atau Journal, atau film di Movie Details |
| Alur utama | 1. Pengguna menekan Review. 2. Sistem membuka 11 Write Review; peserta ditentukan otomatis dari plan. 3. Pengguna memilih bintang 1 sampai 10 dan (opsional) menulis ulasan. 4. Pengguna menekan Post review. 5. Sistem menyimpan review dan membuka 12 Mates Review. 6. Kartu hilang dari Schedule; di Journal tombol menjadi See review. |
| Alur alternatif | Bintang belum dipilih: Post review disabled. Dari Movie Details: mode Solo - Watched before. Review untuk plan atau film itu sudah ada: ditolak oleh constraint unik. |
| Pasca-kondisi | Review tersimpan dan tidak dapat diedit |

| **UC22** | **Dihapus pada v2.1** |
| --- |
| Reset password tidak diperlukan karena Popmates tidak memiliki password. Nomor UC22 tidak dipakai ulang agar rujukan tetap konsisten. |

## 7.4 Diagram Navigasi

Hubungan antar layar. Kuning menandai tab pada bottom navigation.

*Gambar 5. Peta navigasi layar*

## 7.5 Flowchart Fungsi per Halaman

Setiap flowchart menggambarkan fungsi dan tombol pada satu halaman beserta state yang dihasilkan. Terminal merah menandai halaman tujuan.

### Flowchart 01 Login (Pop Access)

Login dengan Google, state loading dan error, lalu percabangan profil ada atau belum.

*Gambar 6. Flowchart 01 Login (Pop Access)*

### Flowchart 02 Pilih username (Pop Access)

Saran username, cek ketersediaan, dan create_profile.

*Gambar 7. Flowchart 02 Pilih username (Pop Access)*

### Flowchart 03 Now Popping dan 04 Search

Trending, pencarian, Pick a vibe, Can't decide, dan Plan movie night.

*Gambar 8. Flowchart 03 Now Popping dan 04 Search*

### Flowchart 05 Movie Details

Detail dengan credits, Plan to watch, dan tombol Review atau See review.

*Gambar 9. Flowchart 05 Movie Details*

### Flowchart 06 Popcorn Bucket: tab Bucket

Want to watch dan tombol Plan.

*Gambar 10. Flowchart 06 Popcorn Bucket: tab Bucket*

### Flowchart 06 Popcorn Bucket: tab Top 4

Memilih, menghapus, dan mengurutkan 4 kartu film.

*Gambar 11. Flowchart 06 Popcorn Bucket: tab Top 4*

### Flowchart 06 Popcorn Bucket: tab Journal

Riwayat Finished dengan tombol Review atau See review.

*Gambar 12. Flowchart 06 Popcorn Bucket: tab Journal*

### Flowchart 08 Create Plan

Pembuatan plan Personal dan Group dengan tag username exact.

*Gambar 13. Flowchart 08 Create Plan*

### Flowchart 07 Pop Schedule

Kalender, list, Cancel, Finish (finish_plan), dan Review.

*Gambar 14. Flowchart 07 Pop Schedule*

### Flowchart 09 Ticket Box dan 10 Pop Pass

Surat masuk, filter state, Accept dan Decline, auto Declined oleh pg_cron.

*Gambar 15. Flowchart 09 Ticket Box dan 10 Pop Pass*

### Flowchart 11 Write Review

Mengisi dan memposting review bintang 1 sampai 10.

*Gambar 16. Flowchart 11 Write Review*

### Flowchart 12 Mates Review

Tampilan hasil review Solo dan Group.

*Gambar 17. Flowchart 12 Mates Review*

### Flowchart 14 Profile

Statistik, Top 4, dan Log out.

*Gambar 18. Flowchart 14 Profile*

### Flowchart Reset password (dihapus pada v2.1)

Tidak dipakai. Nomor Gambar 19 dibiarkan kosong agar nomor gambar lain tetap.

## 7.6 Data Flow Diagram Level 0 (Diagram Konteks)

Popmates berinteraksi dengan Pengguna, TMDB API, dan Supabase.

*Gambar 20. DFD level 0*

## 7.7 Data Flow Diagram Level 1

Enam proses utama dan lima penyimpanan data.

*Gambar 21. DFD level 1*

## 7.8 Entity Relationship Diagram

Entitas dan relasi data aplikasi di Supabase (PostgreSQL). MOVIES adalah entitas nyata berupa cache bersama; tabel lain merujuknya lewat movie_id. Email tersimpan di auth.users (milik Supabase) dan tidak ada di PROFILES. Baris PROFILES dibuat lewat RPC create_profile.

*Gambar 22. Entity Relationship Diagram*

## 7.9 Kamus Data

**PROFILES**

| **Kolom** | **Tipe** | **Keterangan** |
| --- | --- | --- |
| id (PK, FK) | uuid | Sama dengan id di auth.users; hapus berantai |
| username | text | Unik, check ^[a-z0-9]{3,15}$, huruf kecil; dipakai untuk tampilan dan tag |
| created_at | timestamptz | Waktu profil dibuat |

**MOVIES**

| **Kolom** | **Tipe** | **Keterangan** |
| --- | --- | --- |
| id (PK) | int | ID film TMDB |
| title | text | Judul film |
| poster_path | text (null) | Path poster TMDB; UI memakai placeholder bila kosong |
| release_date | date (null) | Tanggal rilis; tahun diambil dari sini; kosong bila TMDB tidak punya |

**BUCKET_ITEMS**

| **Kolom** | **Tipe** | **Keterangan** |
| --- | --- | --- |
| user_id (PK, FK) | uuid | Pemilik |
| movie_id (PK, FK) | int | Film (merujuk movies) |
| added_at | timestamptz | Waktu Plan to watch |

**TOP4_ITEMS**

| **Kolom** | **Tipe** | **Keterangan** |
| --- | --- | --- |
| user_id (PK, FK) | uuid | Pemilik |
| slot (PK) | int | Nomor urut 1 sampai 4 |
| movie_id (FK) | int | Film; unik per user (satu film tidak di 2 slot) |

**PLANS**

| **Kolom** | **Tipe** | **Keterangan** |
| --- | --- | --- |
| id (PK) | uuid | ID plan |
| host_id (FK) | uuid | Host |
| type | text | personal atau group |
| movie_id (FK) | int | Film (merujuk movies) |
| start_at | timestamptz | Tanggal dan jam mulai |
| location, note | text (null) | Lokasi dan catatan |
| created_at | timestamptz | Waktu dibuat |

**PLAN_MEMBERS**

| **Kolom** | **Tipe** | **Keterangan** |
| --- | --- | --- |
| plan_id (PK, FK) | uuid | Plan; hapus berantai |
| user_id (PK, FK) | uuid | Peserta (host atau mate) |
| role | text | host atau mate |
| status | text | pending, accepted, declined, canceled, finished |
| responded_at, finished_at | timestamptz (null) | Waktu respons dan Finish |

Catatan: tidak ada kolom reviewed. Status sudah di-review dihitung dari ada atau tidaknya baris di REVIEWS untuk pasangan (plan, penulis).

**REVIEWS**

| **Kolom** | **Tipe** | **Keterangan** |
| --- | --- | --- |
| id (PK) | uuid | ID review |
| author_id (FK) | uuid | Penulis |
| plan_id (FK, null) | uuid | Plan terkait; null untuk review mandiri (Watched before) |
| movie_id (FK) | int | Film (merujuk movies) |
| rating | int | 1 sampai 10, rating milik user (check) |
| body, created_at | text, timestamptz | Ulasan opsional dan waktu posting |
| Constraint unik | - | (plan_id, author_id) bila plan_id tidak null; (author_id, movie_id) bila plan_id null |

## 7.10 Rancangan Database Supabase dan Kueri Utama

Skema ditulis sebagai file SQL di repository (draf inti di Lampiran A). Bagian ini meringkas aturan akses dan kueri yang dipakai aplikasi.

**Tabel 15. Ringkasan RLS per tabel**

| **Tabel** | **SELECT** | **INSERT** | **UPDATE / DELETE** |
| --- | --- | --- | --- |
| profiles | Milik sendiri, atau user yang satu plan dengan saya | Hanya lewat RPC create_profile | Tidak ada (profil tidak dapat diedit) |
| movies | Semua user login | Semua user login | Tidak ada (user tidak boleh mengubah data film) |
| bucket_items | Milik sendiri | Milik sendiri | DELETE milik sendiri; UPDATE tidak ada |
| top4_items | Milik sendiri | Milik sendiri | Milik sendiri |
| plans | Plan yang saya menjadi anggotanya | Tidak langsung (lewat create_plan) | Tidak langsung |
| plan_members | Tiket saya dan tiket anggota lain pada plan yang saya ikuti | Tidak langsung (lewat create_plan) | Tidak langsung (lewat respond_invite, cancel_plan, finish_plan, pg_cron) |
| reviews | Milik sendiri, atau review pada plan yang saya ikuti | Penulis = saya; untuk review plan, tiket saya harus Finished | Tidak ada (review final) |

Fungsi bantu is_plan_member() dan shares_plan() dibuat sebagai security definer agar policy tidak saling memanggil (rekursi) antar tabel. Semua fungsi RPC mengabaikan pemanggil tanpa sesi (anon) dan hanya diberi hak execute untuk role authenticated.

**Tabel 16. Kueri utama per halaman**

| **Halaman** | **Kueri** |
| --- | --- |
| Pop Schedule | View ticket_cards dengan user_id = saya dan status dalam (accepted, finished); sisi klien menyaring reviewed = false; diperkaya created_at dan host_username dari plans -> profiles, urut created_at menurun |
| Ticket Box | View ticket_cards dengan user_id = saya (host tidak dihitung sebagai undangan Pending); diperkaya created_at dan host_username dari plans -> profiles, urut created_at menurun; stream plan_members milik saya untuk pembaruan real-time |
| Journal | Gabungan ticket_cards (user_id = saya, status = finished, diperkaya host_username) dan reviews solo (author_id = saya, plan_id null, join movies), urut terbaru di atas |
| Bucket | bucket_items milik saya join movies |
| Top 4 | top4_items milik saya join movies, urut slot |
| Mates Review (Group) | reviews dengan plan_id = plan terpilih join profiles (username); Average dihitung dari rating; Solo: review milik saya |
| Review mandiri | reviews dengan author_id = saya, movie_id = film, plan_id null |
| Cari username (tag) | RPC find_profile(username) |
| Profile: Watched | Jumlah plan_members milik saya dengan status finished |
| Profile: Reviews | Jumlah reviews milik saya dengan plan_id tidak null |
| Badge Tickets | Jumlah plan_members milik saya dengan status pending |

# Lampiran A. Draf SQL Inti Supabase

Draf awal untuk dijalankan dan diuji di SQL Editor Supabase, lalu disimpan sebagai file migrasi di repository. Bagian ini sengaja ringkas; policy RLS lengkap dan pengujian tiap fungsi dituntaskan saat implementasi skema. Pastikan ekstensi pg_cron diaktifkan lebih dulu di Database, Extensions.

### A.1 Tabel dan constraint

| create table profiles (   id uuid primary key references auth.users(id) on delete cascade,   username text not null unique check (username ~ '^[a-z0-9]{3,15}$'),   created_at timestamptz not null default now() );  create table movies (   id int primary key,               -- id TMDB   title text not null,   poster_path text,   release_date date );  create table bucket_items (   user_id uuid not null references profiles(id) on delete cascade,   movie_id int not null references movies(id),   added_at timestamptz not null default now(),   primary key (user_id, movie_id) );  create table top4_items (   user_id uuid not null references profiles(id) on delete cascade,   slot int not null check (slot between 1 and 4),   movie_id int not null references movies(id),   primary key (user_id, slot),   unique (user_id, movie_id) deferrable initially deferred );  create table plans (   id uuid primary key default gen_random_uuid(),   host_id uuid not null references profiles(id),   type text not null check (type in ('personal','group')),   movie_id int not null references movies(id),   start_at timestamptz not null,   location text,   note text,   created_at timestamptz not null default now() );  create table plan_members (   plan_id uuid not null references plans(id) on delete cascade,   user_id uuid not null references profiles(id),   role text not null check (role in ('host','mate')),   status text not null check (status in     ('pending','accepted','declined','canceled','finished')),   responded_at timestamptz,   finished_at timestamptz,   primary key (plan_id, user_id) ); create index on plan_members (user_id, status);  create table reviews (   id uuid primary key default gen_random_uuid(),   author_id uuid not null references profiles(id),   plan_id uuid references plans(id),   movie_id int not null references movies(id),   rating int not null check (rating between 1 and 10),   body text,   created_at timestamptz not null default now() ); create unique index reviews_plan_author on reviews (plan_id, author_id)   where plan_id is not null; create unique index reviews_solo on reviews (author_id, movie_id)   where plan_id is null; |
| --- |

### A.2 Pembuatan profil (v2.1: RPC, tanpa trigger)

| -- v2.1: tidak ada trigger handle_new_user. Profil dibuat setelah login Google lewat RPC.  create function is_username_available(p_username text) returns boolean language sql stable security definer set search_path = public as $$   select not exists (select 1 from profiles where username = lower(trim(p_username))) $$;  create function create_profile(p_username text) returns void language plpgsql security definer set search_path = public as $$ declare v_name text := lower(trim(p_username)); begin   if auth.uid() is null then raise exception 'not authenticated'; end if;   if v_name !~ '^[a-z0-9]{3,15}$' then raise exception 'invalid username'; end if;   insert into profiles (id, username) values (auth.uid(), v_name); exception when unique_violation then   raise exception 'username taken'; end $$;  revoke all on function is_username_available(text), create_profile(text) from public; grant execute on function is_username_available(text), create_profile(text) to authenticated; |
| --- |

### A.3 Fungsi bantu, view, dan contoh policy

| create function is_plan_member(p uuid) returns boolean language sql stable security definer set search_path = public as $$   select exists (select 1 from plan_members                   where plan_id = p and user_id = auth.uid()) $$;  create function shares_plan(u uuid) returns boolean language sql stable security definer set search_path = public as $$   select exists (select 1 from plan_members a join plan_members b                    on a.plan_id = b.plan_id                   where a.user_id = auth.uid() and b.user_id = u) $$;  alter table profiles enable row level security; alter table movies enable row level security; alter table plans enable row level security; alter table plan_members enable row level security; alter table reviews enable row level security; -- (bucket_items dan top4_items: aktifkan RLS, policy user_id = auth.uid())  create policy profiles_select on profiles for select   using (id = auth.uid() or shares_plan(id)); create policy movies_select on movies for select to authenticated using (true); create policy movies_insert on movies for insert to authenticated with check (true); create policy plans_select on plans for select using (is_plan_member(id)); create policy pm_select on plan_members for select   using (user_id = auth.uid() or is_plan_member(plan_id)); create policy reviews_select on reviews for select   using (author_id = auth.uid()          or (plan_id is not null and is_plan_member(plan_id))); create policy reviews_insert on reviews for insert with check (   author_id = auth.uid() and (plan_id is null or exists (     select 1 from plan_members pm      where pm.plan_id = reviews.plan_id and pm.user_id = auth.uid()        and pm.status = 'finished')));  create view ticket_cards with (security_invoker = true) as select pm.plan_id, pm.user_id, pm.role, pm.status, pm.finished_at,        p.type, p.start_at, p.location, p.note, p.host_id,        m.id as movie_id, m.title, m.poster_path, m.release_date,        exists (select 1 from reviews r                 where r.plan_id = pm.plan_id                   and r.author_id = pm.user_id) as reviewed from plan_members pm join plans p on p.id = pm.plan_id join movies m on m.id = p.movie_id; |
| --- |

### A.4 Fungsi aksi (RPC)

| create function create_plan(p_movie_id int, p_type text, p_start_at timestamptz,   p_location text, p_note text, p_mates uuid[] default '{}') returns uuid language plpgsql security definer set search_path = public as $$ declare v_id uuid; m uuid; begin   if auth.uid() is null then raise exception 'not authenticated'; end if;   if p_start_at <= now() then raise exception 'start_at must be in the future'; end if;   if p_type = 'group' and coalesce(array_length(p_mates, 1), 0) = 0 then     raise exception 'group plan needs at least one mate'; end if;   insert into plans (host_id, type, movie_id, start_at, location, note)   values (auth.uid(), p_type, p_movie_id, p_start_at, p_location, p_note)   returning id into v_id;   insert into plan_members (plan_id, user_id, role, status, responded_at)   values (v_id, auth.uid(), 'host', 'accepted', now());   if p_type = 'group' then     foreach m in array p_mates loop       if m <> auth.uid() then         insert into plan_members (plan_id, user_id, role, status)         values (v_id, m, 'mate', 'pending') on conflict do nothing;       end if;     end loop;   end if;   return v_id; end $$;  create function respond_invite(p_plan_id uuid, p_accept boolean) returns void language plpgsql security definer set search_path = public as $$ declare v_start timestamptz; begin   select start_at into v_start from plans where id = p_plan_id;   if p_accept and v_start <= now() then raise exception 'invitation expired'; end if;   update plan_members      set status = case when p_accept then 'accepted' else 'declined' end,          responded_at = now()    where plan_id = p_plan_id and user_id = auth.uid() and status = 'pending';   if not found then raise exception 'no pending invitation'; end if; end $$;  create function cancel_plan(p_plan_id uuid) returns void language plpgsql security definer set search_path = public as $$ declare v_host uuid; begin   select host_id into v_host from plans where id = p_plan_id;   if v_host = auth.uid() then     update plan_members set status = 'canceled'      where plan_id = p_plan_id and status in ('pending','accepted');   else     update plan_members set status = 'canceled'      where plan_id = p_plan_id and user_id = auth.uid() and status = 'accepted';   end if;   if not found then raise exception 'nothing to cancel'; end if; end $$;  create function finish_plan(p_plan_id uuid) returns void language plpgsql security definer set search_path = public as $$ declare v_movie int; v_start timestamptz; begin   select movie_id, start_at into v_movie, v_start from plans where id = p_plan_id;   if v_start > now() then raise exception 'not started yet'; end if;   update plan_members set status = 'finished', finished_at = now()    where plan_id = p_plan_id and user_id = auth.uid() and status = 'accepted';   if not found then raise exception 'ticket is not accepted'; end if;   delete from bucket_items where user_id = auth.uid() and movie_id = v_movie; end $$;  create function find_profile(p_username text) returns table (id uuid, username text) language sql stable security definer set search_path = public as $$   select id, username from profiles    where username = lower(p_username) and id <> auth.uid() $$;  -- hak eksekusi: hanya user login (is_username_available dan create_profile: lihat A.2) revoke all on function create_plan, respond_invite, cancel_plan,   finish_plan, find_profile from public; grant execute on function create_plan, respond_invite, cancel_plan,   finish_plan, find_profile to authenticated; |
| --- |

### A.5 Job terjadwal (FR-27)

| select cron.schedule('expire-pending-invites', '* * * * *', $$   update plan_members pm      set status = 'declined', responded_at = now()     from plans p    where pm.plan_id = p.id      and pm.status = 'pending'      and p.start_at < now() $$); |
| --- |

# Lampiran B. Keputusan dan Hal yang Perlu Diverifikasi

## B.1 Keputusan yang sudah final

- Backend Supabase (Auth, PostgreSQL, Realtime); frontend langsung di APK/AAB tanpa hosting; rilis lewat GitHub Release.

- Login hanya dengan Google (google_sign_in + signInWithIdToken); username dipilih sekali di layar Pilih username (saran otomatis dari email, boleh diganti); tidak ada Register, verifikasi email, maupun Reset password. Profil dibuat lewat RPC create_profile.

- Tabel movies bersama (opsi B) tanpa kolom genre; baris dibuat lewat upsert saat film pertama dipakai.

- Rating skala 10 untuk semua (user 1 sampai 10, TMDB tetap tampil walau 0.0). Mates dihapus dari Profile.

- Pending kedaluwarsa memakai pg_cron; Finish memakai fungsi finish_plan; keduanya mengikuti saran default yang disetujui.

- Tag mates exact match, hasil harus muncul dulu baru dapat dipilih; autocomplete hanya bonus.

- Movie Details menampilkan sutradara dan maksimal 5 aktor sebagai baris teks.

- Paging trending terkonfirmasi (tes Postman, 29 November 2026): halaman 2 berbeda dari halaman 1; See all memakai infinite scroll. Rating 0.0 memang muncul untuk film yang belum rilis (mis. vote_count 0) dan tetap ditampilkan.

- Teks genre dihapus dari kartu film; genre hanya tampil di Movie Details (FR-41 dibatalkan, genre/movie/list tidak dipakai).

- Verifikasi email dan reset password dihapus (digantikan Google Sign-In, v2.1).

## B.2 Asumsi yang telah disetujui

**Tabel 17. Asumsi yang disetujui kelompok**

| **Asumsi** | **Alasan** |
| --- | --- |
| Username tidak dapat diubah setelah dipilih | Popmates tidak memiliki fitur edit profil; teman men-tag lewat username |
| Bio dan nama tampilan dihapus dari Profile | Pengguna menyatakan hanya username dan email; bio tidak disebut ulang |
| Keputusan A: username dipilih sendiri | Teman men-tag lewat username, sehingga pemilik harus mengetahui dan menyetujuinya; opsi otomatis penuh ditolak |
| Satu review mandiri per user per film | Konsekuensi unique (author, movie) yang disepakati; menonton ulang lewat plan baru |
| Review mandiri tidak dihitung dalam statistik Reviews | Reviews menghitung review pada plan yang tampil di Journal |
| Chip dengan banyak genre memakai OR (pemisah │) pada with_genres | Agar hasil tidak terlalu sempit; dapat diubah ke AND bila hasil terlalu luas |

## B.2.1 Keputusan tambahan

- **Genre pada kartu film:** dihapus. Prototipe Figma perlu diubah (Tabel 5).

- **Cara autentikasi (v2.1):** Google Sign-In native. Alur: pemilih akun Android, ID token, signInWithIdToken, sesi di perangkat. Tidak memakai signInWithOAuth berbasis browser karena membutuhkan deep link dan intent-filter. Web client ID dipakai sebagai serverClientId; client ID Android didaftarkan per SHA-1 di Google Cloud.

## B.3 Perlu dicek langsung (bukan keputusan)

**Tabel 18. Pemeriksaan yang masih terbuka sebelum SRS dianggap beku**

| **Pemeriksaan** | **Cara** | **Dampak bila hasilnya berbeda** |
| --- | --- | --- |
| Supabase Realtime | Tes stream() sederhana pada plan_members milik user | Bila tidak andal: Ticket Box memakai tarik-untuk-refresh dan polling ringan (NFR-04) |
| OAuth consent screen dan test user | Ubah status ke In production; bila masih Testing, hanya email test user yang bisa login | Bila tidak: teman dan dosen gagal login; daftarkan sebagai test user |
| Login Google di emulator dan perangkat | Uji dengan dua akun Google; pastikan SHA-1 tiap laptop terdaftar | Error "developer error" atau login gagal bila SHA-1 belum terdaftar |
| pg_cron | Aktifkan ekstensi lalu uji: buat plan dekat jam mulai dan amati perubahan ke Declined | Bila tidak tersedia di paket: pakai view status turunan sebagai cadangan |
| Kepemilikan proyek Supabase | Tentukan satu pemilik dan siapa yang boleh mengubah skema | Mencegah tabel terhapus tidak sengaja (NFR-13) |
| Proyek aktif sebelum presentasi | Buka dashboard dan pastikan proyek tidak ter-pause pada Pekan 16 | Job pg_cron dan seluruh fitur ikut berhenti bila ter-pause |

PopMates SRS v2.2  |  Halaman
