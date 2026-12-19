import { readFile } from 'node:fs/promises';
import { PGlite } from '@electric-sql/pglite';
import { pgcrypto } from '@electric-sql/pglite/contrib/pgcrypto';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';

// Real PostgreSQL semantics in-process; auth/storage scaffolding stands in for Supabase.
// Supabase deployment and storage delivery still require environment integration tests.
const db = new PGlite({ extensions: { pgcrypto } });
const userA = '30000000-0000-4000-8000-000000000001';
const userB = '30000000-0000-4000-8000-000000000002';
const active = '10000000-0000-4000-8000-000000000001';
const draft = '10000000-0000-4000-8000-000000000002';
async function asUser(id: string) {
  await db.exec(`set role authenticated; select set_config('request.jwt.claim.sub','${id}',false);`);
}
beforeAll(async () => {
  await db.exec(`
    create role anon nologin;
    create role authenticated nologin;
    create schema auth;
    create schema extensions;
    -- Only the columns Supabase Auth requires and the demo-user migration fills.
    create table auth.users (
      id uuid primary key, instance_id uuid, aud text, role text, email text unique, encrypted_password text,
      email_confirmed_at timestamptz, raw_app_meta_data jsonb default '{}'::jsonb, raw_user_meta_data jsonb default '{}'::jsonb,
      created_at timestamptz, updated_at timestamptz, confirmation_token text, recovery_token text,
      email_change_token_new text, email_change text
    );
    create table auth.identities (
      id uuid primary key, user_id uuid not null references auth.users(id) on delete cascade, provider_id text not null,
      identity_data jsonb not null, provider text not null, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz
    );
    create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
    grant usage on schema auth, public to anon, authenticated;
    grant execute on function auth.uid() to anon, authenticated;
    create schema storage;
    create table storage.buckets (id text primary key, name text, public bool, file_size_limit bigint, allowed_mime_types text[]);
  `);
  await db.exec(await readFile(new URL('../../supabase/migrations/202612130001_foundation.sql', import.meta.url), 'utf8'));
  await db.exec(await readFile(new URL('../../supabase/migrations/202612130002_storage.sql', import.meta.url), 'utf8'));
  await db.exec(await readFile(new URL('../../supabase/migrations/202612150001_demo_records.sql', import.meta.url), 'utf8'));
  await db.exec(await readFile(new URL('../../supabase/migrations/202612150002_demo_user.sql', import.meta.url), 'utf8'));
  await db.exec(await readFile(new URL('../../supabase/migrations/202612150004_delete_account.sql', import.meta.url), 'utf8'));
  await db.exec(await readFile(new URL('../../supabase/seed.sql', import.meta.url), 'utf8'));
  await db.exec(`insert into auth.users(id,raw_user_meta_data) values ('${userA}','{"display_name":"A"}'),('${userB}','{"display_name":"B"}');`);
}, 30000);
afterEach(async () => { await db.exec('reset role; reset request.jwt.claim.sub;'); });
afterAll(async () => db.close());
describe('delete own account', () => {
  const userC = '30000000-0000-4000-8000-000000000003';
  it('removes only the caller with their data, and refuses visitors', async () => {
    await db.exec(`insert into auth.users(id,raw_user_meta_data) values ('${userC}','{"display_name":"C"}')`);
    await db.exec(`insert into public.favorites(user_id,collection_id) values ('${userC}','${active}')`);
    await db.exec('set role anon');
    await expect(db.exec('select public.delete_my_account()')).rejects.toThrow(/permission denied/);
    await db.exec('reset role');
    await db.exec('set role authenticated');
    await expect(db.exec('select public.delete_my_account()')).rejects.toThrow(/not_signed_in/);
    await db.exec('reset role');
    await asUser(userC);
    await db.exec('select public.delete_my_account()');
    await db.exec('reset role');
    for (const q of ['select 1 from auth.users where id = $1', 'select 1 from public.favorites where user_id = $1', 'select 1 from public.profiles where id = $1']) {
      expect((await db.query(q, [userC])).rows).toHaveLength(0);
    }
    expect((await db.query('select 1 from auth.users where id in ($1,$2)', [userA, userB])).rows).toHaveLength(2);
  });
  it('refuses the shared demo account', async () => {
    await db.exec(await readFile(new URL('../../supabase/migrations/202612150002_demo_user.sql', import.meta.url), 'utf8'));
    const demo = (await db.query<{ id: string }>("select id from auth.users where email = 'demo@museum-ar.test'")).rows[0].id;
    await asUser(demo);
    await expect(db.exec('select public.delete_my_account()')).rejects.toThrow(/demo_account/);
    await db.exec('reset role');
    expect((await db.query('select 1 from auth.users where id = $1', [demo])).rows).toHaveLength(1);
  });
});
describe('demo account', () => {
  it('creates one confirmed email login with a profile, no data, and is safe to run twice', async () => {
    const sql = await readFile(new URL('../../supabase/migrations/202612150002_demo_user.sql', import.meta.url), 'utf8');
    await db.exec(sql);
    const users = (await db.query<{ id: string; ok: boolean; confirmed: boolean }>(
      "select id, encrypted_password = extensions.crypt('Demo-Museum-2026', encrypted_password) as ok, email_confirmed_at is not null as confirmed from auth.users where email = 'demo@museum-ar.test'",
    )).rows;
    expect(users).toHaveLength(1);
    expect(users[0]).toMatchObject({ ok: true, confirmed: true });
    expect((await db.query("select display_name from public.profiles where id = $1", [users[0].id])).rows).toEqual([{ display_name: 'Pengunjung Demo' }]);
    expect((await db.query("select 1 from auth.identities where user_id = $1 and provider = 'email'", [users[0].id])).rows).toHaveLength(1);
    expect((await db.query('select 1 from public.favorites where user_id = $1', [users[0].id])).rows).toHaveLength(0);
    expect((await db.query('select 1 from public.visit_histories where user_id = $1', [users[0].id])).rows).toHaveLength(0);
  });
});
describe('catalogue and private-data RLS', () => {
  it('publishes the ten demo records, while real records still need every asset', async () => {
    expect((await db.query('select id from public.collections where is_demo and is_active')).rows).toHaveLength(10);
    // Dropping the demo flag from an asset-less record must be refused.
    await expect(db.exec(`update public.collections set is_demo=false where id='${active}'`)).rejects.toThrow();
    await db.exec(`insert into public.collections(code,slug,name,category_id) values ('MUSEUM-011','real-1','Real draft','20000000-0000-4000-8000-000000000001')`);
    await expect(db.exec("update public.collections set is_active=true where code='MUSEUM-011'")).rejects.toThrow();
    await db.exec("delete from public.collections where code='MUSEUM-011'");
    // Keep one record (now a complete real one) public and the rest draft for the visitor tests below.
    await db.exec(`update public.collections set is_active=false where id<>'${active}'`);
    await db.exec(`update public.collections set is_demo=false, thumbnail_path='demo/thumb.webp', glb_path='demo/model.glb', usdz_path='demo/model.usdz', audio_path='demo/audio.mp3', audio_duration_sec=90 where id='${active}'`);
  });
  it('guest reads active only, cannot write catalogue or read profiles', async () => {
    await db.exec('set role anon');
    expect((await db.query('select id from public.collections')).rows).toEqual([{ id: active }]);
    await expect(db.exec(`update public.collections set name='tampered'`)).rejects.toThrow();
    await expect(db.exec('select * from public.profiles')).rejects.toThrow();
  });
  it('profile trigger creates owners; user A cannot read or edit B', async () => {
    await asUser(userA);
    expect((await db.query('select id from public.profiles')).rows).toEqual([{ id: userA }]);
    await db.exec(`update public.profiles set display_name='wrong' where id='${userB}'`);
    await db.exec(`update public.profiles set display_name='Updated A' where id='${userA}'`);
    await db.exec('reset role');
    expect((await db.query(`select display_name from public.profiles where id='${userB}'`)).rows).toEqual([{ display_name: 'B' }]);
  });
  it('favorite inserts enforce owner and active collection, with no duplicate favorite', async () => {
    await asUser(userA);
    await expect(db.exec(`insert into public.favorites(user_id,collection_id) values ('${userB}','${active}')`)).rejects.toThrow();
    await expect(db.exec(`insert into public.favorites(user_id,collection_id) values ('${userA}','${draft}')`)).rejects.toThrow();
    await db.exec(`insert into public.favorites(user_id,collection_id) values ('${userA}','${active}')`);
    await expect(db.exec(`insert into public.favorites(user_id,collection_id) values ('${userA}','${active}')`)).rejects.toThrow();
    await db.exec('reset role'); await asUser(userB);
    expect((await db.query('select * from public.favorites')).rows).toHaveLength(0);
    await db.exec(`delete from public.favorites where user_id='${userA}'`);
    await db.exec('reset role');
    expect((await db.query('select * from public.favorites')).rows).toHaveLength(1);
  });
  it('history is isolated and deleting an auth user cascades private data', async () => {
    await asUser(userA);
    const event = '40000000-0000-4000-8000-000000000001';
    await expect(db.exec(`insert into public.visit_histories(id,user_id,collection_id,visited_at) values ('${event}','${userB}','${active}',now())`)).rejects.toThrow();
    await db.exec(`insert into public.visit_histories(id,user_id,collection_id,visited_at) values ('${event}','${userA}','${active}',now())`);
    await db.exec('reset role'); await asUser(userB);
    expect((await db.query('select * from public.visit_histories')).rows).toHaveLength(0);
    await db.exec('reset role'); await db.exec(`delete from auth.users where id='${userA}'`);
    for (const table of ['profiles','favorites','visit_histories']) {
      const column = table === 'profiles' ? 'id' : 'user_id';
      expect((await db.query(`select * from public.${table} where ${column}='${userA}'`)).rows).toHaveLength(0);
    }
  });
});

describe('upgrade of a project that still has the draft seed', () => {
  it('flags the old draft rows as demo, strips the suffix and publishes them', async () => {
    const old = new PGlite();
    await old.exec(`create role anon nologin; create role authenticated nologin; create schema auth;
      create table auth.users (id uuid primary key, raw_user_meta_data jsonb default '{}'::jsonb);
      create function auth.uid() returns uuid language sql stable as \$\$ select null::uuid \$\$;
      create schema storage; create table storage.buckets (id text primary key, name text, public bool, file_size_limit bigint, allowed_mime_types text[]);`);
    await old.exec(await readFile(new URL('../../supabase/migrations/202612130001_foundation.sql', import.meta.url), 'utf8'));
    await old.exec(`insert into public.categories(id,slug,name) values ('20000000-0000-4000-8000-000000000001','tekstil','Tekstil');
      insert into public.collections(id,code,slug,name,category_id) values
      ('10000000-0000-4000-8000-000000000001','MUSEUM-001','demo-1','Kain Sasirangan (contoh demo)','20000000-0000-4000-8000-000000000001'),
      ('10000000-0000-4000-8000-0000000000aa','MUSEUM-050','real-50','Koleksi asli (contoh demo)','20000000-0000-4000-8000-000000000001');`);
    await old.exec(await readFile(new URL('../../supabase/migrations/202612150001_demo_records.sql', import.meta.url), 'utf8'));
    expect((await old.query('select name,is_demo,is_active from public.collections order by code')).rows).toEqual([
      { name: 'Kain Sasirangan', is_demo: true, is_active: true },
      { name: 'Koleksi asli (contoh demo)', is_demo: false, is_active: false },
    ]);
    await old.close();
  });
});
