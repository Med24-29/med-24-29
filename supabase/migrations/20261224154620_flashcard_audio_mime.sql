-- Allow audio files from Anki imports in the flashcard media bucket.
update storage.buckets
set allowed_mime_types = array['image/png','image/jpeg','image/gif','image/webp','audio/mpeg','audio/ogg','audio/wav','audio/mp4']
where id = 'flashcard-images';
