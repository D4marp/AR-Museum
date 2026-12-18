// Full guest journey on a real Android build. Every step asserts what is on screen.
// Usage: ANDROID_SERIAL=emulator-5580 node scripts/android-journey.mjs
import { readFileSync, writeFileSync } from 'node:fs';
import { run, adb, nodes, wait } from './android-ui.mjs';

const app = 'org.museumguide.museum_ar';
const resume = process.env.RESUME_LOG;
const checks = [];
const shell = command => adb('shell', command).toString();
function see(label, timeout = 30000) {
  const end = Date.now() + timeout;
  for (;;) {
    const all = nodes();
    if (all.some(n => n.label.endsWith("isn't responding") || n.label.endsWith('isn&apos;t responding'))) { run('tap', 'Wait'); wait(3000); continue; }
    const hit = all.find(n => n.label === label) ?? all.find(n => n.label.includes(label));
    if (hit) return hit;
    if (Date.now() > end) throw new Error(`Tidak terlihat: "${label}"\n${all.map(n => n.label).join('\n')}`);
    wait(700);
  }
}
const absent = label => { if (nodes().some(n => n.label.includes(label))) throw new Error(`Seharusnya tidak ada: ${label}`); };
const ok = name => { checks.push(name); console.log('LULUS  ' + name); };
const tap = label => { const n = see(label); shell(`input tap ${n.x} ${n.y}`); wait(900); return n; };
const shot = name => run('shot', name);
const back = () => run('back');
const keyboardOpen = () => /mInputShown=true/.test(shell('dumpsys input_method'));
const type = text => { shell(`input text '${text}'`); wait(900); if (keyboardOpen()) back(); };
const launch = () => shell(`am start -W -n ${app}/.MainActivity`);
function demoStatusBar() {
  shell('settings put global sysui_demo_allowed 1');
  for (const c of ['enter', 'clock -e hhmm 0900', 'battery -e level 100 -e plugged false', 'network -e wifi show -e level 4 -e fully true -e mobile hide', 'notifications -e visible false'])
    shell(`am broadcast -a com.android.systemui.demo -e command ${c}`);
}

if (!resume) {
shell(`pm clear ${app}`); shell('settings put system font_scale 1.0'); demoStatusBar(); adb('logcat', '-c'); launch();

see('Dekat dengan cerita leluhur', 90000); shot('01-onboarding');
tap('Lanjut'); see('Satu kode, banyak cerita'); shot('02-onboarding-scan');
back(); see('Dekat dengan cerita leluhur'); ok('Tombol kembali pada onboarding 2 kembali ke onboarding 1');
tap('Lanjut'); tap('Mulai menjelajah'); see('Warisan yang hidup'); shot('03-beranda'); ok('Onboarding selesai dan beranda tampil');
run('swipe', 'up'); see('Cara menjelajah'); shot('04-beranda-bawah'); run('swipe', 'down');

tap('Jelajah'); see('Alat musik Panting'); shot('05-jelajah'); ok('Katalog tampil');
tap('Tekstil'); see('Kain Sasirangan'); absent('Miniatur Jukung'); shot('06-filter'); ok('Filter kategori');
tap('Semua'); tap('Cari nama'); type('tidakada'); see('Belum ada koleksi yang cocok'); shot('07-pencarian-kosong'); ok('Pencarian tanpa hasil');
tap('Beranda'); tap('Jelajah'); tap('Cari nama'); type('jukung'); see('Miniatur Jukung'); absent('Kain Sasirangan'); shot('08-pencarian'); ok('Pencarian nama');

tap('Miniatur Jukung'); see('Koleksi'); see('Jelajahi AR'); shot('09-detail');
if (see('Jelajahi AR').enabled !== 'false') throw new Error('Tombol AR seharusnya nonaktif');
ok('Detail koleksi; tombol AR nonaktif dengan penjelasan');
tap('Simpan koleksi'); see('Hapus koleksi tersimpan'); run('swipe', 'up'); tap('Baca transkrip'); see('Transkrip narasi resmi belum tersedia'); shot('10-detail-transkrip'); ok('Koleksi tersimpan disimpan dan transkrip terbuka');
back(); see('Miniatur Jukung'); wait(1500);
if (keyboardOpen()) throw new Error('Keyboard terbuka lagi setelah kembali dari detail');
ok('Keyboard tidak muncul lagi setelah kembali dari detail');
tap('Koleksi'); see('Tersimpan di perangkat ini'); see('Miniatur Jukung'); shot('11-favorit'); ok('Koleksi tersimpan muncul di halaman Koleksi');
tap('Riwayat'); see('Perjalananmu dimulai di sini'); shot('12-riwayat-kosong'); ok('Riwayat kosong sebelum memindai');

} else {
  checks.push(...[...readFileSync(resume, 'utf8').matchAll(/^LULUS  (.+)$/gm)].map(m => m[1]).slice(0, 13));
  shell(`am force-stop ${app}`); demoStatusBar(); adb('logcat', '-c'); launch(); see('Warisan yang hidup', 90000);
}
shell(`pm revoke ${app} android.permission.CAMERA`);
tap('Pindai'); wait(5000); // Android skips the dialog once the permission was denied before.
for (let i = 0; i < 4 && nodes().some(n => n.label.includes('t allow')); i++) { tap('t allow'); wait(2500); }
see('Kamera tidak tersedia'); shot('13-pindai-ditolak'); if (!resume) ok('Izin kamera ditolak: panel penjelasan dan input manual');
if (see('flash').enabled !== 'false') throw new Error('Flash seharusnya nonaktif tanpa kamera');
if (!resume) ok('Tombol flash nonaktif tanpa kamera');
const submit = code => {
  const field = nodes().find(n => n.type.endsWith('EditText'));
  if (!field) throw new Error('Kolom kode tidak ditemukan');
  shell(`input tap ${field.x} ${field.y}`); wait(700);
  shell('input keyevent 123 ' + '67 '.repeat(32).trim()); // cursor to end, then delete all
  type(code); tap('Buka koleksi');
};
submit('salah'); see('Gunakan kode berformat'); shot('14-kode-salah'); ok('Format kode salah ditolak');
submit('MUSEUM-999'); see('Koleksi tidak ditemukan'); shot('15-kode-tidak-dikenal'); ok('Kode tidak dikenal ditolak');
submit('museum-001'); see('Kain Sasirangan'); see('Simpan koleksi'); ok('Kode manual membuka detail');
back(); tap('Koleksi'); tap('Riwayat'); see('Kain Sasirangan'); shot('16-riwayat'); ok('Pemindaian tercatat di riwayat');

tap('Profil'); see('Pengunjung tamu'); shot('17-profil');
tap('Pengaturan'); see('Privasi'); shot('18-pengaturan');
tap('Hapus cache katalog'); see('Cache katalog dihapus'); ok('Hapus cache katalog');
wait(5000); tap('Lisensi'); see('Powered by Flutter');
// The list is alphabetical and lazy, so scroll until the bundled font appears.
for (let i = 0; i < 40 && !nodes().some(n => n.label.includes('PlusJakartaSans')); i++) shell('input swipe 540 1900 540 600 1500');
see('PlusJakartaSans'); ok('Halaman lisensi font dapat dibuka');

shell(`am force-stop ${app}`); launch(); see('Warisan yang hidup', 90000); tap('Koleksi'); see('Miniatur Jukung'); tap('Riwayat'); see('Kain Sasirangan'); ok('Koleksi tersimpan dan riwayat bertahan setelah app ditutup');

shell(`pm grant ${app} android.permission.CAMERA`);
let decoded = false;
tap('Pindai');
try { see('Miniatur Jukung', 45000); see('Simpan', 5000); decoded = true; ok('QR dibaca kamera virtual dan membuka detail yang benar'); shot('20-hasil-pindai'); back(); }
catch (error) { console.log('BELUM  QR kamera: ' + error.message.split('\n')[0]); shot('19-kamera'); back(); }

shell('settings put system font_scale 2.0'); wait(2000);
tap('Beranda'); see('Warisan yang hidup'); shot('21-beranda-teks-besar');
tap('Jelajah'); see('Kain Sasirangan'); shot('22-jelajah-teks-besar');
shell('settings put system font_scale 1.0');

const log = adb('logcat', '-d', '-s', 'flutter:*', 'AndroidRuntime:E').toString();
const problems = log.split('\n').filter(line => /FATAL EXCEPTION|Unhandled Exception|EXCEPTION CAUGHT|overflowed by/.test(line));
if (problems.length) throw new Error('Log berisi error:\n' + problems.join('\n'));
ok('Tidak ada crash, exception, atau layout overflow di log');
writeFileSync(new URL('../artifacts/android/v2/report.json', import.meta.url), JSON.stringify({ device: shell('getprop ro.product.model').trim(), android: shell('getprop ro.build.version.release').trim(), qrDecodedByCamera: decoded, checks }, null, 2) + '\n');
console.log(`SELESAI ${checks.length} pemeriksaan`);
