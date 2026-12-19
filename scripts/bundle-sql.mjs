// Builds supabase/setup_sql_editor.sql: everything a brand-new project needs, in one paste.
import { readFileSync, writeFileSync } from 'node:fs';
const parts = [
  'supabase/migrations/202612130001_foundation.sql',
  'supabase/migrations/202612130002_storage.sql',
  'supabase/migrations/202612150001_demo_records.sql',
  'supabase/migrations/202612150002_demo_user.sql',
  'supabase/migrations/202612150003_internal_function_privileges.sql',
  'supabase/migrations/202612150004_delete_account.sql',
  'supabase/seed.sql',
];
const sql = [
  '-- Satu kali jalan untuk project Supabase KOSONG: skema, RLS, bucket, dan 10 data demo, dan akun demo.',
  '-- Dibuat oleh scripts/bundle-sql.mjs. Untuk project yang sudah berisi skema lama, jalankan hanya migrasi terbaru.',
  ...parts.map(p => `\n-- ===== ${p} =====\n` + readFileSync(p, 'utf8').trim()),
  `\n-- ===== Cek hasil: harus 4, 10, 10, 1, 2, 6, 1 =====
select
  (select count(*) from public.categories) as kategori,
  (select count(*) from public.collections) as koleksi,
  (select count(*) from public.collections where is_active and is_demo) as koleksi_demo_aktif,
  (select count(*) from public.museum_settings) as pengaturan,
  (select count(*) from storage.buckets where id in ('museum-public','museum-drafts')) as bucket,
  (select count(*) from pg_tables where schemaname = 'public' and rowsecurity) as tabel_rls,
  (select count(*) from auth.users where email = 'demo@museum-ar.test') as akun_demo;`,
].join('\n') + '\n';
writeFileSync('supabase/setup_sql_editor.sql', sql);

// Update for an existing foundation: demo records, demo account, and internal RPC grants.
const update = [
  '-- Update untuk project yang SUDAH punya skema: data demo aktif + akun demo. Aman dijalankan ulang.',
  ...['supabase/migrations/202612150001_demo_records.sql', 'supabase/migrations/202612150002_demo_user.sql', 'supabase/migrations/202612150003_internal_function_privileges.sql', 'supabase/migrations/202612150004_delete_account.sql'].map(p => `\n-- ===== ${p} =====\n` + readFileSync(p, 'utf8').trim()),
  `\n-- ===== Cek hasil: harus 10 dan 1 =====\nselect
  (select count(*) from public.collections where is_active and is_demo) as koleksi_demo_aktif,
  (select count(*) from auth.users where email = 'demo@museum-ar.test') as akun_demo;`,
].join('\n') + '\n';
writeFileSync('supabase/update_sql_editor.sql', update);
console.log('supabase/update_sql_editor.sql written');
console.log('supabase/setup_sql_editor.sql written');
