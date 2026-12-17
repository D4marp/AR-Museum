import { readFile } from 'node:fs/promises';
import { PGlite } from '@electric-sql/pglite';
import { afterAll, beforeAll, expect, it } from 'vitest';
const db = new PGlite();
beforeAll(async () => {
  await db.exec(`
    create role anon nologin;
    create role authenticated nologin;
    create table public.test_users(id int primary key);
    create table public.test_profiles(id int primary key);
    create function public.create_profile() returns trigger language plpgsql security definer set search_path='' as $$
    begin insert into public.test_profiles values(new.id); return new; end; $$;
    create function public.rls_auto_enable() returns event_trigger language plpgsql security definer set search_path='' as $$ begin return; end; $$;
    create trigger profile_created after insert on public.test_users for each row execute function public.create_profile();
    grant execute on function public.create_profile(), public.rls_auto_enable() to anon, authenticated;
    grant usage on schema public to authenticated;
    grant insert on public.test_users to authenticated;
  `);
  const migration = await readFile(new URL('../../supabase/migrations/202612150003_internal_function_privileges.sql', import.meta.url), 'utf8');
  await db.exec(migration); await db.exec(migration);
}, 30000);
afterAll(async () => db.close());
it('revokes visitor RPC access including direct Supabase default grants', async () => {
  for (const role of ['anon','authenticated']) {
    for (const fn of ['create_profile','rls_auto_enable']) {
      const result = await db.query<{allowed:boolean}>(`select has_function_privilege('${role}', 'public.${fn}()', 'EXECUTE') as allowed`);
      expect(result.rows[0].allowed).toBe(false);
    }
  }
});
it('still creates profiles when an authorized insert fires the trigger', async () => {
  await db.exec('set role authenticated; insert into public.test_users values (1); reset role;');
  expect((await db.query('select id from public.test_profiles')).rows).toEqual([{id:1}]);
});
