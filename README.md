
# PopMates 🍿

> Aplikasi Android perencana jadwal nonton film bersama teman.  
---

## Kelompok 9 – Kelas B
**Mata Kuliah: Pemrograman Mobile**

| No. | Nama | NIM | GitHub |
|---|---|---|---|
| 1 | Andi Muh. Daffa Dermawan | D121241088 | [@dafwann](https://github.com/dafwann) |
| 2 | Gabriel Imanuel Kole | D121241065 | [@nonzero6](https://github.com/nonzero6) |
| 3 | Adelia Fachrani | D121241020 | [@adeliaunofficial](https://github.com/adeliaunofficial) |
| 4 | Intan | D121241086 | [@intanTebayyo-04](https://github.com/intanTebayyo-04) |

---

## Rilis Aplikasi 🔗

Popmates sudah memiliki rilis versi pertama yang dapat diakses melalui GitHub Releases.

- **Versi:** [v1.0.0](https://github.com/dafwann/popmates/releases/tag/v1.0.0) (Latest)
- **Release Notes & Download APK:** [GitHub Releases](https://github.com/dafwann/popmates/releases)

---

## Prasyarat

| Tool | Versi minimum |
|------|--------------|
| Flutter | 3.22+ |
| Dart | 3.3+ |
| Android SDK | API 21+ (minSdk) |
| Emulator / Perangkat | Image bertanda **Google Play** (Google Play Services aktif) |

---

## Cara Menjalankan

### 1. Clone dan install dependensi

```bash
git clone <repo-url>
cd popmates
flutter pub get
```

### 2. Siapkan variabel konfigurasi

Aplikasi membaca empat nilai dari `--dart-define` (lihat `.env.example`). **Jangan hardcode di kode.**

| Variabel | Deskripsi | Cara mendapat |
|----------|-----------|---------------|
| `TMDB_TOKEN` | TMDB API Read Access Token (Bearer) | [themoviedb.org/settings/api](https://www.themoviedb.org/settings/api) |
| `SUPABASE_URL` | URL proyek Supabase | Dashboard → Settings → API |
| `SUPABASE_ANON_KEY` | Anon (public) key Supabase | Dashboard → Settings → API |
| `GOOGLE_WEB_CLIENT_ID` | OAuth 2.0 Client ID tipe **Web** | Google Cloud Console → Credentials |

> ⚠️ **JANGAN** commit `.env.local` atau nilai asli ke repository.  
> ⚠️ **JANGAN** menggunakan `service_role` key atau **Google Client Secret** di aplikasi maupun repository.

---

## Setup Google Cloud & Supabase (Wajib untuk Google Sign-In)

1. **OAuth Consent Screen** (Google Cloud Console → *APIs & Services → OAuth consent screen*):
   - Pilih **External**.
   - Atur status ke **In production** agar teman/dosen dapat login langsung. Jika masih **Testing**, daftarkan email setiap penguji di *Test users*.
2. **Client ID Web**:
   - Buat OAuth 2.0 Client ID tipe **Web application**.
   - Isi *Authorized redirect URI* dengan callback URL yang ditampilkan Supabase pada halaman provider Google (`https://<project-ref>.supabase.co/auth/v1/callback`).
   - Catat **Client ID** untuk `GOOGLE_WEB_CLIENT_ID`. **Client Secret** hanya dimasukkan ke dashboard Supabase (JANGAN masukkan ke repo).
3. **Client ID Android** (per SHA-1 laptop developer):
   - Package name = `applicationId` di `android/app/build.gradle.kts`, yaitu `com.popmates.popmates`.
   - Karena SHA-1 debug **berbeda di tiap laptop**, buat satu Android Client ID per SHA-1 developer:
     - **Mac / Linux:**
       ```bash
       keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
       ```
     - **Windows PowerShell:**
       ```powershell
       keytool -list -v -keystore $env:USERPROFILE\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android
       ```
   - Salin nilai **SHA-1** ke form Android Client ID di Google Cloud.
4. **Supabase Dashboard**:
   - Buka **Authentication → Sign In / Providers → Google**.
   - Aktifkan provider Google, isi **Client ID (Web)** dan **Client Secret**.
   - Tambahkan Client ID Web (dan Android bila diminta) ke **Authorized Client IDs**.
   - Aktifkan **"Skip nonce check"** hanya jika muncul error nonce saat login.
   - Jalankan seluruh migrasi SQL di `supabase/migrations/` secara berurutan di *SQL Editor* (lihat [supabase/README.md](supabase/README.md)).
5. **`.env.local` & Menjalankan Aplikasi**:
   - Salin `.env.example` menjadi `.env.local` (sudah di-ignore oleh git) dan isi nilainya.
   - **Contoh di Mac / Linux:**
     ```bash
     flutter run \
       --dart-define=TMDB_TOKEN="your_tmdb_token" \
       --dart-define=SUPABASE_URL="https://your-project.supabase.co" \
       --dart-define=SUPABASE_ANON_KEY="your_anon_key" \
       --dart-define=GOOGLE_WEB_CLIENT_ID="your_web_client_id.apps.googleusercontent.com"
     ```
   - **Contoh di Windows PowerShell:**
     ```powershell
     flutter run `
       --dart-define=TMDB_TOKEN="your_tmdb_token" `
       --dart-define=SUPABASE_URL="https://your-project.supabase.co" `
       --dart-define=SUPABASE_ANON_KEY="your_anon_key" `
       --dart-define=GOOGLE_WEB_CLIENT_ID="your_web_client_id.apps.googleusercontent.com"
     ```
   - Atau lewat VS Code: isi placeholder pada `.vscode/launch.json` lalu tekan **F5**.
6. **Emulator Android**:
   - Wajib memakai system image bertanda **Google Play** (Mac Apple Silicon: `arm64-v8a`; Windows: `x86_64`).
   - Pastikan akun Google sudah ditambahkan di emulator melalui **Settings → Passwords & accounts**.
   - Untuk menguji RLS dan fitur Group Plan, siapkan minimal **dua akun Google** yang berbeda.

---

## Build APK

```bash
flutter build apk --release \
  --dart-define=TMDB_TOKEN=<token> \
  --dart-define=SUPABASE_URL=https://<project>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon_key> \
  --dart-define=GOOGLE_WEB_CLIENT_ID=<web_client_id>
```

APK output: `build/app/outputs/flutter-apk/app-release.apk`

---

## Menjalankan Test

```bash
flutter analyze
flutter test
```

---

## Atribusi

Film dan rating dari **The Movie Database (TMDB)**.  
*This product uses the TMDB API but is not endorsed or certified by TMDB.*
