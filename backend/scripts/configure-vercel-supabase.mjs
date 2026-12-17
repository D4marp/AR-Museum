// Explicit production configuration operation for the linked museum demo project.
import assert from 'node:assert/strict';
import { access,readFile } from 'node:fs/promises';
import { dirname,join } from 'node:path';
import { spawn } from 'node:child_process';
if (!process.argv.includes('--apply')) {
  console.error('Usage: node backend/scripts/configure-vercel-supabase.mjs --apply');
  process.exit(1);
}
const root = new URL('../../',import.meta.url);
const project = JSON.parse(await readFile(new URL('.vercel/project.json',root),'utf8'));
assert.equal(project.projectId,'prj_u8p0NJ8CiiK7OQyiJY5qOVyTHJi9','Wrong linked Vercel project');
process.loadEnvFile(new URL('../.env.local',import.meta.url));
assert.equal(process.env.SUPABASE_URL,'https://fmweltsnkptidqntpcan.supabase.co');
assert(process.env.SUPABASE_PUBLISHABLE_KEY?.startsWith('sb_publishable_'));
const npx = join(dirname(process.execPath),'node_modules','npm','bin','npx-cli.js');
await access(npx);
for (const [name,value] of [
  ['SUPABASE_URL',process.env.SUPABASE_URL],
  ['SUPABASE_PUBLISHABLE_KEY',process.env.SUPABASE_PUBLISHABLE_KEY],
  ['DEMO_MODE','false'],
]) {
  assert(!/[\r\n]/.test(value),'Unexpected newline in config value');
  await new Promise((resolve,reject)=>{
    const child = spawn(process.execPath,[npx,'--yes','vercel@latest','env','add',name,'--environment','production','--project',project.projectId,'--force','--yes'],{
      cwd:root,windowsHide:true,stdio:['pipe','inherit','inherit'],
    });
    child.on('error',reject);
    child.on('exit',code=>code===0?resolve():reject(Error(`Vercel env update failed: ${name}, exit ${code}`)));
    child.stdin.end(value);
  });
  console.log(`Configured ${name} for the museum production environment.`);
}
console.log('Only the URL, publishable key and demo switch were uploaded. No service-role key. Redeploy required.');
