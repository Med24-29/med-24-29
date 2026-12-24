-- Upsert uploads need SELECT in addition to INSERT/UPDATE.
create policy "Leaders read flashcard images" on storage.objects
  for select to authenticated
  using (bucket_id='flashcard-images' and public.is_leader_or_super_admin());
