# Validasi fondasi

Pembaruan 17 Desember 2026: MCP aktif, API Vercel memakai Supabase, APK demo terhubung tersedia, dan perjalanan Android untuk katalog/login/koleksi tersimpan cloud/logout lulus pada emulator API 35. Lihat [laporan verifikasi Supabase](SUPABASE_LIVE_VALIDATION.md) untuk bukti dan batas pengujian; tabel di bawah merupakan baseline pengujian fondasi.

Pemeriksaan lokal pada Windows, 13 Desember 2026. Pemeriksaan ini membuktikan fondasi kode, bukan acceptance seluruh MVP.

| Pemeriksaan | Hasil |
|---|---|
| Backend TypeScript | Lulus |
| Backend ESLint | Lulus |
| Backend Vitest | 10 tes lulus: 5 API, 5 PostgreSQL/RLS |
| Next.js production build | Lulus |
| Smoke test HTTP produksi lokal | Lulus: 33 permintaan pada server Next.js produksi, mode demo dan konfigurasi kosong |
| Flutter analyze | Lulus, tanpa temuan |
| Flutter test | 9 tes lulus: 6 core, 2 widget, 1 perjalanan UI lengkap |
| Android APK debug demo | Lulus pada percobaan ulang: APK 185.119.468 byte, build sekitar 913 detik |
| Android emulator smoke awal | APK terpasang, onboarding dan Beranda berhasil ditampilkan; full native journey belum selesai |
| iOS compile / signing | Belum dijalankan; lingkungan saat ini Windows |
| QR / Code 128 kamera fisik | Belum diuji |
| Supabase deployment / RLS nyata | Belum diuji; tes lokal memakai PostgreSQL PGlite dengan scaffold auth/storage |
| ARCore / ARKit / audio / model parity | Belum diimplementasikan atau diuji |

Tes widget mencakup onboarding yang dapat dilewati, navigasi guest, pencarian, detail dan penyimpanan koleksi tersimpan. Tes tampilan tambahan memakai viewport 390 × 844 dan text scale 200%. Tes core memeriksa validasi kode, konsistensi sepuluh demo, fallback offline, pemisahan cache environment, larangan menghidupkan koleksi dari cache setelah 404 server, persistensi koleksi tersimpan/riwayat dan validasi kontras branding.

Pengujian perjalanan UI tambahan memakai font Lora/Plus Jakarta Sans asli dan mencakup seluruh route yang sudah diimplementasikan: dua langkah onboarding, beranda, kategori/search/empty, detail, tambah/hapus koleksi tersimpan, riwayat kosong, scanner saat izin ditolak, URL tidak valid, kode tidak dikenal, normalisasi input manual valid, satu event riwayat, hapus event, profil, pengaturan, hapus cache tanpa menghapus koleksi tersimpan, dan Jelajah pada text scale 200%. Kamera digantikan stub permission-denied; repository widget memakai snapshot fixture deterministik. I/O repository diuji secara terpisah pada core tests.

Pemeriksaan screenshot menemukan `fontFamily` belum ditetapkan pada beberapa override body dan label navigasi. Theme sudah diperbaiki untuk memakai Plus Jakarta Sans dan seluruh tes diulang hingga lulus.

## Uji Android 14 Desember 2026

Desain putih-teal diterapkan, lalu APK debug demo diuji pada emulator Android 17 (GPU host, tanpa jendela): 22 pemeriksaan lulus, termasuk dekode QR melalui kamera virtual. Uji dijalankan bertahap pada APK yang sama karena perbaikan skrip uji di tengah jalan. Belum diuji pada ponsel fisik maupun iOS.

- Alur: `scripts/android-journey.mjs` dan `scripts/android-qr-check.mjs` (`ANDROID_SERIAL` memilih perangkat). Uji QR memerlukan poster QR `MUSEUM-002` di scene kamera virtual.
- Screenshot dan hasil: `artifacts/android/v2/`.
- Laporan klien: `output/pdf/Museum_AR_Laporan_UI_App.pdf`, dibuat oleh `scripts/create-app-report.mjs`.

Galeri di bawah berasal dari renderer tes, bukan dari perangkat, dan ringkasan `preview-ui.png` masih menampilkan desain lama. Untuk tampilan terkini gunakan screenshot Android di atas.

## Artefak UI

- [Galeri 16 screenshot](../artifacts/ui/index.html)
- [Ringkasan enam layar](../artifacts/ui/preview-ui.png)
- [Manifest screenshot](../artifacts/ui/manifest.json)

Screenshot berasal dari renderer Flutter, bukan mockup. Viewport 390 × 844, ekspor PNG pixel ratio 2 (780 × 1688). Screenshot tidak menyertakan status bar perangkat asli dan tidak membuktikan rendering native kamera/AR. Foto/model/audio masih placeholder atau nonaktif sesuai status implementasi.

Reproduksi, dari `mobile`:

```powershell
flutter analyze
flutter test --dart-define=CAPTURE_UI=true --reporter expanded
```

Dari root: `node scripts/build-ui-gallery.mjs`. Dari `backend`: `npm.cmd run build` lalu `npm.cmd run smoke`. Smoke script memulai server loopback sementara pada port 3111/3112 dan menutupnya otomatis.

Angka performa, reliabilitas scan, FPS, konten kurator dan build distribusi pada PRD tetap target, belum hasil pengukuran.

Emulator `Resizable_Experimental` sempat menampilkan ANR proses system/System UI saat boot awal. Setelah memilih Wait, aplikasi menampilkan onboarding dan Beranda; ini tidak dianggap lulus uji stabilitas perangkat. Pengujian native lanjutan sempat terhenti oleh penanganan stderr peringatan multi-display pada skrip capture, bukan exception aplikasi. Screenshot emulator tersedia di `artifacts/android/`.
