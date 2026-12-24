-- Storage: PDFs stay publicly readable, but only leaders can upload.
drop policy if exists "Allow public uploads" on storage.objects;
create policy "Leaders upload lecture files"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'lectures-bucket'
  and public.is_leader_or_super_admin()
);
create policy "Leaders update lecture files"
on storage.objects
for update
to authenticated
using (
  bucket_id = 'lectures-bucket'
  and public.is_leader_or_super_admin()
)
with check (
  bucket_id = 'lectures-bucket'
  and public.is_leader_or_super_admin()
);
create policy "Leaders delete lecture files"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'lectures-bucket'
  and public.is_leader_or_super_admin()
);
update storage.buckets
set file_size_limit = 52428800,
    allowed_mime_types = array['application/pdf']
where id = 'lectures-bucket';

-- Table grants: clients never need truncate, references, or trigger.
revoke truncate, references, trigger on table
  public.app_meta, public.comments, public.exams, public.flashcards,
  public.lectures, public.link_reports, public.mcqs, public.reactions,
  public.student_progress, public.subjects, public.wrong_answers
from anon, authenticated;

-- Anonymous visitors only read public content.
revoke insert, update, delete on table
  public.app_meta, public.comments, public.flashcards, public.lectures,
  public.link_reports, public.mcqs, public.reactions,
  public.student_progress, public.subjects
from anon;
revoke all on table public.wrong_answers from anon;

-- app_meta is read-only for clients; triggers maintain it.
revoke insert, update, delete on table public.app_meta from authenticated;

-- Wrong-answer sync needs normal DML, still restricted by its RLS policy.
grant select, insert, update, delete on table public.wrong_answers to authenticated;

-- A student can only file a link report as themselves.
drop policy if exists "Students report broken links" on public.link_reports;
create policy "Students report broken links"
on public.link_reports
for insert
to authenticated
with check (reported_by = (select auth.uid()));
