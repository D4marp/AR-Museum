// Builds supabase/setup_sql_editor.sql: everything a brand-new project needs, in one paste.
import { readFileSync, writeFileSync } from 'node:fs';
const parts = [
  'supabase/migrations/202612130001_foundation.sql',
  'supabase/migrations/202612130002_storage.sql',
  'supabase/migrations/202612150001_demo_records.sql',
  'supabase/seed.sql',
];
const sql = [
  '-- Satu kali jalan untuk project Supabase KOSONG: skema, RLS, bucket, dan 10 data demo.',
  '-- Dibuat oleh scripts/bundle-sql.mjs. Untuk project yang sudah berisi skema lama, jalankan hanya migrasi terbaru.',
  ...parts.map(p => `\n-- ===== ${p} =====\n` + readFileSync(p, 'utf8').trim()),
  `\n-- ===== Cek hasil: harus 4, 10, 10, 1, 2, 6 =====
select
  (select count(*) from public.categories) as kategori,
  (select count(*) from public.collections) as koleksi,
  (select count(*) from public.collections where is_active and is_demo) as koleksi_demo_aktif,
  (select count(*) from public.museum_settings) as pengaturan,
  (select count(*) from storage.buckets where id in ('museum-public','museum-drafts')) as bucket,
  (select count(*) from pg_tables where schemaname = 'public' and rowsecurity) as tabel_rls;`,
].join('\n') + '\n';
writeFileSync('supabase/setup_sql_editor.sql', sql);
console.log('supabase/setup_sql_editor.sql written');
