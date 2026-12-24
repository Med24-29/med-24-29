-- Foreign-key indexes: keep joins, deletes, and policy checks fast as data grows.
create index if not exists idx_comments_user on public.comments(user_id);
create index if not exists idx_exams_created_by on public.exams(created_by);
create index if not exists idx_flashcards_created_by on public.flashcards(created_by);
create index if not exists idx_flashcards_subject on public.flashcards(subject_id, is_deleted);
create index if not exists idx_lectures_created_by on public.lectures(created_by);
create index if not exists idx_lectures_updated_by on public.lectures(updated_by);
create index if not exists idx_link_reports_lecture on public.link_reports(lecture_id);
create index if not exists idx_link_reports_reported_by on public.link_reports(reported_by);
create index if not exists idx_mcqs_created_by on public.mcqs(created_by);
create index if not exists idx_reactions_user on public.reactions(user_id);
create index if not exists idx_student_progress_lecture on public.student_progress(lecture_id);
create index if not exists idx_subjects_updated_by on public.subjects(updated_by);

-- One version-bump trigger per table is enough.
drop trigger if exists trg_bump_lectures_version on public.lectures;
drop trigger if exists trg_bump_subjects_version on public.subjects;

-- Leader policies use one indexed, security-definer check instead of a
-- profiles subquery evaluated for every row.
drop policy if exists "Leaders pin comments" on public.comments;
create policy "Leaders pin comments" on public.comments
for update to authenticated
using (public.is_leader_or_super_admin())
with check (public.is_leader_or_super_admin());

drop policy if exists "Leaders read raw comments" on public.comments;
create policy "Leaders read raw comments" on public.comments
for select to authenticated
using (public.is_leader_or_super_admin());

drop policy if exists "Students add comments" on public.comments;
create policy "Students add comments" on public.comments
for insert to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Users delete own comments" on public.comments;
create policy "Users delete own comments" on public.comments
for delete to authenticated
using (
  (select auth.uid()) = user_id
  or public.is_leader_or_super_admin()
);

drop policy if exists "Leaders can delete exams" on public.exams;
create policy "Leaders can delete exams" on public.exams
for delete to authenticated
using (public.is_leader_or_super_admin());

drop policy if exists "Leaders can insert exams" on public.exams;
create policy "Leaders can insert exams" on public.exams
for insert to authenticated
with check (public.is_leader_or_super_admin());

drop policy if exists "Leaders manage flashcards" on public.flashcards;
create policy "Leaders manage flashcards" on public.flashcards
for all to authenticated
using (public.is_leader_or_super_admin())
with check (public.is_leader_or_super_admin());

drop policy if exists "Leaders manage lectures" on public.lectures;
create policy "Leaders manage lectures" on public.lectures
for all to authenticated
using (public.is_leader_or_super_admin())
with check (public.is_leader_or_super_admin());

drop policy if exists "Leaders manage reports" on public.link_reports;
create policy "Leaders manage reports" on public.link_reports
for all to authenticated
using (public.is_leader_or_super_admin())
with check (public.is_leader_or_super_admin());

drop policy if exists "Leaders manage mcqs" on public.mcqs;
create policy "Leaders manage mcqs" on public.mcqs
for all to authenticated
using (public.is_leader_or_super_admin())
with check (public.is_leader_or_super_admin());

drop policy if exists "Leaders manage subjects" on public.subjects;
create policy "Leaders manage subjects" on public.subjects
for all to authenticated
using (public.is_leader_or_super_admin())
with check (public.is_leader_or_super_admin());

drop policy if exists "Users manage own reactions" on public.reactions;
create policy "Users manage own reactions" on public.reactions
for all to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "Users manage own progress" on public.student_progress;
create policy "Users manage own progress" on public.student_progress
for all to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "Users manage own wrong answers" on public.wrong_answers;
create policy "Users manage own wrong answers" on public.wrong_answers
for all to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);
