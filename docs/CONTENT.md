# Pengelolaan konten

1. Terapkan migrations sesuai urutan dan seed hanya pada environment yang dituju. Semua 10 baris koleksi seed `is_active=false`; API Supabase kosong sampai ada koleksi dipublikasikan.
2. Verifikasi nama, asal komunitas, fungsi, sejarah, provenans, sumber dan hak media bersama kurator. Jangan menganggap daftar kandidat sebagai inventaris museum nyata.
3. Produksi satu master model, ekspor GLB untuk Android/viewer dan USDZ untuk iOS. Target PRD model masing-masing 5 MB, audio 2 MB dan thumbnail 200 KB. Validasi skala, material dan orientasi pada dua perangkat.
4. Unggah draft ke bucket private `museum-drafts`. Tidak ada kebijakan baca/tulis pengunjung pada bucket draft. Konten yang sah untuk distribusi publik diunggah oleh staf melalui Dashboard ke `museum-public/MUSEUM-001/v1/...`.
5. Isi kolom path relatif bucket (contoh `MUSEUM-001/v1/model.glb`, bukan URL penuh), `audio_duration_sec`, transkrip, sumber dan atribusi. Lengkapi pemilik, komunitas, modeler, rekaman dan lisensi di atribusi.
6. Periksa URL/aset dari klien pengunjung, lalu set `is_active=true`. Constraint SQL memeriksa metadata wajib tetapi **tidak** memeriksa keberadaan file atau izin hukum; staf tetap wajib memvalidasi.
7. Untuk revisi, unggah direktori versi baru terlebih dahulu, verifikasi, lalu ubah paths dan naikkan `asset_version`. Metadata API cache maksimal 60 detik. Cache media versi belum diimplementasikan pada tahap fondasi.
8. Menonaktifkan metadata tidak menarik file publik atau salinan offline. Untuk penarikan, hapus/pindahkan objek publik, kelola CDN dan komunikasikan batas cache offline sesuai kebijakan.

QR dan Code 128 memakai payload literal `MUSEUM-001` hingga `MUSEUM-010`. Jangan memasukkan URL atau data pribadi. Validasi scan menolak payload URL, dan kamera tidak membuka tautan eksternal.
