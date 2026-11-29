**POPMATES**

**Software Requirements Specification (SRS)**

Aplikasi Mobile Perencana Jadwal Menonton Film Bersama Teman

| **Keterangan** | **Isian** |
| --- | --- |
| Mata Kuliah | Pemrograman Mobile |
| Nama Aplikasi | Popmates (Flutter dan Dart) |
| Teknologi | Flutter, Dart, Provider, Supabase (Auth, PostgreSQL, Realtime, pg_cron), TMDB API |
| Versi Dokumen | 2.0 (menggantikan versi 1.0; backend Firebase diganti Supabase) |
| Tanggal | 29 November 2026 |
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

Versi 2.0 menggantikan versi 1.0. Perubahan terbesarnya adalah penggantian backend dari Firebase (Authentication dan Cloud Firestore) menjadi Supabase (Auth, PostgreSQL, Realtime, pg_cron), serta penyesuaian fitur hasil diskusi kelompok. Ringkasan perubahan ada di bagian 1.6.

## 1.2 Lingkup Produk

Popmates membantu pengguna menemukan film, merencanakan jadwal menonton (sendiri atau bersama teman melalui tag username), mengelola undangan, menandai film selesai ditonton, lalu menulis ulasan dan rating. Data film, poster, dan rating umum berasal dari TMDB API. Data akun, jadwal, undangan, dan ulasan disimpan di Supabase. Aplikasi dikemas sebagai file APK/AAB Android; tidak ada server buatan sendiri yang perlu di-hosting.

## 1.3 Definisi, Akronim, dan Istilah

**Tabel 1. Daftar istilah**

| **Istilah** | **Arti** |
| --- | --- |
| Pop Access | Fitur autentikasi: Register, Login, Reset password, Log out |
| Now Popping | Beranda berisi film populer minggu ini, pencarian, Pick a vibe, dan Can't decide |
| Popcorn Bucket | Halaman berisi tab Bucket (Want to watch), Journal, dan Top 4 |
| Pop Schedule | Kalender dan daftar jadwal yang sudah pasti (Accepted) serta Finished yang belum di-review |
| Ticket Box | "Surat masuk": seluruh kartu plan milik user dengan state dan tab filter |
| Pop Pass | Tiket digital berisi detail plan dan daftar mates |
| Mates Review | Halaman hasil review (Solo maupun Group) |
| Pick a vibe / Picks | Chip mood (Laugh, Thrill, Feel, Wonder, Chill) yang dipetakan ke genre TMDB |
| Plan | Rencana menonton satu film pada tanggal dan jam tertentu; tipe Personal atau Group |
| Host / Mate | Pembuat plan / user yang ditag di plan Group |
| State | Status tiket anggota plan: Pending, Accepted, Declined, Canceled, Finished |
| MovieSearchPicker | Satu komponen pencarian film yang dipakai ulang di Search, Top 4, dan Create Plan |
| Supabase | Backend-as-a-Service (Auth, PostgreSQL, Realtime, pg_cron) yang di-host oleh Supabase |
| RLS | Row Level Security: aturan akses per baris di PostgreSQL; satu-satunya penjaga data karena anon key berada di aplikasi |
| RPC | Pemanggilan fungsi database dari aplikasi (rpc() di supabase_flutter); dijalankan sebagai satu transaksi |
| TMDB | The Movie Database, sumber data film dan rating umum |
| SRS, FR, NFR, UC | Software Requirements Specification, Functional Requirement, Non-Functional Requirement, Use Case |

## 1.4 Referensi

- GAMBARAN_POPMATES (dokumen gambaran aplikasi kelompok)

- Popmates UI/UX Figma dan prototipe popmates-v3 (acuan tampilan; belum final, lihat Tabel 5 untuk penyesuaian)

- Dokumentasi TMDB API (trending, search, discover, movie details dengan credits)

- Dokumentasi Supabase (Auth, Row Level Security, Database Functions, Realtime, pg_cron) dan paket supabase_flutter

## 1.5 Sistematika Dokumen

Bab 2 memberi gambaran umum, Bab 3 antarmuka, Bab 4 kebutuhan fungsional, Bab 5 aturan bisnis dan state, Bab 6 kebutuhan non-fungsional, dan Bab 7 seluruh diagram pemodelan serta rancangan database. Lampiran A memuat draf SQL inti dan Lampiran B memuat keputusan serta hal yang masih harus diverifikasi.

## 1.6 Ringkasan Perubahan dari Versi 1.0

**Tabel 2. Perubahan utama versi 2.0**

| **Aspek** | **Versi 1.0** | **Versi 2.0 (final)** |
| --- | --- | --- |
| Backend | Firebase Authentication + Cloud Firestore | Supabase: Auth + PostgreSQL + Realtime + pg_cron |
| Hosting | Tidak dibahas | Frontend langsung di APK/AAB; backend sudah di-host Supabase; tidak ada server sendiri |
| Login | Username + Password (username dipetakan ke email internal) | Email + Password |
| Register | Display name, Username, Password | Username, Email, Password; verifikasi email lewat Supabase Auth |
| Identitas | Display name dan @username | Hanya username (tampil di app); email tampil di Profile |
| Reset password | Tidak ada | Dari Login (Lupa password) dan Profile; kode OTP 6 digit dikirim ke email lewat Supabase Auth, tanpa deep link |
| Data film di database | Snapshot di tiap dokumen | Satu tabel movies (id, title, poster_path, release_date); tabel lain menyimpan movie_id |
| Daftar film | Film populer (tidak spesifik) | trending/movie/week tanpa toggle; chip memakai discover |
| Search | Cari dengan filter All, Sci-Fi, Animation, Comedy | search/movie + saring genre di klien (minimal 10 hasil, maks 3 halaman); satu MovieSearchPicker dipakai ulang |
| Rating | TMDB per 10, rating user 1 sampai 5 | Semua tampil sebagai bintang skala 10; rating user 1 sampai 10; rating TMDB 0.0 tetap tampil |
| Movie Details | Judul, tahun, durasi, rating, genre, sinopsis | Ditambah sutradara dan maksimal 5 aktor (baris teks) |
| Tag mates | Cari username di Firestore | Exact match lewat fungsi database; hasil harus muncul dulu baru bisa dipilih |
| Finish dan Bucket | Dua penulisan terpisah | Satu fungsi database finish_plan (cek jam server, ubah status, hapus dari Bucket) dalam satu transaksi |
| Pending kedaluwarsa (FR-27) | Ditulis saat Ticket Box dibuka | Otomatis oleh pg_cron tiap menit; Accept ditolak server bila jam mulai lewat |
| Cancel dan Finish plan lewat | Tidak dijelaskan | Boleh, tanpa penanda |
| Profile | Nama, @username, bio, Watched, Reviews, Mates, Top 4 | Username, email, Watched, Reviews, Top 4, detail akun, reset password; Mates, nama, dan bio dihapus |
| Review mandiri | Beberapa review per film | Satu review mandiri per user per film |
| Platform | Android dan iOS | Android (APK/AAB lewat GitHub Release) |
| NFR baru | - | Testing (unit dan widget), deployment, token TMDB lewat --dart-define, operasional Supabase, pengiriman email |

# 2. Deskripsi Umum

## 2.1 Perspektif Produk

Popmates adalah aplikasi mobile mandiri (Flutter, dirilis untuk Android) dengan arsitektur klien yang berbicara langsung ke dua layanan eksternal: Supabase (akun, data aplikasi, real-time terbatas) dan TMDB API (data film). Seluruh kode antarmuka, provider, dan repository berjalan di HP pengguna setelah APK dipasang. State aplikasi dikelola dengan Provider.

*Gambar 1. Arsitektur sistem Popmates*

## 2.2 Fungsi Utama Produk

**Tabel 3. Fungsi utama dan layar terkait**

| **Fitur (nama di UI)** | **Fungsi** | **Layar** |
| --- | --- | --- |
| Pop Access | Register, Login, Reset password, Log out dengan email dan username unik | 01 Login, 02 Register, 14 Profile |
| Now Popping | Film populer minggu ini, pencarian, filter genre, Pick a vibe, Can't decide | 03 Now Popping, 04 Search, 05 Movie Details |
| Popcorn Bucket | Want to watch, Top 4 (4 kartu film pilihan user), Journal (riwayat Finished) | 06 Popcorn Bucket |
| Pop Schedule | Kalender dan list plan Accepted, tombol Cancel dan Finish, Review untuk Finished | 07 Pop Schedule, 08 Create Plan |
| Ticket Box | Surat masuk: semua kartu plan per state; Accept/Decline untuk undangan | 09 Ticket Box, 10 Pop Pass |
| Mates Review | Menulis dan melihat ulasan dengan rating bintang 1 sampai 10 | 11 Write Review, 12 Mates Review |
| Profile | Username, email, statistik, Top 4, reset password, Log out | 14 Profile |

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

- Login memakai email asli. Supabase Auth mengirim email verifikasi saat Register (tautan dibuka di browser, lalu pengguna kembali ke aplikasi dan login) dan kode OTP untuk reset password (template email Reset Password diubah agar memuat kode). Pengiriman email bawaan Supabase terbatas jumlahnya; bila tidak memadai, dipasang SMTP sendiri di pengaturan Auth (Lampiran B).

- Username disimpan huruf kecil dan dijamin unik oleh constraint UNIQUE di tabel profiles. Email tidak disimpan di tabel profiles (hanya di auth.users) agar tidak dapat dibaca user lain.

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

**Tabel 5. Penyesuaian Figma dan prototipe terhadap keputusan versi 2.0**

| **Layar** | **Di Figma/prototipe sekarang** | **Harus diubah menjadi** |
| --- | --- | --- |
| 01 Login | Field Username; teks "Demo: demo / demo" | Field Email dan Password; hapus teks demo; tautan Register dan tautan Lupa password |
| 02 Register | Display name, Username, Password | Username, Email, Password; hint aturan username; setelah sukses tampil info cek email |
| 03 Now Popping | Sapaan memakai nama; ikon lonceng | Sapaan memakai username; lonceng dihapus (Notifications di luar lingkup); judul "Now Popping" = trending minggu ini |
| 11 Write Review | Bintang "4 / 5"; bagian TAG MATES | Bintang 1 sampai 10 ("7 / 10"); bagian TAG MATES dihapus (peserta ditentukan otomatis, FR-31) |
| 12 Mates Review | Average dari bintang 5 | Average from N mates skala 10 |
| 14 Profile | Nama, @demo, bio, statistik Watched, Reviews, Mates; tombol Notifications | Username, email, statistik Watched dan Reviews saja; bagian Detail akun dan tombol Reset password; hapus Mates, nama, bio, dan Notifications |
| Kartu film | Menampilkan tahun, genre, dan rating | Hapus teks genre dari kartu; tampilkan tahun dan rating ★ skala 10 (0.0 tetap tampil). Genre hanya di Movie Details |
| Reset password | Tidak ada layar | Alur 2 langkah sederhana (dialog atau halaman kecil): masukkan email (dari Login) lalu kode OTP dan password baru; dari Profile email terisi otomatis |
| Semua daftar | Data contoh statis | Data dari TMDB dan Supabase; skeleton saat loading; pesan error dan Retry |

**Tabel 6. Daftar layar aktif dan keterkaitan kebutuhan**

| **Layar** | **Elemen utama** | **Fungsi** | **FR** |
| --- | --- | --- | --- |
| 01 Login | Email, Password, Login, tautan Register, tautan Lupa password | Masuk ke aplikasi, reset password | FR-03, 04, 39, 40 |
| 02 Register | Username, Email, Password, Register | Membuat akun | FR-01, 02, 39 |
| 03 Now Popping | Find a movie..., Plan movie night, Now Popping, Pick a vibe, Can't decide | Beranda penemuan film | FR-06 s.d. 10 |
| 04 Search | Kolom cari, filter All, Sci-Fi, Animation, Comedy | Mencari film | FR-07 |
| 05 Movie Details | Info film, sutradara, aktor, Plan to watch, Review / See review | Detail film | FR-11 s.d. 13 |
| 06 Popcorn Bucket | Tab Bucket, Journal, Top 4; Want to watch; Plan | Daftar tonton, Top 4, riwayat | FR-14 s.d. 16 |
| 07 Pop Schedule | Kalender, filter Personal/Group, kartu, Cancel, Finish, Review | Jadwal pasti | FR-21 s.d. 24 |
| 08 Create Plan | MOVIE, TYPE, DATE, TIME, LOCATION, TAG MATES (username), Note, Save plan | Membuat plan | FR-17 s.d. 20 |
| 09 Ticket Box | Tab All, Pending, Accepted, Declined, Canceled, Finished; Accept, Decline | Surat masuk | FR-25 s.d. 28, 36 |
| 10 Pop Pass | Badge state, tiket, daftar mates, Accept/Decline (Pending) | Detail tiket | FR-29 |
| 11 Write Review | Bintang 1 sampai 10, ulasan, Post review | Menulis review | FR-30 s.d. 32 |
| 12 Mates Review | Info film, Average from N mates, kartu review | Hasil review | FR-33, 34 |
| 14 Profile | Username, email, statistik, Top 4 Edit, Reset password, Log out | Profil user | FR-05, 35, 40 |

## 3.2 Antarmuka Perangkat Lunak

**Tabel 7. Antarmuka layanan eksternal**

| **Layanan** | **Penggunaan** |
| --- | --- |
| TMDB API | trending/movie/week (Now Popping); search/movie (Search, MovieSearchPicker); discover/movie dengan with_genres dan sort_by=popularity.desc (Pick a vibe), serta page acak 1 sampai 20 dan vote_count.gte=200 (Can't decide); movie/{id} dengan append_to_response=credits (Movie Details) |
| Supabase Auth | Register (dengan verifikasi email), Login email dan password, Reset password, Log out, sesi pengguna |
| Supabase Database (PostgreSQL) | Tabel profiles, movies, bucket_items, top4_items, plans, plan_members, reviews; view; fungsi (RPC); trigger pembuat profil; aturan akses RLS |
| Supabase Realtime | Pembaruan Ticket Box dan badge undangan (FR-36) lewat stream pada plan_members milik user |
| pg_cron (ekstensi Supabase) | Job tiap menit yang mengubah undangan Pending yang jam mulainya sudah lewat menjadi Declined (FR-27) |

## 3.3 Antarmuka Komunikasi

Semua komunikasi memakai HTTPS. Atribusi TMDB ditampilkan sesuai ketentuan penggunaan TMDB. Token TMDB dan konfigurasi sensitif diberikan saat build lewat --dart-define dan tidak di-commit ke repository.

# 4. Kebutuhan Fungsional

Kebutuhan bernomor FR-39 dan FR-40 adalah tambahan versi 2.0; nomor lain dipertahankan dari versi 1.0 agar rujukan tetap konsisten.

## 4.1 Pop Access

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-01 | Sistem menyediakan Register dengan Username, Email, dan Password. Aturan username: 3 sampai 15 karakter, satu kata, hanya huruf dan angka (tanpa spasi dan simbol, termasuk garis bawah); input diubah otomatis ke huruf kecil. Password minimal 6 karakter. Tombol Register disabled selama ada field kosong atau format tidak valid; hint aturan tampil di bawah field. | Wajib |
| FR-02 | Username harus unik (constraint UNIQUE di database) dan email harus unik (Supabase Auth). Bila salah satunya sudah dipakai, Register ditolak dengan pesan error dan tidak ada akun yang tertinggal setengah jadi. Baris profil dibuat otomatis oleh trigger saat akun terbentuk. | Wajib |
| FR-03 | Sistem menyediakan Login dengan Email dan Password melalui Supabase Auth. Tombol Login disabled bila field kosong, menampilkan loading, dan menampilkan pesan error bila gagal atau bila email belum diverifikasi. | Wajib |
| FR-04 | Sesi login dipertahankan; pengguna yang sudah login langsung masuk ke 03 Now Popping. | Wajib |
| FR-05 | Log out dari 14 Profile mengakhiri sesi dan kembali ke 01 Login. | Wajib |
| FR-39 | Verifikasi email: pengaturan Confirm email Supabase Auth diaktifkan. Setelah Register berhasil, aplikasi menampilkan info agar pengguna memeriksa email; akun baru baru dapat login setelah email diverifikasi. | Wajib |
| FR-40 | Reset password dengan verifikasi email lewat Supabase Auth, tanpa deep link: (a) 01 Login menyediakan tautan Lupa password; pengguna mengisi email. (b) 14 Profile menyediakan tombol Reset password; email akun terisi otomatis. Sistem mengirim kode OTP 6 digit ke email; pengguna memasukkan kode dan password baru (minimal 6 karakter) di aplikasi. Kode salah atau kedaluwarsa menampilkan pesan error. | Wajib |

## 4.2 Now Popping, Search, Movie Details

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-06 | Menampilkan film trending minggu ini dari TMDB (trending/movie/week, tanpa toggle hari/minggu) berupa poster, judul, dan rating TMDB sebagai ★ skala 10 (rating 0.0 tetap ditampilkan), serta tautan See all. Paging trending sudah terkonfirmasi lewat tes Postman (halaman 2 berisi film berbeda dari halaman 1; TMDB membatasi maksimal 500 halaman, 20 film per halaman): See all menampilkan daftar yang memuat halaman berikutnya saat pengguna menggulir ke bawah (infinite scroll). Kartu film tidak menampilkan teks genre (genre hanya di Movie Details). Loading memakai skeleton; gagal memuat menampilkan pesan dan tombol retry. | Wajib |
| FR-07 | Find a movie... membuka 04 Search memakai komponen MovieSearchPicker (dipakai ulang di Top 4 dan Create Plan). Pencarian memakai search/movie dengan filter All, Sci-Fi, Animation, Comedy yang disaring di klien lewat genre_ids. Bila hasil tersaring kurang dari 10, sistem memuat halaman berikutnya secara otomatis sampai minimal 10 film atau maksimal 3 halaman. Hasil kosong menampilkan empty state. | Wajib |
| FR-08 | Pick a vibe (Laugh, Thrill, Feel, Wonder, Chill): tiap chip dipetakan ke genre TMDB (Tabel 8). Chip dapat dinyalakan dan dimatikan; chip aktif memuat daftar film dari discover/movie dengan with_genres dan sort_by=popularity.desc. Bila tidak ada chip aktif, daftar kembali ke trending. | Wajib |
| FR-09 | Can't decide: sistem mengambil 1 film acak dari discover/movie dengan page acak 1 sampai 20 dan vote_count.gte=200 (supaya film tidak asing), memakai genre chip Pick a vibe yang aktif (semua genre bila tidak ada), lalu menampilkannya sebagai 1 kartu film. Tap kartu membuka 05 Movie Details; menekan tombol lagi mengacak ulang. | Wajib |
| FR-10 | Banner Plan movie night membuka 08 Create Plan. | Wajib |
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
| Filter Search | Sci-Fi (878), Animation (16), Comedy (35) | Disaring di klien dari genre_ids hasil search/movie |

## 4.3 Popcorn Bucket

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-14 | Tab Bucket menampilkan Want to watch dengan tombol Plan (membuka 08 dengan MOVIE terisi). Film keluar dari Bucket saat user menekan Finish pada plan film tersebut: baris Bucket dihapus oleh fungsi finish_plan dalam transaksi yang sama dengan perubahan status (FR-23). Film yang ditambahkan lagi ke Bucket setelah Finish (untuk ditonton ulang) tetap tampil normal. | Wajib |
| FR-15 | Top 4: tombol Edit memungkinkan user memilih 4 film sendiri melalui MovieSearchPicker lalu tombol Add; slot dapat dikosongkan dengan tombol x dan diurutkan dengan drag; satu film tidak boleh berada di 2 slot. Film dipilih disisipkan ke tabel movies lebih dulu (upsert). Susunan disimpan per user. | Wajib |
| FR-16 | Tab Journal menampilkan semua plan Finished milik user (solo maupun group), terbaru di atas, sejak saat Finished. Kartu belum di-review memiliki tombol Review (ke 11); kartu sudah di-review memiliki tombol See review (ke 12) dan bintang rating user (skala 10). | Wajib |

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
| FR-21 | Menampilkan kalender (tanggal berisi kartu diberi titik) dan list. List berisi kartu Accepted serta Finished yang belum di-review, dengan filter Personal dan Group. Plan Pending, Declined, dan Canceled tidak tampil di sini. | Wajib |
| FR-22 | Kartu Accepted memiliki tombol Cancel yang selalu tampil, termasuk untuk plan yang jam mulainya sudah lewat (tanpa penanda khusus). Setelah konfirmasi, fungsi cancel_plan mengubah state menjadi Canceled. Host group yang Cancel mengubah semua anggota Pending/Accepted menjadi Canceled (yang sudah Finished tidak terpengaruh); mate yang Cancel hanya mengubah tiketnya sendiri. | Wajib |
| FR-23 | Kartu Accepted memiliki tombol Finish yang disabled sampai jam mulai (hint: Tersedia mulai jam tayang). Setelah jam mulai, Finish memanggil fungsi finish_plan yang dalam satu transaksi: memeriksa state Accepted dan now() >= start_at memakai jam server (bukan jam HP), mengubah state menjadi Finished, dan menghapus film itu dari Bucket user. Finish boleh untuk plan yang sudah lewat tanpa penanda. Untuk plan group, tiap peserta menekan Finish sendiri dan hanya Bucket miliknya yang terhapus. | Wajib |
| FR-24 | Kartu Finished menampilkan tombol Review (ke 11). Setelah review diposting, kartu hilang dari Schedule dan tetap ada di Journal. Status "sudah di-review" tidak disimpan sebagai flag, melainkan dihitung dari ada atau tidaknya baris review. | Wajib |

## 4.6 Ticket Box dan Pop Pass

| **ID** | **Kebutuhan** | **Prioritas** |
| --- | --- | --- |
| FR-25 | Ticket Box menampilkan seluruh kartu plan user (solo, host, undangan) berwarna sesuai state, dengan tab All, Pending, Accepted, Declined, Canceled, Finished. | Wajib |
| FR-26 | Kartu Pending memiliki tombol Accept dan Decline yang memanggil fungsi respond_invite. Accept mengubah state menjadi Accepted dan kartu masuk Schedule; Decline mengubah state menjadi Declined. Server menolak Accept bila start_at sudah lewat. | Wajib |
| FR-27 | Undangan Pending yang jam mulainya sudah lewat otomatis menjadi Declined tanpa aksi user dan tanpa perlu user membuka aplikasi. Perubahan dilakukan job pg_cron di Supabase yang berjalan tiap menit dan menyimpan state Declined ke database; jeda maksimal sekitar 1 menit. Job hanya berjalan selama proyek Supabase aktif. | Wajib |
| FR-28 | Kartu dengan state selain Pending bersifat tampil saja (tanpa tombol). Cancel dan Finish hanya dilakukan lewat Pop Schedule. | Wajib |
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
| FR-35 | Profile menampilkan username dan email (dibaca dari sesi login), statistik Watched (jumlah tiket Finished) dan Reviews (jumlah review pada plan yang tampil di Journal), Top 4 dengan tombol Edit, bagian detail akun, tombol Reset password (FR-40), dan Log out. Review mandiri (Watched before) tidak dihitung dalam Reviews. Statistik Mates, nama, dan bio tidak ada. | Wajib |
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
| Lupa password / Reset password | 01 Login, 14 Profile | Email terdaftar (Login) atau pengguna login (Profile) | Kode OTP dikirim ke email; password diganti |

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
| handle_new_user (trigger) | Register (FR-02) | Buat baris profiles saat akun baru terbentuk; gagal bersih bila username sudah dipakai |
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
| NFR-03 | Keamanan | RLS aktif di semua tabel dan merupakan satu-satunya penjaga data (anon key ada di aplikasi). Ringkasan policy ada di 7.10. Aplikasi tidak memiliki izin UPDATE langsung pada plans dan plan_members; perubahan lewat fungsi database. Review tidak memiliki policy update dan delete. Service_role key tidak boleh masuk aplikasi atau repository. Password dikelola Supabase Auth; email tidak disimpan di tabel profiles. |
| NFR-04 | Real-time | Supabase Realtime hanya dipakai untuk Ticket Box dan badge undangan (FR-36): aplikasi men-stream tabel plan_members milik user lalu memuat ulang detail kartu saat ada perubahan. Layar lain dimuat saat dibuka dan dapat di-refresh dengan tarik-untuk-refresh. Perilaku stream() harus diuji di proyek sebelum dianggap final (Lampiran B). |
| NFR-05 | Konsistensi UI | Satu komponen kartu untuk Schedule, Ticket Box, dan Journal; satu MovieSearchPicker untuk Search, Top 4, dan Create Plan; warna state seragam; mengikuti design token Figma. |
| NFR-06 | Keandalan | Kegagalan jaringan menampilkan pesan dan retry. Operasi yang mengubah lebih dari satu data (create_plan, finish_plan, cancel_plan) dikerjakan sebagai satu transaksi database sehingga tidak ada keadaan setengah jadi. |
| NFR-07 | Privasi | Review Solo hanya terlihat penulis; review Group hanya terlihat peserta plan (ditegakkan RLS). Pengguna tidak dapat menelusuri daftar user; username hanya dapat dicari dengan exact match. |
| NFR-08 | Pemeliharaan | Kode dipisah menjadi layer UI, provider, dan repository (TMDB dan Supabase) agar mudah diuji. Skema database (tabel, constraint, RLS, fungsi, cron) ditulis sebagai file .sql di repository dan dijalankan di SQL Editor Supabase. |
| NFR-09 | Data eksternal | Data film TMDB tidak disalin penuh. Tabel movies hanya berisi film yang pernah dipakai fitur penyimpan (Plan to watch, Top 4, Save plan, Post review) dengan kolom id, title, poster_path, release_date. Penyisipan memakai upsert dengan ignoreDuplicates sehingga baris yang ada tidak berubah; user hanya dapat insert, bukan update. Atribusi TMDB ditampilkan. |
| NFR-10 | Pengujian | Unit test untuk logika murni (validasi username dan password, pemetaan genre, penyaringan hasil search, status tombol) dan widget test untuk komponen utama (kartu, MovieSearchPicker, form Login/Register). Fungsi database diuji manual dengan skenario di SQL Editor. |
| NFR-11 | Deployment | Aplikasi dibangun dengan flutter build apk --release (atau appbundle untuk AAB) lalu diunggah ke GitHub Release sebagai tempat unduhan. Tidak ada deployment server. |
| NFR-12 | Konfigurasi dan rahasia | Token TMDB diberikan lewat --dart-define dan tidak di-commit. URL dan anon key Supabase boleh ada di aplikasi; service_role key tidak boleh. |
| NFR-13 | Operasional Supabase | Satu proyek dipakai bersama untuk pengembangan dan demo. Ditetapkan satu pemilik proyek dan siapa yang boleh mengubah skema. Pastikan proyek aktif (tidak ter-pause) dan job pg_cron berjalan sebelum presentasi Pekan 16. |
| NFR-14 | Pengiriman email | Email verifikasi dan reset password memakai Supabase Auth; template Reset Password diubah agar memuat kode OTP ({{ .Token }}). Batas kirim SMTP bawaan harus diuji dengan alamat di luar tim; bila tidak memadai, dipasang SMTP sendiri di pengaturan Auth. |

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
| UC01 | Register | Pengguna, Supabase | FR-01, 02, 39 |
| UC02 | Login | Pengguna, Supabase | FR-03, 04, 39 |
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
| UC22 | Reset password | Pengguna, Supabase | FR-40 |

## 7.3 Spesifikasi Use Case Terpilih

| **UC01** | **Register** |
| --- | --- |
| Aktor | Pengguna, Supabase Auth |
| Pra-kondisi | Pengguna berada di 02 Register |
| Alur utama | 1. Pengguna mengisi Username, Email, dan Password. 2. Format valid; tombol Register aktif dan ditekan. 3. Sistem mengirim pendaftaran ke Supabase Auth dengan username pada metadata. 4. Trigger database membuat baris profiles; Supabase mengirim email verifikasi. 5. Sistem menampilkan info agar pengguna memeriksa email, lalu mengarahkan ke 01 Login. |
| Alur alternatif | Field kosong atau format tidak valid: Register disabled. Username atau email sudah dipakai: pendaftaran gagal bersih, pesan error tampil, tidak ada akun yatim. Email belum diverifikasi: Login ditolak dengan pesan. |
| Pasca-kondisi | Akun dan profil terbentuk; akun dapat login setelah email diverifikasi |

| **UC02** | **Login** |
| --- | --- |
| Aktor | Pengguna, Supabase Auth |
| Pra-kondisi | Pengguna sudah memiliki akun terverifikasi dan berada di 01 Login |
| Alur utama | 1. Pengguna mengisi Email dan Password. 2. Tombol Login aktif; pengguna menekannya. 3. Sistem menampilkan loading dan mengirim kredensial ke Supabase Auth. 4. Autentikasi berhasil; sistem membuka 03 Now Popping. |
| Alur alternatif | Field kosong: tombol Login disabled. Autentikasi gagal atau email belum diverifikasi: pesan error tampil di bawah field. Pengguna menekan Lupa password: lanjut ke UC22. |
| Pasca-kondisi | Sesi aktif tersimpan |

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

| **UC22** | **Reset password** |
| --- | --- |
| Aktor | Pengguna, Supabase Auth |
| Pra-kondisi | Pengguna berada di 01 Login (menekan Lupa password) atau di 14 Profile (menekan Reset password) |
| Alur utama | 1. Dari Login, pengguna mengisi email; dari Profile, email akun terisi otomatis. 2. Sistem meminta Supabase Auth mengirim kode OTP 6 digit ke email. 3. Sistem menampilkan kolom kode dan password baru. 4. Pengguna memasukkan kode dan password baru, lalu menekan Simpan. 5. Sistem memverifikasi kode dan memperbarui password; dari Login pengguna kembali ke 01 Login, dari Profile tampil pesan berhasil. |
| Alur alternatif | Email tidak terdaftar atau gagal terkirim (batas SMTP): pesan error dan coba lagi. Kode salah atau kedaluwarsa: pesan error dan kirim ulang kode. Password kurang dari 6 karakter: Simpan disabled. |
| Pasca-kondisi | Password diperbarui |

## 7.4 Diagram Navigasi

Hubungan antar layar. Kuning menandai tab pada bottom navigation.

*Gambar 5. Peta navigasi layar*

## 7.5 Flowchart Fungsi per Halaman

Setiap flowchart menggambarkan fungsi dan tombol pada satu halaman beserta state yang dihasilkan. Terminal merah menandai halaman tujuan.

### Flowchart 01 Login (Pop Access)

Login email dan password, validasi field, dan perpindahan ke Register.

*Gambar 6. Flowchart 01 Login (Pop Access)*

### Flowchart 02 Register (Pop Access)

Pendaftaran dengan username unik dan verifikasi email.

*Gambar 7. Flowchart 02 Register (Pop Access)*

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

Statistik, Top 4, Reset password, dan Log out.

*Gambar 18. Flowchart 14 Profile*

### Flowchart Reset password (Lupa password)

Alur kode OTP dari Login atau Profile.

*Gambar 19. Flowchart Reset password (Lupa password)*

## 7.6 Data Flow Diagram Level 0 (Diagram Konteks)

Popmates berinteraksi dengan Pengguna, TMDB API, dan Supabase.

*Gambar 20. DFD level 0*

## 7.7 Data Flow Diagram Level 1

Enam proses utama dan lima penyimpanan data.

*Gambar 21. DFD level 1*

## 7.8 Entity Relationship Diagram

Entitas dan relasi data aplikasi di Supabase (PostgreSQL). MOVIES adalah entitas nyata berupa cache bersama; tabel lain merujuknya lewat movie_id. Email tersimpan di auth.users (milik Supabase) dan tidak ada di PROFILES.

*Gambar 22. Entity Relationship Diagram*

## 7.9 Kamus Data

**PROFILES**

| **Kolom** | **Tipe** | **Keterangan** |
| --- | --- | --- |
| id (PK, FK) | uuid | Sama dengan id di auth.users; hapus berantai |
| username | text | Unik, check ^[a-z0-9]{3,15}$, huruf kecil; dipakai untuk tampilan dan tag |
| created_at | timestamptz | Waktu register |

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
| profiles | Milik sendiri, atau user yang satu plan dengan saya | Hanya lewat trigger handle_new_user | Tidak ada (profil tidak dapat diedit) |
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
| Pop Schedule | View ticket_cards dengan user_id = saya dan status dalam (accepted, finished); sisi klien menyaring reviewed = false |
| Ticket Box | View ticket_cards dengan user_id = saya; tab memfilter status; stream plan_members milik saya untuk pembaruan real-time lalu muat ulang kartu |
| Journal | View ticket_cards dengan user_id = saya dan status = finished, urut finished_at menurun |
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

### A.2 Trigger profil saat Register

| create function handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$ begin   insert into profiles (id, username)   values (new.id, lower(new.raw_user_meta_data->>'username'));   return new;   -- username dipakai: UNIQUE gagal, pendaftaran dibatalkan bersih end $$;  create trigger on_auth_user_created   after insert on auth.users   for each row execute function handle_new_user(); |
| --- |

### A.3 Fungsi bantu, view, dan contoh policy

| create function is_plan_member(p uuid) returns boolean language sql stable security definer set search_path = public as $$   select exists (select 1 from plan_members                   where plan_id = p and user_id = auth.uid()) $$;  create function shares_plan(u uuid) returns boolean language sql stable security definer set search_path = public as $$   select exists (select 1 from plan_members a join plan_members b                    on a.plan_id = b.plan_id                   where a.user_id = auth.uid() and b.user_id = u) $$;  alter table profiles enable row level security; alter table movies enable row level security; alter table plans enable row level security; alter table plan_members enable row level security; alter table reviews enable row level security; -- (bucket_items dan top4_items: aktifkan RLS, policy user_id = auth.uid())  create policy profiles_select on profiles for select   using (id = auth.uid() or shares_plan(id)); create policy movies_select on movies for select to authenticated using (true); create policy movies_insert on movies for insert to authenticated with check (true); create policy plans_select on plans for select using (is_plan_member(id)); create policy pm_select on plan_members for select   using (user_id = auth.uid() or is_plan_member(plan_id)); create policy reviews_select on reviews for select   using (author_id = auth.uid()          or (plan_id is not null and is_plan_member(plan_id))); create policy reviews_insert on reviews for insert with check (   author_id = auth.uid() and (plan_id is null or exists (     select 1 from plan_members pm      where pm.plan_id = reviews.plan_id and pm.user_id = auth.uid()        and pm.status = 'finished')));  create view ticket_cards with (security_invoker = true) as select pm.plan_id, pm.user_id, pm.role, pm.status, pm.finished_at,        p.type, p.start_at, p.location, p.note, p.host_id,        m.id as movie_id, m.title, m.poster_path, m.release_date,        exists (select 1 from reviews r                 where r.plan_id = pm.plan_id                   and r.author_id = pm.user_id) as reviewed from plan_members pm join plans p on p.id = pm.plan_id join movies m on m.id = p.movie_id; |
| --- |

### A.4 Fungsi aksi (RPC)

| create function create_plan(p_movie_id int, p_type text, p_start_at timestamptz,   p_location text, p_note text, p_mates uuid[] default '{}') returns uuid language plpgsql security definer set search_path = public as $$ declare v_id uuid; m uuid; begin   if auth.uid() is null then raise exception 'not authenticated'; end if;   if p_start_at <= now() then raise exception 'start_at must be in the future'; end if;   if p_type = 'group' and coalesce(array_length(p_mates, 1), 0) = 0 then     raise exception 'group plan needs at least one mate'; end if;   insert into plans (host_id, type, movie_id, start_at, location, note)   values (auth.uid(), p_type, p_movie_id, p_start_at, p_location, p_note)   returning id into v_id;   insert into plan_members (plan_id, user_id, role, status, responded_at)   values (v_id, auth.uid(), 'host', 'accepted', now());   if p_type = 'group' then     foreach m in array p_mates loop       if m <> auth.uid() then         insert into plan_members (plan_id, user_id, role, status)         values (v_id, m, 'mate', 'pending') on conflict do nothing;       end if;     end loop;   end if;   return v_id; end $$;  create function respond_invite(p_plan_id uuid, p_accept boolean) returns void language plpgsql security definer set search_path = public as $$ declare v_start timestamptz; begin   select start_at into v_start from plans where id = p_plan_id;   if p_accept and v_start <= now() then raise exception 'invitation expired'; end if;   update plan_members      set status = case when p_accept then 'accepted' else 'declined' end,          responded_at = now()    where plan_id = p_plan_id and user_id = auth.uid() and status = 'pending';   if not found then raise exception 'no pending invitation'; end if; end $$;  create function cancel_plan(p_plan_id uuid) returns void language plpgsql security definer set search_path = public as $$ declare v_host uuid; begin   select host_id into v_host from plans where id = p_plan_id;   if v_host = auth.uid() then     update plan_members set status = 'canceled'      where plan_id = p_plan_id and status in ('pending','accepted');   else     update plan_members set status = 'canceled'      where plan_id = p_plan_id and user_id = auth.uid() and status = 'accepted';   end if;   if not found then raise exception 'nothing to cancel'; end if; end $$;  create function finish_plan(p_plan_id uuid) returns void language plpgsql security definer set search_path = public as $$ declare v_movie int; v_start timestamptz; begin   select movie_id, start_at into v_movie, v_start from plans where id = p_plan_id;   if v_start > now() then raise exception 'not started yet'; end if;   update plan_members set status = 'finished', finished_at = now()    where plan_id = p_plan_id and user_id = auth.uid() and status = 'accepted';   if not found then raise exception 'ticket is not accepted'; end if;   delete from bucket_items where user_id = auth.uid() and movie_id = v_movie; end $$;  create function find_profile(p_username text) returns table (id uuid, username text) language sql stable security definer set search_path = public as $$   select id, username from profiles    where username = lower(p_username) and id <> auth.uid() $$;  -- hak eksekusi: hanya user login revoke all on function create_plan, respond_invite, cancel_plan,   finish_plan, find_profile from public; grant execute on function create_plan, respond_invite, cancel_plan,   finish_plan, find_profile to authenticated; |
| --- |

### A.5 Job terjadwal (FR-27)

| select cron.schedule('expire-pending-invites', '* * * * *', $$   update plan_members pm      set status = 'declined', responded_at = now()     from plans p    where pm.plan_id = p.id      and pm.status = 'pending'      and p.start_at < now() $$); |
| --- |

# Lampiran B. Keputusan dan Hal yang Perlu Diverifikasi

## B.1 Keputusan yang sudah final

- Backend Supabase (Auth, PostgreSQL, Realtime); frontend langsung di APK/AAB tanpa hosting; rilis lewat GitHub Release.

- Login email dan password; Register dengan username, email, password; verifikasi email dan reset password memakai Supabase Auth bawaan.

- Tabel movies bersama (opsi B) tanpa kolom genre; baris dibuat lewat upsert saat film pertama dipakai.

- Rating skala 10 untuk semua (user 1 sampai 10, TMDB tetap tampil walau 0.0). Mates dihapus dari Profile.

- Pending kedaluwarsa memakai pg_cron; Finish memakai fungsi finish_plan; keduanya mengikuti saran default yang disetujui.

- Tag mates exact match, hasil harus muncul dulu baru dapat dipilih; autocomplete hanya bonus.

- Movie Details menampilkan sutradara dan maksimal 5 aktor sebagai baris teks.

- Paging trending terkonfirmasi (tes Postman, 29 November 2026): halaman 2 berbeda dari halaman 1; See all memakai infinite scroll. Rating 0.0 memang muncul untuk film yang belum rilis (mis. vote_count 0) dan tetap ditampilkan.

- Teks genre dihapus dari kartu film; genre hanya tampil di Movie Details (FR-41 dibatalkan, genre/movie/list tidak dipakai).

- Reset password memakai kode OTP 6 digit (tanpa deep link). Verifikasi email saat Register cukup dengan membuka tautan di browser lalu login di aplikasi.

## B.2 Asumsi yang telah disetujui

**Tabel 17. Asumsi yang disetujui kelompok**

| **Asumsi** | **Alasan** |
| --- | --- |
| Password minimal 6 karakter | Mengikuti usulan aturan Register sebelumnya dan batas bawaan Supabase Auth |
| Bio dan nama tampilan dihapus dari Profile | Pengguna menyatakan hanya username dan email; bio tidak disebut ulang |
| Reset password tersedia di Profile dan lewat Lupa password di Login (keduanya wajib) | Disetujui kelompok |
| Satu review mandiri per user per film | Konsekuensi unique (author, movie) yang disepakati; menonton ulang lewat plan baru |
| Review mandiri tidak dihitung dalam statistik Reviews | Reviews menghitung review pada plan yang tampil di Journal |
| Chip dengan banyak genre memakai OR (pemisah │) pada with_genres | Agar hasil tidak terlalu sempit; dapat diubah ke AND bila hasil terlalu luas |

## B.2.1 Keputusan tambahan

- **Genre pada kartu film:** dihapus. Prototipe Figma perlu diubah (Tabel 5).

- **Cara reset password:** kode OTP (tersimpel, tanpa konfigurasi deep link Android). Di dashboard Supabase, template email Reset Password diubah agar menampilkan kode ({{ .Token }}); aplikasi memakai resetPasswordForEmail, verifyOTP (type recovery), lalu updateUser(password).

## B.3 Perlu dicek langsung (bukan keputusan)

**Tabel 18. Pemeriksaan yang masih terbuka sebelum SRS dianggap beku**

| **Pemeriksaan** | **Cara** | **Dampak bila hasilnya berbeda** |
| --- | --- | --- |
| Supabase Realtime | Tes stream() sederhana pada plan_members milik user | Bila tidak andal: Ticket Box memakai tarik-untuk-refresh dan polling ringan (NFR-04) |
| Email dari SMTP bawaan | Daftar dan reset password memakai email di luar anggota tim; pastikan email reset menampilkan kode OTP | Bila gagal atau terbatas: pasang SMTP sendiri di pengaturan Auth (NFR-14) |
| pg_cron | Aktifkan ekstensi lalu uji: buat plan dekat jam mulai dan amati perubahan ke Declined | Bila tidak tersedia di paket: pakai view status turunan sebagai cadangan |
| Kepemilikan proyek Supabase | Tentukan satu pemilik dan siapa yang boleh mengubah skema | Mencegah tabel terhapus tidak sengaja (NFR-13) |
| Proyek aktif sebelum presentasi | Buka dashboard dan pastikan proyek tidak ter-pause pada Pekan 16 | Job pg_cron dan seluruh fitur ikut berhenti bila ter-pause |

Popmates SRS v2.0  |  Halaman
