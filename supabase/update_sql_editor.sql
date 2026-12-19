-- Update untuk project yang SUDAH punya skema: data demo aktif + akun demo. Aman dijalankan ulang.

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

-- ===== Cek hasil: harus 10 dan 1 =====
select
  (select count(*) from public.collections where is_active and is_demo) as koleksi_demo_aktif,
  (select count(*) from auth.users where email = 'demo@museum-ar.test') as akun_demo;
