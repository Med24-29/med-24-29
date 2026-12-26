alter table public.student_progress
  add column if not exists quiz_completed boolean not null default false;

alter table public.student_progress
  alter column is_completed set default false;

update public.student_progress sp
set quiz_completed = true
from public.lectures l
where l.id = sp.lecture_id
  and sp.is_completed = true
  and (
    l.content_type = 'exam_bank'
    or exists (
      select 1
      from public.mcqs m
      where m.lecture_id = l.id
        and coalesce(m.is_deleted, false) = false
    )
  );
