// Crops the AI concept still life (output/pdf/assets) into bundled demo illustrations.
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
const require = createRequire(new URL('../backend/package.json', import.meta.url));
const sharp = require('sharp');
const source = fileURLToPath(new URL('../output/pdf/assets/collection-concept.png', import.meta.url));
const out = name => fileURLToPath(new URL(`../mobile/assets/demo/img/${name}.jpg`, import.meta.url));
for (const [name, left, top, width, height, size] of [
  ['hero', 0, 120, 1536, 880, 1200],
  ['textile', 10, 420, 750, 565, 800],
  ['vessel', 100, 190, 415, 390, 600],
]) {
  await sharp(source).extract({ left, top, width, height }).resize({ width: size }).jpeg({ quality: 84 }).toFile(out(name));
}
// The canoe uses the isolated cutout so no neighbouring object enters the frame.
const cutout = fileURLToPath(new URL('../output/pdf/assets/boat-concept.png', import.meta.url));
const canoe = await sharp(await sharp(cutout).trim({ threshold: 40 }).toBuffer()).resize({ width: 800 }).toBuffer();
await sharp({ create: { width: 900, height: 720, channels: 3, background: '#f4f7f7' } }).composite([{ input: canoe }]).jpeg({ quality: 86 }).toFile(out('boat'));
