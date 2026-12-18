import { readFile, readdir, writeFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
const require = createRequire(new URL('../backend/package.json', import.meta.url));
const sharp = require('sharp');
const directory = new URL('../artifacts/ui/', import.meta.url);
const files = (await readdir(directory)).filter(name => /^\d\d-.*\.png$/.test(name)).sort();
const titles = {
  '01-onboarding': 'Onboarding', '02-onboarding-scan': 'Panduan pemindaian',
  '03-beranda': 'Beranda', '04-jelajah': 'Jelajah katalog',
  '05-pencarian-kosong': 'Pencarian kosong', '06-pencarian': 'Pencarian koleksi',
  '07-detail': 'Detail koleksi', '08-favorit': 'Koleksi tersimpan lokal',
  '09-riwayat-kosong': 'Riwayat kosong', '10-pindai-izin-ditolak': 'Pindai · izin ditolak (simulasi)',
  '11-kode-tidak-dikenal': 'Kode tidak dikenal', '12-riwayat': 'Riwayat pemindaian',
  '13-profil': 'Profil tamu', '14-pengaturan': 'Pengaturan dan privasi',
  '15-favorit-kosong': 'Koleksi tersimpan kosong', '16-jelajah-teks-besar': 'Jelajah · teks 200%',
};
const panels = ['03-beranda','04-jelajah','07-detail','08-favorit','10-pindai-izin-ditolak','13-profil'];
const width = 300, height = Math.round(844 * width / 390), margin = 24, header = 126, label = 42;
const canvasWidth = 3 * width + 4 * margin, canvasHeight = header + 2 * (height + label + margin) + margin;
const layers = [];
const svg = (text, w, h, size = 16) => Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}"><text x="0" y="${size + 4}" fill="#174C4D" font-family="Arial,sans-serif" font-size="${size}">${text}</text></svg>`);
layers.push({ input: svg('MUSEUM AR / UI LOKAL', 900, 44, 30), left: margin, top: 20 });
layers.push({ input: svg('Render Flutter asli · data demo · kamera disimulasikan ditolak', 950, 30, 16), left: margin, top: 68 });
for (const [i, name] of panels.entries()) {
  const left = margin + (i % 3) * (width + margin), top = header + Math.floor(i / 3) * (height + label + margin);
  layers.push({ input: svg(titles[name], width, label, 15), left, top });
  layers.push({ input: await sharp(await readFile(new URL(name + '.png', directory))).resize(width, height).png().toBuffer(), left, top: top + label });
}
await sharp({ create: { width: canvasWidth, height: canvasHeight, channels: 4, background: '#eee8dc' } }).composite(layers).png().toFile(fileURLToPath(new URL('preview-ui.png', directory)));
const gallery = `<!doctype html><html lang="id"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Museum AR · UI lokal</title><style>body{margin:0;background:#f7f3ea;color:#25231f;font:16px/1.6 system-ui}header,main{max-width:1440px;margin:auto;padding:32px}h1{font-family:Georgia,serif;color:#174c4d}main{display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:32px;padding-top:0}figure{margin:0}img{width:100%;height:auto;border:1px solid #ded5c5;border-radius:12px}figcaption{font-weight:600;margin-bottom:12px}small{display:block;color:#625b50}a{color:#174c4d}</style><header><h1>Museum AR — UI lokal</h1><p>Screenshot dari UI Flutter yang dirender pada viewport 390 × 844, PNG 780 × 1688. Ini bukan mockup atau hasil generasi gambar.</p><p>Data dan ilustrasi merupakan demo. Kamera pada skenario scanner disimulasikan ditolak; screenshot tidak membuktikan pengenalan QR pada perangkat fisik. AR, 3D, audio dan akun belum diimplementasikan.</p><a href="preview-ui.png">Lihat ringkasan enam layar</a></header><main>${files.map(file => `<figure><figcaption>${titles[file.replace('.png','')] ?? file}</figcaption><a href="${file}"><img loading="lazy" src="${file}" alt="${titles[file.replace('.png','')] ?? file}"></a><small>${file}</small></figure>`).join('')}</main></html>`;
await writeFile(new URL('index.html', directory), gallery);
await writeFile(new URL('manifest.json', directory), JSON.stringify({ source: 'Flutter widget renderer', viewport: [390, 844], pixelRatio: 2, data: 'demo', camera: 'permission denied stub', screenshots: files }, null, 2));
console.log(`UI gallery generated: ${files.length} screenshots, index.html, preview-ui.png.`);
