// Explicit integration test against the museum demo project. Never logs tokens/passwords.
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { mkdir, writeFile } from 'node:fs/promises';
try { process.loadEnvFile(new URL('../.env.local', import.meta.url)); } catch (error) {
  if (error.code !== 'ENOENT') throw error;
}
const projectRef = 'fmweltsnkptidqntpcan';
const url = (process.env.SUPABASE_URL ?? '').replace(/\/$/, '');
const key = process.env.SUPABASE_PUBLISHABLE_KEY ?? '';
assert.equal(url, `https://${projectRef}.supabase.co`, 'Integration test must target the museum demo project');
assert(key.startsWith('sb_publishable_'), 'Use the public publishable key; never a secret/service-role key');
const checks = [];
const started = Date.now();
async function request(name, path, expected, { method = 'GET', token, body, headers = {} } = {}) {
  const response = await fetch(url + path, {
    method, headers: { apikey: key, 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}), ...headers },
    ...(body ? { body: JSON.stringify(body) } : {}), signal: AbortSignal.timeout(20000),
  });
  const data = await response.json().catch(() => null);
  if (![].concat(expected).includes(response.status)) {
    throw Error(`${name}: expected HTTP ${expected}, got ${response.status} (${data?.error_code ?? data?.code ?? 'unknown'})`);
  }
  checks.push({ name, status: response.status });
  return data;
}
let current;
try {
  const list = await request('Public catalogue', '/rest/v1/collections?select=id,code,is_demo,is_active&order=sort_order', 200);
  assert.equal(list.length, 10, 'Exactly ten demo collections expected');
  assert(list.every(row => row.is_active && row.is_demo), 'All fixtures must be explicitly demo');
  assert.equal((await request('Categories', '/rest/v1/categories?select=id', 200)).length, 4);
  assert.equal((await request('Museum settings', '/rest/v1/museum_settings?select=id', 200)).length, 1);
  await request('Anonymous cannot read profiles', '/rest/v1/profiles?select=id', [401,403]);
  await request('Invalid password rejected', '/auth/v1/token?grant_type=password', 400, { method:'POST', body:{ email:'demo@museum-ar.test', password:'deliberately-invalid-password' } });
  current = await request('Real demo login', '/auth/v1/token?grant_type=password', 200, { method:'POST', body:{ email:'demo@museum-ar.test', password:process.env.MUSEUM_TEST_PASSWORD ?? 'Demo-Museum-2026' } });
  assert(typeof current.access_token === 'string' && typeof current.refresh_token === 'string', 'Session tokens missing');
  const user = await request('Authenticated identity', '/auth/v1/user', 200, { token:current.access_token });
  assert.equal(user.id, current.user.id, 'Verified identity mismatch');
  const profile = await request('Own profile trigger', '/rest/v1/profiles?select=id,display_name', 200, { token:current.access_token });
  assert.equal(profile.length, 1); assert.equal(profile[0].id, user.id);
  await request('Own favorites readable', '/rest/v1/favorites?select=collection_id', 200, { token:current.access_token });
  await request('Own history readable', '/rest/v1/visit_histories?select=id&limit=1', 200, { token:current.access_token });
  const denied = await request('Spoofed favorite owner rejected by RLS', '/rest/v1/favorites', 403, { method:'POST', token:current.access_token, body:{ user_id:randomUUID(), collection_id:list[0].id } });
  assert.equal(denied.code, '42501', 'Must reject ownership at RLS boundary');
  await request('Guest cannot call internal trigger helper', '/rest/v1/rpc/create_profile', [401,403,404], { method:'POST',body:{} });
  await request('User cannot call internal trigger helper', '/rest/v1/rpc/create_profile', [401,403,404], { method:'POST',token:current.access_token,body:{} });
  current = await request('Refresh session against Supabase', '/auth/v1/token?grant_type=refresh_token', 200, { method:'POST',body:{refresh_token:current.refresh_token} });
  const refreshedToken = current.refresh_token;
  await request('Logout this test session only', '/auth/v1/logout?scope=local', [200,204], { method:'POST',token:current.access_token });
  current = null;
  await request('Logged-out refresh token rejected', '/auth/v1/token?grant_type=refresh_token', [400,401], { method:'POST',body:{refresh_token:refreshedToken} });
  const result = { status:'passed',project_ref:projectRef,checks,elapsed_ms:Date.now()-started,notes:'Uses the explicit shared demo account. No successful favorite/history writes. Tokens are never persisted.' };
  const directory = new URL('../../artifacts/supabase/',import.meta.url);
  await mkdir(directory,{recursive:true});
  await writeFile(new URL('live-smoke.json',directory),JSON.stringify(result,null,2)+'\n');
  console.log(`Supabase live smoke passed: ${checks.length} HTTP checks, real login/refresh/logout and RLS verified.`);
} finally {
  if (current?.access_token) {
    await fetch(`${url}/auth/v1/logout?scope=local`, { method:'POST', headers:{ apikey:key,Authorization:`Bearer ${current.access_token}` },signal:AbortSignal.timeout(10000) }).catch(()=>{});
  }
}
