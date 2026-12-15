// Small adb driver: node scripts/android-ui.mjs <command> [argument]
//   list | tap <label> | has <label> | shot <name> | type <text> | back | swipe up|down
import { execFileSync } from 'node:child_process';
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
const sdk = process.env.ANDROID_HOME ?? `${process.env.LOCALAPPDATA}/Android/Sdk`;
const adb = (...args) => execFileSync(`${sdk}/platform-tools/adb.exe`, ['-s', process.env.ANDROID_SERIAL ?? 'emulator-5554', ...args], { maxBuffer: 32e6, stdio: ['ignore', 'pipe', 'ignore'], timeout: 180000 });
const wait = ms => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
function nodes() {
  adb('shell', 'uiautomator dump /data/local/tmp/ui.xml');
  const xml = adb('shell', 'cat /data/local/tmp/ui.xml').toString();
  return [...xml.matchAll(/<node [^>]*>/g)].map(([tag]) => {
    const get = key => (tag.match(new RegExp(` ${key}="([^"]*)"`))?.[1] ?? '').replaceAll('&#10;', ' | ').replaceAll('&amp;', '&');
    const [x1, y1, x2, y2] = get('bounds').match(/\d+/g).map(Number);
    return { label: get('content-desc') || get('text') || get('hint'), enabled: get('enabled'), type: get('class'), x: (x1 + x2) >> 1, y: (y1 + y2) >> 1 };
  }).filter(n => n.label || n.type.endsWith('EditText'));
}
const find = label => { const all = nodes(); return all.find(n => n.label === label) ?? all.find(n => n.label.includes(label)); };
export { adb, nodes, wait };
export function run(command, arg) {
  if (command === 'list') return nodes().map(n => `${n.label}${n.enabled === 'false' ? ' [nonaktif]' : ''}`).join('\n');
  if (command === 'tap' || command === 'has') {
    const node = find(arg);
    if (!node) throw new Error(`Label tidak ditemukan: ${arg}\n${run('list')}`);
    if (command === 'tap') { adb('shell', `input tap ${node.x} ${node.y}`); wait(1200); }
    return `ok ${command} ${arg}`;
  }
  if (command === 'shot') {
    wait(600);
    writeFileSync(new URL(`../artifacts/android/v2/${arg}.png`, import.meta.url), adb('exec-out', 'screencap -p 2>/dev/null'));
    return `shot ${arg}`;
  }
  if (command === 'type') { adb('shell', `input text '${arg.replaceAll("'", '')}'`); wait(800); return 'typed'; }
  if (command === 'back') { adb('shell', 'input keyevent 4'); wait(1000); return 'back'; }
  if (command === 'swipe') { adb('shell', arg === 'down' ? 'input swipe 540 700 540 1900 300' : 'input swipe 540 1900 540 700 300'); wait(1000); return 'swipe'; }
  throw new Error(`Perintah tidak dikenal: ${command}`);
}
if (process.argv[1] === fileURLToPath(import.meta.url)) console.log(run(process.argv[2], process.argv[3]));
