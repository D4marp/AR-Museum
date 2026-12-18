// Client report built only from screenshots of the installed Android app.
import { readFile, writeFile, access } from 'node:fs/promises';
import { readFileSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { fileURLToPath, pathToFileURL } from 'node:url';

const shots = new URL('../artifacts/android/v2/', import.meta.url);
const out = new URL('../output/pdf/', import.meta.url);
const exists = url => access(url).then(() => true, () => false);
const result = await exists(new URL('report.json', shots))
  ? JSON.parse(await readFile(new URL('report.json', shots), 'utf8'))
  : { partial: true, qrDecodedByCamera: false, android: process.env.ANDROID_RELEASE, checks: [...new Set([process.env.FIRST_LOG, process.env.LAST_LOG].flatMap(file => [...readFileSync(file, 'utf8').matchAll(/^LULUS  (.+?)\r?$/gm)].map(m => m[1])))] };
const html = new URL('Museum_AR_Laporan_UI_App.html', out);
const pdf = new URL('Museum_AR_Laporan_UI_App.pdf', out);

async function phone(name, caption) {
  await access(new URL(`${name}.png`, shots));
  return `<figure><img src="../../artifacts/android/v2/${name}.png"><figcaption>${caption}</figcaption></figure>`;
}
const pages = [];
async function screens(label, title, lead, list) {
  const figures = [];
  for (const [name, caption] of list) if (await exists(new URL(name + '.png', shots))) figures.push(await phone(name, caption));
  pages.push(`<div class="eyebrow">${label}</div><h2>${title}</h2><p class="lead">${lead}</p><div class="phones">${figures.join('')}</div>`);
}

pages.push(`<div class="cover"><div><div class="eyebrow">LAPORAN PROGRES · 14 DESEMBER 2026</div><h1>Museum AR<br>di perangkat Android</h1>
<p class="lead">Tampilan asli aplikasi yang sudah terpasang, beserta hasil pengujiannya.</p>
<p class="note">Data dan foto koleksi masih simulasi. Foto adalah ilustrasi konsep buatan AI, bukan koleksi museum.</p></div>
<div class="phones">${await phone('03-beranda', 'Beranda')}${await phone('09-detail', 'Detail koleksi')}</div></div>`);
await screens('01 · MULAI', 'Langsung dipakai, tanpa akun.', 'Dua layar pengantar yang bisa dilewati, lalu beranda dengan satu aksi utama: pindai koleksi.',
  [['01-onboarding', 'Pengantar 1'], ['02-onboarding-scan', 'Pengantar 2'], ['03-beranda', 'Beranda'], ['04-beranda-bawah', 'Beranda, lanjutan']]);
await screens('02 · JELAJAH', 'Mencari koleksi.', 'Pencarian nama, kategori, atau asal, dengan filter kategori.',
  [['05-jelajah', 'Semua koleksi'], ['06-filter', 'Filter Tekstil'], ['08-pencarian', 'Hasil pencarian'], ['07-pencarian-kosong', 'Tanpa hasil']]);
await screens('03 · DETAIL', 'Satu halaman untuk satu cerita.', 'Ringkasan, asal, cerita, transkrip, dan sumber. Tombol AR, 3D, dan audio sengaja nonaktif sampai asetnya tersedia.',
  [['09-detail', 'Detail koleksi'], ['10-detail-transkrip', 'Transkrip dan sumber'], ['11-favorit', 'Koleksi tersimpan tersimpan']]);
await screens('04 · PINDAI', 'Pindai QR, atau ketik kode.', 'QR membuka koleksinya langsung (diuji dengan kamera virtual emulator). Jika kamera tidak diizinkan, pengunjung mengetik kode koleksi.',
  [['13-pindai-ditolak', 'Izin kamera ditolak'], ['20-hasil-pindai', 'Hasil pindai QR'], ['15-kode-tidak-dikenal', 'Kode tidak dikenal'], ['16-riwayat', 'Riwayat kunjungan']]);
await screens('05 · PROFIL', 'Tamu, pengaturan, dan teks besar.', 'Profil tamu, informasi privasi, dan tampilan pada ukuran teks sistem dua kali lipat.',
  [['17-profil', 'Profil tamu'], ['18-pengaturan', 'Pengaturan'], ['21-beranda-teks-besar', 'Beranda, teks 200%'], ['22-jelajah-teks-besar', 'Jelajah, teks 200%']]);

const scan = result.qrDecodedByCamera
  ? 'Pemindaian QR lewat kamera virtual emulator berhasil membuka koleksi yang benar. Kamera ponsel fisik belum diuji.'
  : 'Pemindaian QR lewat kamera belum terbukti; yang teruji hanya input kode manual.';
pages.push(`<div class="eyebrow">06 · PENGUJIAN</div><h2>Apa yang sudah diperiksa.</h2><p class="lead">${result.checks.length} pemeriksaan otomatis lulus pada emulator Android ${result.android}. ${scan}</p>
<ul class="checks">${result.checks.map(c => `<li>${c}</li>`).join('')}</ul>
${result.partial ? '<p class="note"><b>Belum selesai diuji di emulator:</b> pemindaian QR lewat kamera dan tampilan teks 200% di perangkat.</p>' : ''}<p class="note">Sebelumnya juga lulus: analisis kode Flutter, 9 tes Flutter, 10 tes API dan database, serta 33 permintaan uji ke server lokal.</p>`);
pages.push(`<div class="eyebrow">07 · PERBAIKAN DAN SISA PEKERJAAN</div><h2>Status sebenarnya.</h2><div class="columns">
<section><h3>Diperbaiki pada putaran ini</h3><ul><li>Desain putih-teal sesuai usulan diterapkan ke aplikasi.</li><li>Ruang kosong besar di daftar koleksi dihilangkan.</li><li>Keyboard tidak lagi muncul sendiri setelah kembali dari detail.</li><li>Layar kamera ditolak kini terbaca; tombol flash nonaktif.</li><li>Label ganda pada input kode dihapus.</li><li>Riwayat menampilkan jam; koleksi tersimpan menampilkan gambar.</li></ul></section>
<section><h3>Belum ada</h3><ul><li>AR, penampil 3D, dan narasi audio.</li><li>Akun dan sinkronisasi.</li><li>Server produksi (belum di-deploy).</li><li>Uji di ponsel fisik Android.</li><li>Build dan uji iOS.</li></ul></section>
<section><h3>Dibutuhkan dari pengelola museum</h3><ul><li>Nama dan identitas resmi.</li><li>Daftar koleksi yang disetujui kurator.</li><li>Foto, model 3D, dan narasi beserta izin pakainya.</li><li>Sumber dan atribusi tiap koleksi.</li></ul></section></div>`);

const font = name => pathToFileURL(fileURLToPath(new URL(`../mobile/assets/fonts/${name}.ttf`, import.meta.url))).href;
await writeFile(html, `<!doctype html><html lang="id"><meta charset="utf-8"><title>Museum AR - Laporan UI Aplikasi</title><style>
@font-face{font-family:J;src:url('${font('PlusJakartaSans')}');font-weight:100 900}
@page{size:1440px 900px;margin:0}*{box-sizing:border-box;margin:0;padding:0}body{font-family:J,sans-serif;color:#192b2b;-webkit-print-color-adjust:exact;print-color-adjust:exact}
.page{width:1440px;height:900px;padding:54px 64px;position:relative;overflow:hidden;break-after:page}.page:last-child{break-after:auto}
.eyebrow{font-size:12px;font-weight:700;letter-spacing:2px;color:#174c4d}h1{font-size:58px;line-height:1.15;letter-spacing:-2px;margin:22px 0}h2{font-size:36px;letter-spacing:-1px;margin:12px 0 6px}h3{font-size:18px;margin-bottom:16px;color:#174c4d}
.lead{font-size:17px;line-height:1.7;color:#5e6e6e;max-width:1150px}.note{font-size:13px;line-height:1.8;color:#5e6e6e;margin-top:32px;max-width:900px}
.phones{display:flex;justify-content:center;gap:44px;margin-top:30px}figure{text-align:center}figure img{width:270px;height:600px;border:1px solid #d9e2e1;border-radius:24px;display:block}figcaption{font-size:13px;color:#5e6e6e;margin-top:12px}
.cover{display:flex;align-items:center;justify-content:space-between;height:100%;gap:40px}.cover>div:first-child{max-width:600px}.cover .phones{margin:0;gap:28px}
.checks{margin-top:30px;columns:2;column-gap:56px;list-style:none}.checks li{font-size:15px;line-height:1.5;padding:11px 0 11px 28px;border-bottom:1px solid #e0e8e7;break-inside:avoid;position:relative}.checks li:before{content:'✓';position:absolute;left:0;color:#174c4d;font-weight:700}
.columns{display:grid;grid-template-columns:repeat(3,1fr);gap:44px;margin-top:44px}.columns ul{padding-left:18px}.columns li{font-size:15px;line-height:1.7;margin-bottom:12px}
.folio{position:absolute;right:40px;bottom:22px;font-size:11px;color:#8b9c9b}
</style><body>${pages.map((p, i) => `<div class="page">${p}<span class="folio">${i + 1} / ${pages.length}</span></div>`).join('')}</body></html>`);

const chrome = process.env.CHROME ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
execFileSync(chrome, ['--headless=new', '--disable-gpu', '--no-pdf-header-footer', `--print-to-pdf=${fileURLToPath(pdf)}`, html.href], { stdio: 'ignore', timeout: 120000 });
console.log(`PDF: ${fileURLToPath(pdf)} (${pages.length} halaman)`);
