# Popmates 🍿

> Aplikasi perencana jadwal nonton film bersama teman.
> Mata Kuliah: Pemrograman Mobile

---

## Prasyarat

| Tool | Versi minimum |
|------|--------------|
| Flutter | 3.22+ |
| Dart | 3.3+ |
| Android SDK | API 21+ (minSdk) |

---

## Cara Menjalankan

### 1. Clone dan install dependensi

```bash
git clone <repo-url>
cd popmates
flutter pub get
```

### 2. Siapkan variabel konfigurasi

Aplikasi membaca tiga nilai dari `--dart-define`. **Jangan hardcode di kode.**

| Variabel | Deskripsi | Cara mendapat |
|----------|-----------|---------------|
| `TMDB_TOKEN` | TMDB API Read Access Token (Bearer) | [themoviedb.org/settings/api](https://www.themoviedb.org/settings/api) |
| `SUPABASE_URL` | URL proyek Supabase | Dashboard → Settings → API |
| `SUPABASE_ANON_KEY` | Anon (public) key Supabase | Dashboard → Settings → API |

> ⚠️ **JANGAN** commit nilai asli ke repository.
> **JANGAN** menggunakan `service_role` key di aplikasi.

### 3. Jalankan via CLI

```bash
flutter run \
  --dart-define=TMDB_TOKEN=<token> \
  --dart-define=SUPABASE_URL=https://<project>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon_key>
```

### 4. Jalankan via VS Code

1. Buka `.vscode/launch.json`.
2. Isi nilai `YOUR_*` dengan token asli (file ini **tidak** di-commit).
3. Tekan **F5** atau pilih konfigurasi **"Popmates (dev)"**.

---

## Build APK

```bash
flutter build apk --release \
  --dart-define=TMDB_TOKEN=<token> \
  --dart-define=SUPABASE_URL=https://<project>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon_key>
```

APK output: `build/app/outputs/flutter-apk/app-release.apk`

---

## Menjalankan Test

```bash
flutter test
```

---

## Setup Supabase

1. Buat proyek baru di [supabase.com](https://supabase.com).
2. Aktifkan ekstensi **pg_cron** di *Database → Extensions*.
3. Jalankan migration SQL dari `supabase/migrations/` di *SQL Editor* secara berurutan.
4. Di *Authentication → Email Templates*, ubah template **Reset Password** agar memuat `{{ .Token }}` (kode OTP 6 digit).
5. Aktifkan **Confirm email** di *Authentication → Providers → Email*.

---

## Atribusi

Film dan rating dari **The Movie Database (TMDB)**.
*This product uses the TMDB API but is not endorsed or certified by TMDB.*

---

## Struktur Proyek

```
lib/
  main.dart          Entry point; init Supabase
  app.dart           MaterialApp.router + go_router
  core/
    config.dart      --dart-define constants
    router.dart      go_router routes + redirect guard
    validators.dart  Username / password / email validation
    date_utils.dart  UTC ↔ local conversion helpers
    result/          Result<T> monad (Ok / Err)
    theme/           AppColors, AppTheme, AppThemeExtension
  data/
    models/          Dart models (Movie, Plan, TicketCard, …)
    tmdb/            TMDB API repository
    supabase/        Supabase repositories (auth, bucket, plan, …)
  providers/         ChangeNotifier providers (one per domain)
  ui/
    widgets/         Shared widgets (PillButton, PillField, …)
    screens/         One folder per screen
supabase/
  migrations/        Ordered .sql files (run in Supabase SQL Editor)
test/                Unit + widget tests
docs/
  SRS.md             Software Requirements Specification
  DECISIONS.md       Design decisions log
  CHECKLIST.md       FR/NFR traceability table
```
