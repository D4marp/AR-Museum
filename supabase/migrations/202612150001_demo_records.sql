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
