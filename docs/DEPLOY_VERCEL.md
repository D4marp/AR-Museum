# Deploy backend ke Vercel

## Keadaan saat ini

- Production: https://ar-museum-zeta.vercel.app (mode demo).
- Project Vercel `ar-museum` tersambung ke GitHub `D4marp/AR-Museum`, **Root Directory = `backend`**. Setiap push ke `main` otomatis di-deploy; hanya folder backend yang di-build.

## Yang sudah disiapkan

| File | Fungsi |
|---|---|
| `vercel.json` | Framework Next.js, region `dub1` (Dublin, dekat database) |
| `package.json` | Node `24.x`, perintah `verify:deploy` |
| `.vercelignore` | `.env*`, `node_modules`, dan tes tidak ikut diunggah |
| `next.config.ts` | Header keamanan dasar |

## A. Deploy mode demo (tanpa database)

Cocok untuk memperlihatkan app ke klien. Data yang tampil adalah 10 koleksi contoh.

Push ke `main`, atau atur variabel dari **root repo** (bukan dari `backend`):

```powershell
npx vercel env ls production
cd backend
npm run verify:deploy -- https://ar-museum-zeta.vercel.app
```

Untuk project Vercel baru: import repo GitHub, set Root Directory `backend`, tambahkan `DEMO_MODE=true`, lalu deploy.

Gunakan **domain production**. URL per-deployment biasanya dikunci Deployment Protection sehingga app mobile tidak bisa mengaksesnya.

## B. Deploy dengan Supabase (data asli)

1. Buat project Supabase. Region-nya harus berdekatan dengan region Vercel (project saat ini `eu-west-1`, Irlandia, dipasangkan dengan `dub1`).
2. Di SQL Editor tempel isi `supabase/setup_sql_editor.sql` (semua migration dan seed). Project yang sudah memakai skema lama memakai `supabase/update_sql_editor.sql` untuk pembaruan demo, akun demo, dan pembatasan helper internal. Pada project `fmweltsnkptidqntpcan`, pembaruan ini sudah diterapkan lewat MCP pada 15 Desember 2026; lihat [hasil verifikasi](SUPABASE_LIVE_VALIDATION.md).
3. Tambahkan variabel di Vercel:

| Nama | Nilai |
|---|---|
| `DEMO_MODE` | `false` |
| `SUPABASE_URL` | URL project Supabase |
| `SUPABASE_PUBLISHABLE_KEY` | Publishable key (`sb_publishable_...`) |

`SUPABASE_SECRET_KEY` tidak dipakai backend ini, jadi jangan diisi.

4. Deploy ulang (Vercel Dashboard → Deployments → Redeploy, atau push ke `main`). Perubahan variabel baru berlaku setelah deploy ulang.

**Koleksi yang tampil** adalah 10 data demo yang ditandai `is_demo` (muncul dengan label simulasi di app). Koleksi asli baru bisa aktif jika thumbnail, GLB, USDZ, audio, durasi, transkrip, sumber, dan atribusinya lengkap. Sebelum rilis resmi nonaktifkan data demo dengan `update public.collections set is_active=false where is_demo;`. Lihat [CONTENT.md](CONTENT.md).

Bucket saat ini membatasi file maksimal 20 MB, jadi model 3D ratusan MB harus dikompres dulu.

## Sebelum dibuka untuk umum

- **Rate limit:** Vercel Dashboard → Firewall → tambah aturan untuk path yang diawali `/api/v1`. Pengunjung di Wi-Fi museum berbagi satu IP publik, jadi batas per IP harus longgar (misalnya mulai dari 600 request per menit), lalu disesuaikan dari data pemakaian.
- **Paket:** Vercel Hobby hanya untuk pemakaian non-komersial. Proyek berbayar untuk klien umumnya perlu paket Pro.
- **Log:** jika API menjawab 503, penyebabnya ada di Vercel → Logs (cari `[catalog]` atau `[api]`).

## Menyambungkan app Android

```powershell
cd mobile
flutter build apk --release --dart-define=API_BASE_URL=https://ar-museum-zeta.vercel.app/api/v1
```

Jangan sertakan `DEMO_MODE`, agar app mengambil data dari server. APK ini masih memakai signing bawaan scaffold: bisa dipasang untuk uji coba, belum untuk Play Store.

Untuk APK dengan login Supabase, ekspor hanya konfigurasi publik dari environment backend:

```powershell
cd backend
npm.cmd run config:mobile
cd ../mobile
flutter build apk --debug --dart-define-from-file=config/supabase.local.json
```

File konfigurasi lokal diabaikan Git dan tidak memuat secret/service-role key. `API_BASE_URL` default menunjuk domain Vercel di atas; katalog masih fixture jika environment Vercel tetap `DEMO_MODE=true`, meskipun login Supabase pada APK sudah aktif.
