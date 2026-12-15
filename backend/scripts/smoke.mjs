import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { setTimeout as delay } from 'node:timers/promises';

let checks = 0;
async function server(demo, port, run) {
  const child = spawn(process.execPath, ['node_modules/next/dist/bin/next', 'start', '--hostname', '127.0.0.1', '--port', String(port)], {
    cwd: process.cwd(), env: { ...process.env, DEMO_MODE: String(demo), SUPABASE_URL: '', SUPABASE_PUBLISHABLE_KEY: '' },
    stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true,
  });
  const closed = once(child, 'close');
  let output = '';
  child.stdout.on('data', chunk => { output += chunk; });
  child.stderr.on('data', chunk => { output += chunk; });
  const base = `http://127.0.0.1:${port}`;
  try {
    let ready = false;
    for (let i = 0; i < 100; i++) {
      if (child.exitCode !== null) throw new Error(output);
      try { ready = (await fetch(`${base}/api/v1/health`)).ok; } catch { /* Server starting. */ }
      if (ready) break;
      await delay(200);
    }
    assert(ready, 'Server did not start');
    await run(async (path, expected = 200, options) => {
      const response = await fetch(base + path, options);
      assert.equal(response.status, expected, path); checks++;
      return response;
    });
  } finally {
    child.kill();
    await closed;
  }
}

await server(true, 3111, async get => {
  assert.match(await (await get('/')).text(), /Museum AR/);
  const health = await (await get('/api/v1/health')).json();
  assert.equal(health.data.status, 'ok');
  const museum = await get('/api/v1/museum');
  assert.equal((await museum.json()).data.app_display_name, 'Museum AR');
  await get('/api/v1/museum', 304, { headers: { 'If-None-Match': museum.headers.get('etag') } });
  assert.equal((await (await get('/api/v1/categories')).json()).data.length, 4);
  const list = await (await get('/api/v1/collections')).json();
  assert.equal(list.data.length, 10); assert.equal(list.meta.demo, true);
  for (const item of list.data) {
    const detail = await (await get(`/api/v1/collections/${item.id}`)).json();
    const scan = await (await get(`/api/v1/scan/${item.code.toLowerCase()}`)).json();
    assert.deepEqual(scan.data, detail.data);
  }
  const missing = await get('/api/v1/scan/MUSEUM-999', 404);
  assert.equal(missing.headers.get('cache-control'), 'no-store');
  assert.equal((await missing.json()).error.code, 'COLLECTION_NOT_FOUND');
  await get('/api/v1/scan/https%3A%2F%2Fexample.com', 400);
  await get('/api/v1/collections/bad-id', 400);
  await get('/api/v1/unknown', 404);
  await get('/api/v1/collections', 405, { method: 'POST' });
});
await server(false, 3112, async get => {
  await get('/api/v1/health');
  const response = await get('/api/v1/collections', 503);
  assert.equal(response.headers.get('cache-control'), 'no-store');
  assert.equal((await response.json()).error.code, 'SERVICE_UNAVAILABLE');
});
console.log(`Production HTTP smoke passed: ${checks} requests; demo and missing-config modes.`);
