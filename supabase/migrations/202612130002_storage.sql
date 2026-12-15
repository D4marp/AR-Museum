begin;
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('museum-public','museum-public',true,20971520,array['image/webp','image/png','image/jpeg','model/gltf-binary','model/vnd.usdz+zip','audio/mpeg']),
       ('museum-drafts','museum-drafts',false,20971520,array['image/webp','image/png','image/jpeg','model/gltf-binary','model/vnd.usdz+zip','audio/mpeg'])
on conflict (id) do nothing;
-- Deliberately no visitor write policies. Staff upload through an authorized Dashboard session.
-- Public bucket downloads are public by design; private drafts have no visitor read policy.
commit;
