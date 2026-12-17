// Run the built Next.js API locally with the real project's publishable key/RLS.
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { setTimeout as delay } from 'node:timers/promises';
import { mkdir,writeFile } from 'node:fs/promises';
process.loadEnvFile(new URL('../.env.local',import.meta.url));
assert.equal(process.env.SUPABASE_URL,'https://fmweltsnkptidqntpcan.supabase.co');
assert(process.env.SUPABASE_PUBLISHABLE_KEY?.startsWith('sb_publishable_'));
const child = spawn(process.execPath,['node_modules/next/dist/bin/next','start','--hostname','127.0.0.1','--port','3113'],{
  cwd:new URL('../',import.meta.url),env:{...process.env,DEMO_MODE:'false'},windowsHide:true,stdio:['ignore','pipe','pipe'],
});
const closed = once(child,'close');
child.stdout.on('data',()=>{});child.stderr.on('data',()=>{});
const base='http://127.0.0.1:3113';let checks=0;
async function get(path,status=200,headers) {
  const response=await fetch(base+path,{headers,signal:AbortSignal.timeout(15000)});
  assert.equal(response.status,status,`Unexpected status: ${path}`);checks++;
  return response;
}
try {
  let ready=false;
  for(let i=0;i<100;i++){
    if(child.exitCode!==null)throw Error('Local API exited before startup');
    try{ready=(await fetch(base+'/api/v1/health')).ok;}catch{/* Starting. */}
    if(ready)break;await delay(200);
  }
  assert(ready,'Local API did not start');
  await get('/');await get('/api/v1/health');
  const museum=await get('/api/v1/museum');
  assert.equal((await museum.json()).meta.demo,false,'Must use Supabase, not bundled fixtures');
  await get('/api/v1/museum',304,{'If-None-Match':museum.headers.get('etag')});
  assert.equal((await(await get('/api/v1/categories')).json()).data.length,4);
  const catalogue=await(await get('/api/v1/collections')).json();
  assert.equal(catalogue.meta.demo,false);assert.equal(catalogue.data.length,10);
  for(const item of catalogue.data){
    assert.equal(item.is_demo,true);
    const detail=await(await get(`/api/v1/collections/${item.id}`)).json();
    const scan=await(await get(`/api/v1/scan/${item.code.toLowerCase()}`)).json();
    assert.deepEqual(detail.data,scan.data);
  }
  await get('/api/v1/scan/MUSEUM-999',404);await get('/api/v1/scan/invalid',400);
  const directory=new URL('../../artifacts/supabase/',import.meta.url);await mkdir(directory,{recursive:true});
  await writeFile(new URL('local-api-smoke.json',directory),JSON.stringify({status:'passed',checks,source:'Supabase PostgREST via Next.js; DEMO_MODE=false',collections:catalogue.data.length},null,2)+'\n');
  console.log(`Local Next.js + real Supabase smoke passed: ${checks} HTTP checks; 10 demo-tagged DB records.`);
}finally{child.kill();await closed;}
