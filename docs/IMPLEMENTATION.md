# Status implementasi

Baseline: PRD v1.2, 13 Desember 2026. Tahap saat ini: fondasi dan mobile core awal; bukan pernyataan seluruh acceptance criteria sudah lulus.

Pembaruan 17 Desember 2026: Supabase asli terhubung, tiga migration tambahan diterapkan, akun demo terkonfirmasi, dan API Vercel memakai database dengan `DEMO_MODE=false`. Satu perjalanan Android untuk katalog live, login, tambah/hapus koleksi tersimpan cloud, dan logout lulus pada emulator API 35. APK demo internal tersedia; penyimpanan token dan fitur produksi masih membutuhkan penguatan. Laporan terbaru dan batas pengujian ada di [SUPABASE_LIVE_VALIDATION.md](SUPABASE_LIVE_VALIDATION.md). Tabel baseline di bawah menjelaskan tahap awal dan tidak menggantikan laporan terbaru.

| Area | Implementasi saat ini | Sisa pekerjaan |
|---|---|---|
| Discovery / konten | Working title netral, 10 kandidat berlabel demo | Konfirmasi museum, hak aset, metadata dan persetujuan kurator |
| Flutter | Scaffold Android/iOS, Riverpod, go_router, Dio, theme/font lokal, ARB ID | QA tampilan fisik, screenshot review, ikon launcher final |
| Guest | Onboarding, beranda, explore/search/filter, detail, koleksi tersimpan dan riwayat lokal | QA kamera QR dan barcode 40 percobaan, recovery lifecycle perangkat |
| Katalog offline | Cache metadata per environment, refresh dan fallback offline | Atomic asset cache, progress/cancel, hash/size, LRU 150 MB dan invalidasi versi media |
| Scanner | QR/Code128, normalisasi, validasi, manual, stop kamera sebelum detail, satu hasil per sesi | Uji izin ditolak, background/resume, pergantian kamera AR fisik |
| Backend | Endpoint GET publik, validasi, error envelope, ETag | Proteksi rate limit lintas instance via platform, deployment dan p95 |
| Supabase | Migration lengkap, RLS, constraint publikasi, seed draft, bucket | Terapkan ke project, uji integrasi auth/storage dan hak staf nyata |
| Branding | Nama/teks backend, palette tervalidasi kontras dengan fallback terakhir valid | Hero/logo/ornamen remote tepercaya dan QA rebranding lengkap |
| AR / 3D / audio | Kontrak Dart ArController, tombol media nonaktif dan pesan jelas | PoC wajib ARCore + ARKit bersamaan audio, native adapters, GLB/USDZ parity, just_audio singleton, viewer 3D |
| Akun | Profile trigger/RLS dan struktur DB disiapkan | Supabase SDK, secure storage, deep links, verifikasi/reset/login/logout, endpoint privat, merge eksplisit, reauth dan deletion |
| CI / distribusi | Workflow backend, Flutter, compile iOS tanpa signing | Jalankan di GitHub, Android build, Mac/Xcode, signing, APK/AAB/IPA, privacy policy produksi |

Pekerjaan lanjutan untuk memenuhi produk AR: PoC AR + satu audio pada Android dan iPhone dengan satu model GLB/USDZ berizin. Hasil gate ini menentukan adapter sebelum memperluas fitur media. Detail deployment dan akun demo saat ini mengikuti laporan Supabase terbaru.

Hasil pemeriksaan lokal dicatat di [VALIDATION.md](VALIDATION.md). Percobaan ulang build APK demo berhasil (sekitar 913 detik). APK terpasang di emulator dan menampilkan onboarding serta Beranda. Ini belum menggantikan QA perangkat fisik atau build iOS.
