-- Satu kali jalan untuk project Supabase KOSONG: skema, RLS, bucket, dan 10 data demo, dan akun demo.
-- Dibuat oleh scripts/bundle-sql.mjs. Untuk project yang sudah berisi skema lama, jalankan hanya migrasi terbaru.

-- ===== supabase/migrations/202612130001_foundation.sql =====
begin;
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '' check (char_length(display_name) <= 80),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.categories (
  id uuid primary key default gen_random_uuid(), slug text not null unique,
  name text not null, sort_order integer not null default 0
);
create table public.collections (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^MUSEUM-[0-9]{3}$'),
  slug text not null unique, name text not null, summary text not null default '',
  history text not null default '', origin text not null default '', community text, period text,
  category_id uuid not null references public.categories(id),
  thumbnail_path text, glb_path text, usdz_path text, audio_path text,
  audio_duration_sec integer not null default 0 check (audio_duration_sec >= 0),
  audio_transcript text not null default '', source_note text not null default '',
  attribution text not null default '', asset_version integer not null default 1 check (asset_version > 0),
  model_scale double precision not null default 1 check (model_scale > 0 and model_scale < 1000),
  is_featured boolean not null default false, is_active boolean not null default false,
  sort_order integer not null default 0, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  constraint published_assets_required check (not is_active or (
    nullif(trim(thumbnail_path),'') is not null and nullif(trim(glb_path),'') is not null and
    nullif(trim(usdz_path),'') is not null and nullif(trim(audio_path),'') is not null and
    nullif(trim(audio_transcript),'') is not null and nullif(trim(source_note),'') is not null and
    nullif(trim(attribution),'') is not null and audio_duration_sec > 0
  ))
);
create index collections_active_order on public.collections (sort_order, id) where is_active;
create table public.favorites (
  user_id uuid not null references auth.users(id) on delete cascade,
  collection_id uuid not null references public.collections(id) on delete cascade,
  created_at timestamptz not null default now(), primary key (user_id,collection_id)
);
create table public.visit_histories (
  id uuid primary key, user_id uuid not null references auth.users(id) on delete cascade,
  collection_id uuid not null references public.collections(id) on delete cascade,
  visited_at timestamptz not null, created_at timestamptz not null default now()
);
create index visit_histories_user_time on public.visit_histories(user_id,visited_at desc,id desc);
create table public.museum_settings (
  id integer primary key default 1 check (id = 1), museum_name text not null,
  app_display_name text not null default 'Museum AR', tagline text not null default '',
  about text not null default '', region text not null default '', theme_key text not null default 'banjar',
  logo_path text, hero_image_path text, ornament_path text,
  hero_title text not null default 'Warisan yang hidup', hero_subtitle text not null default '',
  theme_config jsonb not null default '{}'::jsonb check (jsonb_typeof(theme_config) = 'object'),
  default_locale text not null default 'id' check (default_locale in ('id','en')),
  updated_at timestamptz not null default now()
);
create function public.touch_updated_at() returns trigger language plpgsql set search_path = '' as $$
begin new.updated_at = now(); return new; end; $$;
create trigger profiles_updated before update on public.profiles for each row execute function public.touch_updated_at();
create trigger collections_updated before update on public.collections for each row execute function public.touch_updated_at();
create trigger settings_updated before update on public.museum_settings for each row execute function public.touch_updated_at();

create function public.create_profile() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id,display_name) values (new.id,left(coalesce(new.raw_user_meta_data->>'display_name',''),80));
  return new;
end; $$;
revoke all on function public.create_profile() from public;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.create_profile();

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.collections enable row level security;
alter table public.favorites enable row level security;
alter table public.visit_histories enable row level security;
alter table public.museum_settings enable row level security;

-- Explicit grants: visitors cannot modify catalogue or storage, even with a valid account.
revoke all on public.profiles, public.categories, public.collections, public.favorites, public.visit_histories, public.museum_settings from anon, authenticated;
grant select on public.categories, public.collections, public.museum_settings to anon, authenticated;
grant select on public.profiles to authenticated;
grant update (display_name) on public.profiles to authenticated;
grant select, insert, delete on public.favorites, public.visit_histories to authenticated;

create policy public_categories on public.categories for select to anon,authenticated using (true);
create policy public_settings on public.museum_settings for select to anon,authenticated using (true);
create policy active_collections on public.collections for select to anon,authenticated using (is_active);
create policy own_profile_read on public.profiles for select to authenticated using ((select auth.uid()) = id);
create policy own_profile_edit on public.profiles for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
create policy own_favorites_read on public.favorites for select to authenticated using ((select auth.uid()) = user_id);
create policy own_favorites_add on public.favorites for insert to authenticated with check (
  (select auth.uid()) = user_id and exists (select 1 from public.collections c where c.id = collection_id and c.is_active)
);
create policy own_favorites_delete on public.favorites for delete to authenticated using ((select auth.uid()) = user_id);
create policy own_history_read on public.visit_histories for select to authenticated using ((select auth.uid()) = user_id);
create policy own_history_add on public.visit_histories for insert to authenticated with check (
  (select auth.uid()) = user_id and exists (select 1 from public.collections c where c.id = collection_id and c.is_active)
);
create policy own_history_delete on public.visit_histories for delete to authenticated using ((select auth.uid()) = user_id);
commit;

-- ===== supabase/migrations/202612130002_storage.sql =====
begin;
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('museum-public','museum-public',true,20971520,array['image/webp','image/png','image/jpeg','model/gltf-binary','model/vnd.usdz+zip','audio/mpeg']),
       ('museum-drafts','museum-drafts',false,20971520,array['image/webp','image/png','image/jpeg','model/gltf-binary','model/vnd.usdz+zip','audio/mpeg'])
on conflict (id) do nothing;
-- Deliberately no visitor write policies. Staff upload through an authorized Dashboard session.
-- Public bucket downloads are public by design; private drafts have no visitor read policy.
commit;

-- ===== supabase/migrations/202612150001_demo_records.sql =====
-- Demo records may be published without media; real records still need every asset.
-- Safe to re-run. For a project that already has the foundation + storage migrations.
begin;
alter table public.collections add column if not exists is_demo boolean not null default false;
alter table public.collections drop constraint if exists published_assets_required;
alter table public.collections add constraint published_assets_required check (is_demo or not is_active or (
  nullif(trim(thumbnail_path),'') is not null and nullif(trim(glb_path),'') is not null and
  nullif(trim(usdz_path),'') is not null and nullif(trim(audio_path),'') is not null and
  nullif(trim(audio_transcript),'') is not null and nullif(trim(source_note),'') is not null and
  nullif(trim(attribution),'') is not null and audio_duration_sec > 0
));
-- The ten simulated records from seed.sql: flag them as demo, drop the name suffix (the flag carries the label), publish.
update public.collections
set is_demo = true, is_active = true, name = regexp_replace(name, ' \(contoh demo\)$', '')
where slug ~ '^demo-[0-9]+$' and code ~ '^MUSEUM-0(0[1-9]|10)$';
commit;

-- ===== supabase/migrations/202612150002_demo_user.sql =====
-- Demo account for showing the sign-in flow. Safe to run more than once.
-- Email: demo@museum-ar.test   Password: Demo-Museum-2026   (no favorites or visit history: starts empty)
-- Remove before an official release: delete from auth.users where email = 'demo@museum-ar.test';
create extension if not exists pgcrypto with schema extensions;
do $$
declare uid uuid;
begin
  select id into uid from auth.users where email = 'demo@museum-ar.test';
  if uid is null then
    uid := gen_random_uuid();
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, recovery_token, email_change_token_new, email_change
    ) values (
      '00000000-0000-0000-0000-000000000000', uid, 'authenticated', 'authenticated',
      'demo@museum-ar.test', extensions.crypt('Demo-Museum-2026', extensions.gen_salt('bf')), now(),
      '{"provider":"email","providers":["email"]}', '{"display_name":"Pengunjung Demo","email_verified":true}',
      now(), now(), '', '', '', ''
    );
    insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    values (
      gen_random_uuid(), uid, uid::text,
      jsonb_build_object('sub', uid::text, 'email', 'demo@museum-ar.test', 'email_verified', true),
      'email', now(), now(), now()
    );
  end if;
end $$;

-- ===== supabase/migrations/202612150003_internal_function_privileges.sql =====
-- Trigger helpers are invoked by PostgreSQL, not by visitor RPC requests.
-- Supabase can grant EXECUTE directly to visitor roles in addition to PUBLIC.
begin;
revoke execute on function public.create_profile() from public, anon, authenticated;
do $$
begin
  if to_regprocedure('public.rls_auto_enable()') is not null then
    execute 'revoke execute on function public.rls_auto_enable() from public, anon, authenticated';
  end if;
end;
$$;
commit;

-- ===== supabase/migrations/202612150004_delete_account.sql =====
-- Lets a signed-in visitor delete their own account (store policy requirement).
-- Favorites, history and profile follow through ON DELETE CASCADE. The shared demo account is protected.
begin;
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '28000';
  end if;
  if exists (select 1 from auth.users where id = uid and email = 'demo@museum-ar.test') then
    raise exception 'demo_account' using errcode = '42501';
  end if;
  delete from auth.users where id = uid;
end;
$$;
revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
commit;

-- ===== supabase/seed.sql =====
-- Generated by scripts/generate-demo.mjs. Ten simulated records, flagged is_demo and published. Needs migration 202612150001.
begin;
insert into public.categories (id,slug,name,sort_order) values ('20000000-0000-4000-8000-000000000001','tekstil','Tekstil',0) on conflict (id) do nothing;
insert into public.categories (id,slug,name,sort_order) values ('20000000-0000-4000-8000-000000000002','seni','Seni',1) on conflict (id) do nothing;
insert into public.categories (id,slug,name,sort_order) values ('20000000-0000-4000-8000-000000000003','benda-sejarah','Benda Sejarah',2) on conflict (id) do nothing;
insert into public.categories (id,slug,name,sort_order) values ('20000000-0000-4000-8000-000000000004','arsitektur','Arsitektur',3) on conflict (id) do nothing;
insert into public.museum_settings (id,app_display_name,museum_name,tagline,about,region,hero_title,hero_subtitle,theme_config) values (1,'Museum AR','Katalog demonstrasi','Pindai. Jelajahi. Hidupkan Warisan.','Simulasi pengalaman museum. Identitas museum dan konten resmi menunggu persetujuan pengelola.','Banjarmasin, Kalimantan Selatan','Warisan yang hidup','Dekat dengan cerita, bentuk, dan jejak budaya Banjar.','{"primary":"#174C4D","onPrimary":"#FFFFFF","background":"#FFFFFF","surface":"#F4F7F7","textPrimary":"#192B2B","textSecondary":"#5E6E6E","accent":"#A9683F","border":"#E0E8E7","error":"#A32C32","immersiveBg":"#131B1B"}'::jsonb) on conflict (id) do nothing;
insert into public.collections (id,code,slug,name,summary,history,origin,category_id,audio_transcript,source_note,attribution,is_featured,sort_order,is_active,is_demo) values ('10000000-0000-4000-8000-000000000001','MUSEUM-001','demo-1','Kain Sasirangan','Contoh koleksi untuk menjelajahi aplikasi. Informasi dan aset menunggu verifikasi kurator.','Draf demonstrasi. Sejarah, fungsi, asal komunitas, dan provenans belum disahkan oleh kurator. Entri ini bukan pernyataan kepemilikan sebuah museum.','Banjarmasin, Kalimantan Selatan','20000000-0000-4000-8000-000000000001','Transkrip narasi resmi belum tersedia. Koleksi ini merupakan contoh demo.','Menunggu konfirmasi kurator','Metadata simulasi; belum ada aset media resmi.',true,0,true,true) on conflict (id) do nothing;
insert into public.collections (id,code,slug,name,summary,history,origin,category_id,audio_transcript,source_note,attribution,is_featured,sort_order,is_active,is_demo) values ('10000000-0000-4000-8000-000000000002','MUSEUM-002','demo-2','Miniatur Jukung','Contoh koleksi untuk menjelajahi aplikasi. Informasi dan aset menunggu verifikasi kurator.','Draf demonstrasi. Sejarah, fungsi, asal komunitas, dan provenans belum disahkan oleh kurator. Entri ini bukan pernyataan kepemilikan sebuah museum.','Banjarmasin, Kalimantan Selatan','20000000-0000-4000-8000-000000000003','Transkrip narasi resmi belum tersedia. Koleksi ini merupakan contoh demo.','Menunggu konfirmasi kurator','Metadata simulasi; belum ada aset media resmi.',true,1,true,true) on conflict (id) do nothing;
insert into public.collections (id,code,slug,name,summary,history,origin,category_id,audio_transcript,source_note,attribution,is_featured,sort_order,is_active,is_demo) values ('10000000-0000-4000-8000-000000000003','MUSEUM-003','demo-3','Miniatur Rumah Bubungan Tinggi','Contoh koleksi untuk menjelajahi aplikasi. Informasi dan aset menunggu verifikasi kurator.','Draf demonstrasi. Sejarah, fungsi, asal komunitas, dan provenans belum disahkan oleh kurator. Entri ini bukan pernyataan kepemilikan sebuah museum.','Banjarmasin, Kalimantan Selatan','20000000-0000-4000-8000-000000000004','Transkrip narasi resmi belum tersedia. Koleksi ini merupakan contoh demo.','Menunggu konfirmasi kurator','Metadata simulasi; belum ada aset media resmi.',true,2,true,true) on conflict (id) do nothing;
insert into public.collections (id,code,slug,name,summary,history,origin,category_id,audio_transcript,source_note,attribution,is_featured,sort_order,is_active,is_demo) values ('10000000-0000-4000-8000-000000000004','MUSEUM-004','demo-4','Alat musik Panting','Contoh koleksi untuk menjelajahi aplikasi. Informasi dan aset menunggu verifikasi kurator.','Draf demonstrasi. Sejarah, fungsi, asal komunitas, dan provenans belum disahkan oleh kurator. Entri ini bukan pernyataan kepemilikan sebuah museum.','Banjarmasin, Kalimantan Selatan','20000000-0000-4000-8000-000000000002','Transkrip narasi resmi belum tersedia. Koleksi ini merupakan contoh demo.','Menunggu konfirmasi kurator','Metadata simulasi; belum ada aset media resmi.',true,3,true,true) on conflict (id) do nothing;
insert into public.collections (id,code,slug,name,summary,history,origin,category_id,audio_transcript,source_note,attribution,is_featured,sort_order,is_active,is_demo) values ('10000000-0000-4000-8000-000000000005','MUSEUM-005','demo-5','Miniatur Rumah Gajah Baliku','Contoh koleksi untuk menjelajahi aplikasi. Informasi dan aset menunggu verifikasi kurator.','Draf demonstrasi. Sejarah, fungsi, asal komunitas, dan provenans belum disahkan oleh kurator. Entri ini bukan pernyataan kepemilikan sebuah museum.','Banjarmasin, Kalimantan Selatan','20000000-0000-4000-8000-000000000004','Transkrip narasi resmi belum tersedia. Koleksi ini merupakan contoh demo.','Menunggu konfirmasi kurator','Metadata simulasi; belum ada aset media resmi.',false,4,true,true) on conflict (id) do nothing;
insert into public.collections (id,code,slug,name,summary,history,origin,category_id,audio_transcript,source_note,attribution,is_featured,sort_order,is_active,is_demo) values ('10000000-0000-4000-8000-000000000006','MUSEUM-006','demo-6','Busana adat Banjar','Contoh koleksi untuk menjelajahi aplikasi. Informasi dan aset menunggu verifikasi kurator.','Draf demonstrasi. Sejarah, fungsi, asal komunitas, dan provenans belum disahkan oleh kurator. Entri ini bukan pernyataan kepemilikan sebuah museum.','Banjarmasin, Kalimantan Selatan','20000000-0000-4000-8000-000000000001','Transkrip narasi resmi belum tersedia. Koleksi ini merupakan contoh demo.','Menunggu konfirmasi kurator','Metadata simulasi; belum ada aset media resmi.',false,5,true,true) on conflict (id) do nothing;
insert into public.collections (id,code,slug,name,summary,history,origin,category_id,audio_transcript,source_note,attribution,is_featured,sort_order,is_active,is_demo) values ('10000000-0000-4000-8000-000000000007','MUSEUM-007','demo-7','Bakul purun','Contoh koleksi untuk menjelajahi aplikasi. Informasi dan aset menunggu verifikasi kurator.','Draf demonstrasi. Sejarah, fungsi, asal komunitas, dan provenans belum disahkan oleh kurator. Entri ini bukan pernyataan kepemilikan sebuah museum.','Banjarmasin, Kalimantan Selatan','20000000-0000-4000-8000-000000000002','Transkrip narasi resmi belum tersedia. Koleksi ini merupakan contoh demo.','Menunggu konfirmasi kurator','Metadata simulasi; belum ada aset media resmi.',false,6,true,true) on conflict (id) do nothing;
insert into public.collections (id,code,slug,name,summary,history,origin,category_id,audio_transcript,source_note,attribution,is_featured,sort_order,is_active,is_demo) values ('10000000-0000-4000-8000-000000000008','MUSEUM-008','demo-8','Replika alat kerajinan sasirangan','Contoh koleksi untuk menjelajahi aplikasi. Informasi dan aset menunggu verifikasi kurator.','Draf demonstrasi. Sejarah, fungsi, asal komunitas, dan provenans belum disahkan oleh kurator. Entri ini bukan pernyataan kepemilikan sebuah museum.','Banjarmasin, Kalimantan Selatan','20000000-0000-4000-8000-000000000003','Transkrip narasi resmi belum tersedia. Koleksi ini merupakan contoh demo.','Menunggu konfirmasi kurator','Metadata simulasi; belum ada aset media resmi.',false,7,true,true) on conflict (id) do nothing;
insert into public.collections (id,code,slug,name,summary,history,origin,category_id,audio_transcript,source_note,attribution,is_featured,sort_order,is_active,is_demo) values ('10000000-0000-4000-8000-000000000009','MUSEUM-009','demo-9','Artefak sejarah Banjar','Contoh koleksi untuk menjelajahi aplikasi. Informasi dan aset menunggu verifikasi kurator.','Draf demonstrasi. Sejarah, fungsi, asal komunitas, dan provenans belum disahkan oleh kurator. Entri ini bukan pernyataan kepemilikan sebuah museum.','Banjarmasin, Kalimantan Selatan','20000000-0000-4000-8000-000000000003','Transkrip narasi resmi belum tersedia. Koleksi ini merupakan contoh demo.','Menunggu konfirmasi kurator','Metadata simulasi; belum ada aset media resmi.',false,8,true,true) on conflict (id) do nothing;
insert into public.collections (id,code,slug,name,summary,history,origin,category_id,audio_transcript,source_note,attribution,is_featured,sort_order,is_active,is_demo) values ('10000000-0000-4000-8000-000000000010','MUSEUM-010','demo-10','Keramik berprovenans','Contoh koleksi untuk menjelajahi aplikasi. Informasi dan aset menunggu verifikasi kurator.','Draf demonstrasi. Sejarah, fungsi, asal komunitas, dan provenans belum disahkan oleh kurator. Entri ini bukan pernyataan kepemilikan sebuah museum.','Banjarmasin, Kalimantan Selatan','20000000-0000-4000-8000-000000000003','Transkrip narasi resmi belum tersedia. Koleksi ini merupakan contoh demo.','Menunggu konfirmasi kurator','Metadata simulasi; belum ada aset media resmi.',false,9,true,true) on conflict (id) do nothing;
commit;

-- ===== Cek hasil: harus 4, 10, 10, 1, 2, 6, 1 =====
select
  (select count(*) from public.categories) as kategori,
  (select count(*) from public.collections) as koleksi,
  (select count(*) from public.collections where is_active and is_demo) as koleksi_demo_aktif,
  (select count(*) from public.museum_settings) as pengaturan,
  (select count(*) from storage.buckets where id in ('museum-public','museum-drafts')) as bucket,
  (select count(*) from pg_tables where schemaname = 'public' and rowsecurity) as tabel_rls,
  (select count(*) from auth.users where email = 'demo@museum-ar.test') as akun_demo;
