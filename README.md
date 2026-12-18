# Museum AR

Implementasi awal PRD v1.2: Flutter Android/iOS, Next.js API-only, dan Supabase. Nama museum, data, dan ilustrasi saat ini **simulasi**, bukan katalog resmi.

## Status

Fondasi dan alur mobile dasar sudah diimplementasikan. Ini **belum MVP P0 lengkap**. Lihat [status implementasi](docs/IMPLEMENTATION.md) untuk cakupan dan gate berikutnya.

- Flutter: onboarding dapat dilewati, navigasi lima tujuan, beranda, katalog dengan pencarian/filter, kamera QR/Code 128 dan kode manual, detail/transkrip, koleksi tersimpan/riwayat guest lokal, cache metadata, profil tamu dan bantuan.
- API: status, health, museum, kategori, katalog aktif, detail dan lookup kode. Error envelope, ETag, validasi, cache publik; tidak ada endpoint akun yang pura-pura berfungsi.
- SQL: tabel, constraint, index, profile trigger, RLS kepemilikan, bucket publik/private. Sepuluh seed bertanda **demo** (`is_demo`) dan aktif tanpa media; koleksi asli tetap ditolak aktivasinya jika metadata aset wajib belum lengkap.
- Desain: warna PRD, font Lora dan Plus Jakarta Sans dibundel beserta OFL, resource bahasa Indonesia; resource Inggris disiapkan tetapi belum diterjemahkan/diaktifkan.

## Menjalankan demo lokal

Prasyarat: Flutter 3.47.8 (Dart 3.13.7), SDK Android/perangkat emulator atau iPhone + macOS/Xcode; Node 24+ dan npm. Pada PowerShell yang memblokir `npm.ps1`, gunakan `npm.cmd`.

```powershell
cd mobile
flutter pub get
flutter run --dart-define=DEMO_MODE=true
```

Demo Flutter menggunakan fixture lokal sehingga tidak perlu backend atau akun Supabase. Kode manual `MUSEUM-001` hingga `MUSEUM-010`. Kamera dipakai hanya di layar Pindai. Tidak ada model/audio/foto resmi; tombol media sengaja nonaktif dengan penjelasan.

API demo, dari terminal lain:

```powershell
cd backend
npm.cmd ci
Copy-Item .env.example .env.local
npm.cmd run dev
```

Buka `http://localhost:3000` untuk status dan `/api/v1/collections` untuk JSON demo. Mode demo harus diaktifkan eksplisit; konfigurasi produksi kosong menghasilkan 503 dan tidak otomatis mengembalikan data demo.

## Menghubungkan Supabase / Vercel

1. Buat project Supabase. Untuk project kosong, tempel `supabase/setup_sql_editor.sql` ke SQL Editor (berisi semua migration dan seed; dibuat oleh `scripts/bundle-sql.mjs`). Migration ini belum otomatis diterapkan ke layanan mana pun.
2. Seed hanya berisi 10 koleksi demo. Sebelum rilis resmi nonaktifkan: `update public.collections set is_active=false where is_demo;`. Isi aset, hak distribusi, transkrip, sumber, dan metadata yang diverifikasi sebelum mengaktifkan baris. Lihat [panduan konten](docs/CONTENT.md).
3. Di backend: set `DEMO_MODE=false`, `SUPABASE_URL`, dan `SUPABASE_PUBLISHABLE_KEY`. Request publik memakai key publishable sehingga tetap tunduk pada RLS. Secret administratif dicadangkan untuk tahap akun, tidak digunakan oleh katalog.
4. Deploy Vercel dengan root directory `backend`; langkah lengkap ada di [panduan deploy](docs/DEPLOY_VERCEL.md). Aktifkan aturan rate limit platform sebelum endpoint dibuka untuk publik; belum ada rate limit lintas instance dalam kode.
5. Jalankan Flutter dengan API HTTPS yang benar:

```powershell
flutter run --dart-define=API_BASE_URL=https://YOUR-SERVICE.vercel.app/api/v1
```

`DEMO_MODE` default `false`. Android application ID dan bundle ID iOS hasil scaffold netral (`org.museumguide.museum_ar` / `org.museumguide.museumAr`); konfirmasi identifier final sebelum distribusi. iOS hanya bisa dikompilasi/diarsipkan di macOS, dan belum diuji fisik. Signing release masih konfigurasi scaffold dan belum untuk store.

## Validasi

```powershell
cd backend
npm.cmd run typecheck
npm.cmd run lint
npm.cmd test
npm.cmd run build
npm.cmd run smoke
```

```powershell
cd mobile
flutter analyze
flutter test
flutter build apk --debug --dart-define=DEMO_MODE=true
```

Tes API mencakup sepuluh kode, normalisasi, penolakan URL, 404, mode produksi tanpa konfigurasi, dan ETag. Tes SQL menjalankan migrations/seed pada PGlite (PostgreSQL dalam proses) dengan scaffold `auth`/`storage` untuk menguji constraint dan RLS antar pengguna. Ini tidak menggantikan uji integrasi Supabase asli atau perangkat fisik. CI disiapkan untuk pemeriksaan backend/Flutter serta compile iOS tanpa signing; belum dijalankan di GitHub.

Hasil pengujian lokal dan [preview UI](artifacts/ui/index.html) tersedia di [laporan validasi](docs/VALIDATION.md). Untuk meregenerasi screenshot, jalankan `flutter test --dart-define=CAPTURE_UI=true` dari `mobile`, lalu `node scripts/build-ui-gallery.mjs` dari root. Kamera dalam tes UI disimulasikan ditolak; hasilnya tidak menggantikan uji QR pada perangkat fisik.

## Struktur

```text
mobile/                 Flutter Android & iOS
backend/                Next.js API dan tes
supabase/migrations/    Skema, RLS, storage
supabase/seed.sql        10 metadata demo draft
scripts/generate-demo.mjs  Sumber generator fixture demo dan seed
docs/                   Status implementasi dan panduan konten
```

Jalankan `node scripts/generate-demo.mjs` dari root untuk meregenerasi fixture backend, Flutter, dan seed secara konsisten. Generator tidak membuat aset atau menerapkan SQL. Dokumen kebutuhan asli: [PRD v1.2](PRD_Museum_AR_Android_iOS_v1.2.md).

Referensi implementasi: [Next.js Route Handlers](https://nextjs.org/docs/app/getting-started/route-handlers), [Supabase RLS](https://supabase.com/docs/guides/database/postgres/row-level-security), [mobile_scanner](https://pub.dev/packages/mobile_scanner).
