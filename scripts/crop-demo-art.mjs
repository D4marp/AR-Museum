// Crops the AI concept still life (output/pdf/assets) into bundled demo illustrations.
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
const require = createRequire(new URL('../backend/package.json', import.meta.url));
const sharp = require('sharp');
const source = fileURLToPath(new URL('../output/pdf/assets/collection-concept.png', import.meta.url));
const out = name => fileURLToPath(new URL(`../mobile/assets/demo/img/${name}.jpg`, import.meta.url));
for (const [name, left, top, width, height, size] of [
  ['hero', 0, 120, 1536, 880, 1200],
  ['vessel', 100, 190, 415, 390, 600],
]) {
  await sharp(source).extract({ left, top, width, height }).resize({ width: size }).jpeg({ quality: 84 }).toFile(out(name));
}
// The cloth shares the frame with the vase and canoe, so it is cut out as a silhouette instead of a rectangle.
async function cutOutCloth(target) {
  const [L, T, W, H] = [10, 545, 760, 470];
  const { data, info } = await sharp(source).extract({ left: L, top: T, width: W, height: H }).removeAlpha().raw().toBuffer({ resolveWithObject: true });
  const { width: w, height: h } = info; const n = w * h;
  const px = i => [data[i * 3], data[i * 3 + 1], data[i * 3 + 2]];
  const teal = i => { const [r, g, b] = px(i); return b - r > 18 && g - r > 12; };
  const warm = i => { const [r, g, b] = px(i); return r - b > 22 && r > g + 4 && g >= b; };
  function components(test) {
    const label = new Int32Array(n).fill(-1); const sizes = []; const touches = [];
    for (let s = 0; s < n; s++) {
      if (label[s] >= 0 || !test(s)) continue;
      const id = sizes.length; let size = 0, edge = false; const stack = [s]; label[s] = id;
      while (stack.length) {
        const i = stack.pop(); size++; const x = i % w, y = (i - x) / w;
        if (y === 0 || x === w - 1) edge = true;
        for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
          const nx = x + dx, ny = y + dy;
          if (nx >= 0 && ny >= 0 && nx < w && ny < h && label[ny * w + nx] < 0 && test(ny * w + nx)) { label[ny * w + nx] = id; stack.push(ny * w + nx); }
        }
      }
      sizes.push(size); touches.push(edge);
    }
    return { label, sizes, touches };
  }
  // Cloth = teal weave plus cream bands, excluding warm regions that run off the top/right edge (the canoe).
  const warmParts = components(warm);
  const cloth = new Uint8Array(n);
  for (let i = 0; i < n; i++) if (teal(i) || (warm(i) && !warmParts.touches[warmParts.label[i]])) cloth[i] = 1;
  // Close small gaps (stitching, thin highlights), then keep only the biggest piece.
  const asImage = (a, v = 255) => sharp(Buffer.from(a.map(x => x ? v : 0)), { raw: { width: w, height: h, channels: 1 } });
  const grow = async (a, r) => new Uint8Array(await (await asImage(a).blur(r).threshold(12).extractChannel(0).raw().toBuffer()));
  const closed = await (async () => { const d = await grow(cloth, 5); const inv = d.map(v => v ? 0 : 1); const e = await grow(inv, 5); return e.map(v => v ? 0 : 1); })();
  const big = components(i => closed[i] === 1);
  const main = big.sizes.indexOf(Math.max(...big.sizes));
  const silhouette = new Uint8Array(n); for (let i = 0; i < n; i++) silhouette[i] = big.label[i] === main ? 1 : 0;
  // Fill interior holes: background reachable from the border stays background.
  const bg = components(i => !silhouette[i]);
  for (let i = 0; i < n; i++) if (!silhouette[i] && !bg.touches[bg.label[i]] && (i % w) !== 0 && (i % w) !== w - 1) silhouette[i] = 1;
  const alpha = await sharp(Buffer.from(silhouette.map(v => v ? 255 : 0)), { raw: { width: w, height: h, channels: 1 } }).blur(1.6).extractChannel(0).raw().toBuffer();
  const out = Buffer.alloc(n * 3);
  for (let i = 0; i < n; i++) { const a = alpha[i] / 255; const bgc = [244, 247, 247];
    for (let c = 0; c < 3; c++) out[i * 3 + c] = Math.round(data[i * 3 + c] * a + bgc[c] * (1 - a)); }
  const pad = { top: 110, bottom: 110, left: 70, right: 70 };
  await sharp(out, { raw: { width: w, height: h, channels: 3 } }).extend({ ...pad, background: '#f4f7f7' }).resize({ width: 900 }).jpeg({ quality: 86 }).toFile(target);
}
await cutOutCloth(out('textile'));

// The canoe uses the isolated cutout so no neighbouring object enters the frame.
const cutout = fileURLToPath(new URL('../output/pdf/assets/boat-concept.png', import.meta.url));
const canoe = await sharp(await sharp(cutout).trim({ threshold: 40 }).toBuffer()).resize({ width: 800 }).toBuffer();
await sharp({ create: { width: 900, height: 720, channels: 3, background: '#f4f7f7' } }).composite([{ input: canoe }]).jpeg({ quality: 86 }).toFile(out('boat'));
