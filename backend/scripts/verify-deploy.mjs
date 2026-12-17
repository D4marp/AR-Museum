// Read-only check of a running deployment: npm run verify:deploy -- https://name.vercel.app
import assert from 'node:assert/strict';
import { mkdir, writeFile } from 'node:fs/promises';

const base = process.argv[2]?.replace(/\/+$/, '').replace(/\/api\/v1$/, '');
if (!base || !/^https?:\/\//.test(base)) {
  console.error('Usage: npm run verify:deploy -- https://YOUR-SERVICE.vercel.app');
  process.exit(1);
}
let checks = 0;
const requireSupabase = process.argv.includes('--require-supabase');
const nonce = Date.now();
async function get(path, expected = 200, headers) {
  const target = base + path + (requireSupabase ? `${path.includes('?') ? '&' : '?'}verification=${nonce}` : '');
  const response = await fetch(target, { headers, redirect: 'manual', signal: AbortSignal.timeout(20000) });
  assert.equal(response.status, expected, `${path}: HTTP ${response.status}, expected ${expected}`);
  checks++;
  return response;
}
try {
  await get('/');
  assert.equal((await (await get('/api/v1/health')).json()).data.status, 'ok');
  const museum = await get('/api/v1/museum');
  const settings = await museum.json();
  if (requireSupabase) assert.equal(settings.meta.demo, false, 'Deployment still uses fixtures instead of Supabase');
  assert(settings.data.app_display_name, 'museum settings are empty');
  await get('/api/v1/museum', 304, { 'If-None-Match': museum.headers.get('etag') });
  await get('/api/v1/categories');
  const { data: items } = await (await get('/api/v1/collections')).json();
  assert(Array.isArray(items));
  if (requireSupabase) assert.equal(items.length, 10, 'Expected ten active museum demo records');
  if (items.length) {
    for (const item of requireSupabase ? items : items.slice(0,1)) {
      const detail = await (await get(`/api/v1/collections/${item.id}`)).json();
      const scan = await (await get(`/api/v1/scan/${item.code.toLowerCase()}`)).json();
      assert.equal(detail.data.code, item.code);
      assert.deepEqual(scan.data, detail.data);
      if (requireSupabase) assert.equal(detail.meta.demo, false);
    }
  }
  await get('/api/v1/scan/MUSEUM-999', items.some(i => i.code === 'MUSEUM-999') ? 200 : 404);
  await get('/api/v1/scan/not-a-code', 400);
  console.log(`OK: ${checks} checks passed. Mode: ${settings.meta.demo ? 'DEMO' : 'Supabase'}. Collections: ${items.length}.`);
  if (!items.length) console.log('Note: no active collections, so the app will show an empty catalogue.');
  if (requireSupabase) {
    const directory = new URL('../../artifacts/supabase/',import.meta.url);
    await mkdir(directory,{recursive:true});
    await writeFile(new URL('vercel-live-smoke.json',directory),JSON.stringify({status:'passed',url:base,mode:'supabase',checks,collections:items.length},null,2)+'\n');
  }
} catch (error) {
  console.error(`FAILED after ${checks} checks: ${error.message}`);
  console.error('401/302 means Vercel Deployment Protection is on for this URL; use the production domain. 503 means check the environment variables and Vercel logs.');
  process.exitCode = 1;
}
