-- Public bucket for flashcard images imported from Anki .apkg files.
-- Leaders/super admin upload; students read. Images cache on-device via the service worker.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('flashcard-images','flashcard-images',true,5242880,array['image/png','image/jpeg','image/gif','image/webp'])
on conflict (id) do update set public=true, file_size_limit=5242880,
  allowed_mime_types=array['image/png','image/jpeg','image/gif','image/webp'];

create policy "Leaders upload flashcard images" on storage.objects
  for insert to authenticated
  with check (bucket_id='flashcard-images' and public.is_leader_or_super_admin());
create policy "Leaders update flashcard images" on storage.objects
  for update to authenticated
  using (bucket_id='flashcard-images' and public.is_leader_or_super_admin())
  with check (bucket_id='flashcard-images' and public.is_leader_or_super_admin());
create policy "Leaders delete flashcard images" on storage.objects
  for delete to authenticated
  using (bucket_id='flashcard-images' and public.is_leader_or_super_admin());
