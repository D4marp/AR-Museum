// Proves a real camera decode: the virtual scene shows a MUSEUM-002 QR poster.
import { readFileSync, writeFileSync } from 'node:fs';
import { run, adb, nodes, wait } from './android-ui.mjs';
const app = 'org.museumguide.museum_ar';
const shell = c => adb('shell', c).toString();
const see = (label, timeout = 60000) => {
  const end = Date.now() + timeout;
  for (;;) {
    const hit = nodes().find(n => n.label === label) ?? nodes().find(n => n.label.includes(label));
    if (hit) return hit;
    if (Date.now() > end) throw new Error(`Tidak terlihat: ${label}\n${run('list')}`);
    wait(1000);
  }
};
const tap = label => { const n = see(label); shell(`input tap ${n.x} ${n.y}`); wait(1500); };
shell(`pm clear ${app}`); shell(`pm grant ${app} android.permission.CAMERA`); shell(`am start -W -n ${app}/.MainActivity`);
tap('Lewati'); see('Warisan yang hidup');
tap('Pindai'); see('Miniatur Jukung'); see('Koleksi'); run('shot', '20-hasil-pindai');
run('back'); tap('Tersimpan'); tap('Riwayat'); see('Miniatur Jukung'); run('shot', '23-riwayat-pindai-kamera');
const file = new URL('../artifacts/android/v2/report.json', import.meta.url);
const report = JSON.parse(readFileSync(file, 'utf8'));
report.qrDecodedByCamera = true;
report.checks.push('QR dibaca kamera virtual emulator, membuka koleksi yang benar, dan tercatat di riwayat');
writeFileSync(file, JSON.stringify(report, null, 2) + '\n');
console.log('LULUS  QR kamera');
