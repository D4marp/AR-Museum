// Export public client configuration only. Server secrets must never enter Flutter.
import { mkdir, writeFile } from 'node:fs/promises';
import assert from 'node:assert/strict';
try { process.loadEnvFile(new URL('../.env.local', import.meta.url)); } catch (error) {
  if (error.code !== 'ENOENT') throw error;
}
const SUPABASE_URL = process.env.SUPABASE_URL;
const SUPABASE_PUBLISHABLE_KEY = process.env.SUPABASE_PUBLISHABLE_KEY;
assert.equal(SUPABASE_URL,'https://fmweltsnkptidqntpcan.supabase.co','Wrong museum project');
assert(SUPABASE_PUBLISHABLE_KEY?.startsWith('sb_publishable_'),'A public publishable key is required');
const API_BASE_URL = process.env.MUSEUM_API_BASE_URL ?? 'https://ar-museum-zeta.vercel.app/api/v1';
assert.equal(new URL(API_BASE_URL).protocol,'https:');
const directory = new URL('../../mobile/config/',import.meta.url);
await mkdir(directory,{recursive:true});
await writeFile(new URL('supabase.local.json',directory),JSON.stringify({ API_BASE_URL,SUPABASE_URL,SUPABASE_PUBLISHABLE_KEY,DEMO_MODE:false },null,2)+'\n');
console.log('Wrote mobile/config/supabase.local.json (public client fields only).');
