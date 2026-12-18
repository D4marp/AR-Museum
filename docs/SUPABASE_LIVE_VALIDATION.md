# Validasi Supabase museum - 17 Desember 2026

Status: demo internal terhubung siap diserahkan. Ini belum merupakan rilis produksi produk AR lengkap.

MCP `supabase-museum-ar` aktif setelah reload jendela VS Code. Project diverifikasi melalui MCP: `fmweltsnkptidqntpcan` (`https://fmweltsnkptidqntpcan.supabase.co`). Server global `supabase` untuk project lain dipertahankan.

## Database

Skema fondasi dan seed draft sudah ada sebelum koneksi MCP ini; migration history sebelumnya kosong, sesuai pemasangan melalui SQL Editor. Fondasi tidak dijalankan ulang.

Migration tambahan diterapkan melalui MCP:

| Versi remote | Nama | Sumber lokal |
|---|---|---|
| 20261215130010 | demo_records | `supabase/migrations/202612150001_demo_records.sql` |
| 20261215130015 | demo_user | `supabase/migrations/202612150002_demo_user.sql` |
| 20261215130020 | internal_function_privileges | `supabase/migrations/202612150003_internal_function_privileges.sql` |

Hasil query verifikasi: 10 koleksi demo aktif, satu akun demo terkonfirmasi, satu profil demo. Koleksi asli tetap membutuhkan metadata aset lengkap untuk dipublikasikan. Bucket publik `museum-public` dan bucket private `museum-drafts` sudah tersedia.

Hak EXECUTE langsung untuk `anon`, `authenticated`, dan `PUBLIC` pada trigger helper `create_profile()` dan event-trigger helper `rls_auto_enable()` ditutup. Trigger tetap dipertahankan. Dua tes PostgreSQL tambahan memeriksa penolakan akses pengunjung dan pembuatan profil melalui trigger setelah pembatasan tersebut.

## Pengujian nyata

`npm.cmd run smoke:supabase` lulus 16 pemeriksaan HTTP pada Supabase asli:

- Katalog publik 10 koleksi, empat kategori, dan pengaturan museum.
- Pembacaan profil oleh pengunjung anonim ditolak.
- Password salah ditolak; login akun demo berhasil.
- Identitas terverifikasi dan profil hasil trigger sesuai akun.
- Koleksi tersimpan dan riwayat akun dapat dibaca.
- Penambahan koleksi tersimpan dengan `user_id` palsu ditolak oleh RLS (`42501`).
- Pemanggilan helper internal oleh pengunjung dan anggota ditolak.
- Refresh session, logout session pengujian saja, dan penolakan refresh setelah logout berhasil.

Tes tidak menyimpan token/password ke laporan dan tidak menghasilkan perubahan koleksi tersimpan/riwayat yang berhasil. Bukti terstruktur: `artifacts/supabase/live-smoke.json`. Skrip memakai akun demo yang memang sudah disediakan pada migration; bukan akun pengguna pribadi. Confirm email global tidak dimatikan.

`npm.cmd run smoke:supabase-api` juga lulus **28 pemeriksaan HTTP** dengan server Next.js lokal dan `DEMO_MODE=false`: katalog benar-benar dibaca melalui publishable key/RLS dari Supabase, seluruh sepuluh pasangan detail/scan cocok, pengaturan/kategori tersedia, conditional GET menghasilkan 304, kode asing 404, dan input rusak 400. Bukti: `artifacts/supabase/local-api-smoke.json`. Server loopback pengujian ditutup otomatis setelah selesai.

Backend: 16 tes otomatis lulus, termasuk tes RLS lokal. Flutter: 15 tes lulus, termasuk tes auth dengan adapter tiruan dan perjalanan UI. Tes API nyata di atas tidak berarti login Android/iOS fisik sudah diuji.

## Konfigurasi aplikasi

Deployment produksi `https://ar-museum-zeta.vercel.app` sudah diperbarui dengan `DEMO_MODE=false`, URL Supabase, dan publishable key. Tidak ada service-role key yang dikirim ke aplikasi. Deployment Vercel `dpl_7X2Dx1GsdTMKvkt7SSqjsjdgneAW` berstatus READY.

`npm.cmd run verify:deploy -- https://ar-museum-zeta.vercel.app --require-supabase` lulus **28 pemeriksaan** terhadap domain publik, termasuk seluruh 10 pasangan detail/scan dan `meta.demo=false`. Bukti: `artifacts/supabase/vercel-live-smoke.json`. Katalog Vercel sekarang membaca Supabase asli; isi koleksinya tetap konten demo.

`npm.cmd run config:mobile` mengekspor **hanya** `API_BASE_URL`, URL Supabase, publishable key, dan `DEMO_MODE=false` ke `mobile/config/supabase.local.json` (diabaikan Git). Secret/service-role key tidak diekspor ke Flutter.

Build ulang:

```powershell
cd mobile
flutter build apk --debug --dart-define-from-file=config/supabase.local.json
```

## APK Android

Build aplikasi biasa (`--target lib/main.dart`) berhasil pada 16 Desember 2026 dengan konfigurasi Supabase publik dan API Vercel aktif. Berkas handoff: `artifacts/releases/Museum_AR_Demo_Supabase.apk`, ukuran 225.242.121 byte; SHA-256 `A70DDA3213F8619B5D22A58ED6569DFEB1B6535FC0918B6B1A16047CF7D35784`.

Pemeriksaan paket: `org.museumguide.museum_ar`, versi `0.1.0`/1, Android minimum API 24, target API 36, arsitektur ARM/ARM64/x86_64. Inspeksi bundle memastikan alamat API dan project Supabase sesuai, serta tidak memuat judul skenario integration test. Bukti: `artifacts/supabase/android-apk-inspection.json` dan `android-final-build.log`.

`apksigner verify --verbose --print-certs` berhasil (exit 0, signature v2 valid). Sertifikat `Android Debug` sesuai tujuan demo internal; bukan signing untuk distribusi store. Bukti: `artifacts/supabase/android-apk-signature.log`.

Pada 17 Desember 2026, **satu perjalanan integration test Android lulus sepenuhnya** (`All tests passed`, exit 0), melalui `flutter test integration_test/supabase_journey_test.dart` dengan konfigurasi Supabase asli. Perangkat pengujian: emulator Android 15/API 35, AVD QA terpisah, layar 720 x 1280 dengan density 420. Kode aplikasi dan konfigurasi publik sama dengan APK handoff; APK pengujian memakai entrypoint tes tersendiri dan tidak didistribusikan.

Alur yang dibuktikan: startup/onboarding tamu, katalog live 10 koleksi tanpa fallback offline, navigasi Profil, login akun demo ke Supabase asli, pencarian dan detail koleksi, penambahan koleksi tersimpan yang dibaca kembali dari database, penghapusan koleksi tersimpan yang dikonfirmasi di database, tombol kembali, dan logout lokal melalui UI. Data koleksi tersimpan yang sudah ada tidak dihapus oleh tes; sesi QA ditutup pada teardown. Penyimpanan lokal QA memakai prefix terpisah.

Helper tes menangani pengguliran pada layar kecil dan menggunakan widget `BackButton` agar tidak bergantung pada label bahasa Inggris. Analisis statis `dart analyze integration_test` juga lulus tanpa temuan. Bukti akhir: `artifacts/supabase/android-integration-test.log`, `android-integration-results.json`, dan `android-integration-analyze.log`. Pengujian ini tidak mencakup kamera QR, perangkat fisik, iOS, performa, AR, model 3D, atau audio.

## Batas yang masih berlaku

- Advisor masih melaporkan leaked-password protection belum aktif: [panduan Supabase](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection). Ada tiga saran index foreign key ([panduan perbaikan](https://supabase.com/docs/guides/database/database-linter?lint=0001_unindexed_foreign_keys)); tidak ada klaim uji beban/performa.
- Penyimpanan token Flutter masih mengikuti implementasi auth saat ini; secure storage, reset/hapus akun, retry sinkronisasi, media AR/3D/audio, signing rilis, dan QA perangkat tetap pekerjaan lanjutan.
- Akun dan koleksi demo tetap merupakan simulasi. APK debug hanya untuk pengujian internal, bukan paket distribusi store.
