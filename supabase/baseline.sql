-- Med 24-29 baseline schema snapshot
-- Captured from the live Supabase project on 2026-12-24.
-- This is a reference snapshot for rebuilding the public schema in a fresh
-- Supabase project. It is NOT a migration to run against the live project,
-- and it contains no student data and no secrets.
-- Auth users, passwords, and storage file contents are not included.
-- After creating tables, recreate the auth trigger noted at the end and
-- restore data from a private backup.

-- Tables
create table public.app_meta (
  key text not null,
  version_num integer default 1 not null,
  updated_at timestamp with time zone default now()
);

create table public.comments (
  id uuid default gen_random_uuid() not null,
  lecture_id uuid,
  user_id uuid,
  content text not null,
  is_pinned boolean default false,
  is_anonymous boolean default false not null,
  created_at timestamp with time zone default now()
);

create table public.exams (
  id uuid default gen_random_uuid() not null,
  title text not null,
  date date not null,
  created_by uuid,
  created_at timestamp with time zone default now()
);

create table public.flashcards (
  id uuid default gen_random_uuid() not null,
  lecture_id uuid,
  subject_id uuid,
  front_text text not null,
  back_text text not null,
  is_deleted boolean default false,
  created_by uuid,
  created_at timestamp with time zone default now()
);

create table public.lectures (
  id uuid default gen_random_uuid() not null,
  subject_id uuid,
  title text not null,
  content_type text default 'lecture'::text not null,
  pdf_url text,
  backup_url text,
  video_url text,
  summary_note text,
  is_deleted boolean default false,
  created_by uuid,
  updated_by uuid,
  created_at timestamp with time zone default now(),
  updated_at timestamp with time zone default now(),
  uploaded_by text
);

create table public.link_reports (
  id uuid default gen_random_uuid() not null,
  lecture_id uuid,
  reported_by uuid,
  reason text default 'رابط لا يعمل'::text not null,
  is_resolved boolean default false,
  created_at timestamp with time zone default now()
);

create table public.mcqs (
  id uuid default gen_random_uuid() not null,
  lecture_id uuid,
  subject_id uuid,
  question_text text not null,
  options jsonb not null,
  correct_option_index integer not null,
  explanation text,
  is_deleted boolean default false,
  created_by uuid,
  created_at timestamp with time zone default now()
);

create table public.profiles (
  id uuid not null,
  full_name text not null,
  role text default 'student'::text not null,
  created_at timestamp with time zone default now(),
  is_super_admin boolean default false
);

create table public.reactions (
  id uuid default gen_random_uuid() not null,
  lecture_id uuid,
  user_id uuid,
  type text not null
);

create table public.student_progress (
  id uuid default gen_random_uuid() not null,
  user_id uuid,
  lecture_id uuid,
  is_completed boolean default true,
  completed_at timestamp with time zone default now()
);

create table public.subjects (
  id uuid default gen_random_uuid() not null,
  name text not null,
  code text not null,
  term_label text not null,
  is_active boolean default true,
  is_deleted boolean default false,
  order_index integer default 0,
  updated_by uuid,
  created_at timestamp with time zone default now(),
  updated_at timestamp with time zone default now()
);

create table public.wrong_answers (
  id uuid default gen_random_uuid() not null,
  user_id uuid not null,
  q_key text not null,
  lecture_id uuid,
  quiz_title text,
  question_text text not null,
  options jsonb not null,
  correct_option_index integer not null,
  explanation text,
  wrong_count integer default 1,
  last_wrong_at bigint default ((EXTRACT(epoch FROM now()) * (1000)::numeric))::bigint
);

-- Constraints
alter table public.app_meta add constraint app_meta_pkey PRIMARY KEY (key);
alter table public.comments add constraint comments_pkey PRIMARY KEY (id);
alter table public.exams add constraint exams_pkey PRIMARY KEY (id);
alter table public.flashcards add constraint flashcards_pkey PRIMARY KEY (id);
alter table public.lectures add constraint lectures_pkey PRIMARY KEY (id);
alter table public.link_reports add constraint link_reports_pkey PRIMARY KEY (id);
alter table public.mcqs add constraint mcqs_pkey PRIMARY KEY (id);
alter table public.profiles add constraint profiles_pkey PRIMARY KEY (id);
alter table public.reactions add constraint reactions_pkey PRIMARY KEY (id);
alter table public.student_progress add constraint student_progress_pkey PRIMARY KEY (id);
alter table public.subjects add constraint subjects_pkey PRIMARY KEY (id);
alter table public.wrong_answers add constraint wrong_answers_pkey PRIMARY KEY (id);
alter table public.lectures add constraint unique_lecture_per_subject UNIQUE (subject_id, title, content_type);
alter table public.reactions add constraint reactions_lecture_id_user_id_type_key UNIQUE (lecture_id, user_id, type);
alter table public.student_progress add constraint student_progress_user_id_lecture_id_key UNIQUE (user_id, lecture_id);
alter table public.subjects add constraint subjects_code_key UNIQUE (code);
alter table public.wrong_answers add constraint wrong_answers_user_id_q_key_key UNIQUE (user_id, q_key);
alter table public.lectures add constraint lectures_content_type_check CHECK ((content_type = ANY (ARRAY['lecture'::text, 'files'::text, 'practical'::text, 'revision'::text, 'exam_bank'::text])));
alter table public.profiles add constraint profiles_role_check CHECK ((role = ANY (ARRAY['student'::text, 'leader'::text])));
alter table public.reactions add constraint reactions_type_check CHECK ((type = ANY (ARRAY['useful'::text, 'question'::text, 'important'::text])));
alter table public.comments add constraint comments_lecture_id_fkey FOREIGN KEY (lecture_id) REFERENCES lectures(id) ON DELETE CASCADE;
alter table public.comments add constraint comments_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;
alter table public.exams add constraint exams_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);
alter table public.flashcards add constraint flashcards_created_by_fkey FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE SET NULL;
alter table public.flashcards add constraint flashcards_lecture_id_fkey FOREIGN KEY (lecture_id) REFERENCES lectures(id) ON DELETE CASCADE;
alter table public.flashcards add constraint flashcards_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE CASCADE;
alter table public.lectures add constraint lectures_created_by_fkey FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE SET NULL;
alter table public.lectures add constraint lectures_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE CASCADE;
alter table public.lectures add constraint lectures_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES profiles(id) ON DELETE SET NULL;
alter table public.link_reports add constraint link_reports_lecture_id_fkey FOREIGN KEY (lecture_id) REFERENCES lectures(id) ON DELETE CASCADE;
alter table public.link_reports add constraint link_reports_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES profiles(id) ON DELETE SET NULL;
alter table public.mcqs add constraint mcqs_created_by_fkey FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE SET NULL;
alter table public.mcqs add constraint mcqs_lecture_id_fkey FOREIGN KEY (lecture_id) REFERENCES lectures(id) ON DELETE CASCADE;
alter table public.mcqs add constraint mcqs_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE CASCADE;
alter table public.profiles add constraint profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.reactions add constraint reactions_lecture_id_fkey FOREIGN KEY (lecture_id) REFERENCES lectures(id) ON DELETE CASCADE;
alter table public.reactions add constraint reactions_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;
alter table public.student_progress add constraint student_progress_lecture_id_fkey FOREIGN KEY (lecture_id) REFERENCES lectures(id) ON DELETE CASCADE;
alter table public.student_progress add constraint student_progress_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;
alter table public.subjects add constraint subjects_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES profiles(id) ON DELETE SET NULL;
alter table public.wrong_answers add constraint wrong_answers_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- Indexes (non-constraint)
CREATE INDEX idx_comments_lecture ON public.comments USING btree (lecture_id);
CREATE INDEX idx_comments_user ON public.comments USING btree (user_id);
CREATE INDEX idx_exams_created_by ON public.exams USING btree (created_by);
CREATE INDEX idx_flashcards_created_by ON public.flashcards USING btree (created_by);
CREATE INDEX idx_flashcards_lecture ON public.flashcards USING btree (lecture_id, is_deleted);
CREATE INDEX idx_flashcards_subject ON public.flashcards USING btree (subject_id, is_deleted);
CREATE INDEX idx_lectures_created_by ON public.lectures USING btree (created_by);
CREATE INDEX idx_lectures_subject ON public.lectures USING btree (subject_id, content_type, is_deleted);
CREATE INDEX idx_lectures_updated_by ON public.lectures USING btree (updated_by);
CREATE INDEX idx_link_reports_lecture ON public.link_reports USING btree (lecture_id);
CREATE INDEX idx_link_reports_reported_by ON public.link_reports USING btree (reported_by);
CREATE INDEX idx_mcqs_created_by ON public.mcqs USING btree (created_by);
CREATE INDEX idx_mcqs_lecture ON public.mcqs USING btree (lecture_id, is_deleted);
CREATE INDEX idx_mcqs_subject ON public.mcqs USING btree (subject_id, is_deleted);
CREATE INDEX idx_reactions_lecture ON public.reactions USING btree (lecture_id);
CREATE INDEX idx_reactions_user ON public.reactions USING btree (user_id);
CREATE INDEX idx_progress_user ON public.student_progress USING btree (user_id);
CREATE INDEX idx_student_progress_lecture ON public.student_progress USING btree (lecture_id);
CREATE INDEX idx_subjects_active ON public.subjects USING btree (is_active, is_deleted, order_index);
CREATE INDEX idx_subjects_updated_by ON public.subjects USING btree (updated_by);

-- Functions
CREATE OR REPLACE FUNCTION public.bump_data_version()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  update public.app_meta
    set version_num = coalesce(version_num, 0) + 1
      where key = 'data_version';
        return null;
        end;
        $function$;

CREATE OR REPLACE FUNCTION public.bump_subjects_version()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  update public.app_meta
    set version_num = coalesce(version_num, 0) + 1
      where key = 'data_version';
        return null;
        end;
        $function$;

CREATE OR REPLACE FUNCTION public.get_users_count()
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case
    when public.is_super_admin() then (select count(*) from public.profiles)
    else null
  end;
$function$;

CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
                                                                                                                                                                      BEGIN
                                                                                                                                                                        INSERT INTO public.profiles (id, full_name, role)
                                                                                                                                                                          VALUES (
                                                                                                                                                                              NEW.id,
                                                                                                                                                                                  COALESCE(NEW.raw_user_meta_data->>'full_name', 'طالب'),
                                                                                                                                                                                      'student'
                                                                                                                                                                                        );
                                                                                                                                                                                          RETURN NEW;
                                                                                                                                                                                          END;
                                                                                                                                                                                          $function$;

CREATE OR REPLACE FUNCTION public.is_leader_or_super_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce(
    (select p.role = 'leader' or coalesce(p.is_super_admin, false)
     from public.profiles p
     where p.id = (select auth.uid())),
    false
  );
$function$;

CREATE OR REPLACE FUNCTION public.is_super_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce(
    (select p.is_super_admin from public.profiles p where p.id = (select auth.uid())),
    false
  );
$function$;

-- Triggers on public tables
CREATE TRIGGER trg_bump_lectures AFTER INSERT OR DELETE OR UPDATE ON public.lectures FOR EACH STATEMENT EXECUTE FUNCTION bump_data_version();
CREATE TRIGGER trg_bump_subjects AFTER INSERT OR DELETE OR UPDATE ON public.subjects FOR EACH STATEMENT EXECUTE FUNCTION bump_data_version();

-- Row level security
alter table public.app_meta enable row level security;
alter table public.comments enable row level security;
alter table public.exams enable row level security;
alter table public.flashcards enable row level security;
alter table public.lectures enable row level security;
alter table public.link_reports enable row level security;
alter table public.mcqs enable row level security;
alter table public.profiles enable row level security;
alter table public.reactions enable row level security;
alter table public.student_progress enable row level security;
alter table public.subjects enable row level security;
alter table public.wrong_answers enable row level security;

-- Policies (public and storage)
create policy "Read app_meta" on public.app_meta as permissive for select to anon,authenticated
  using (true);
create policy "Leaders pin comments" on public.comments as permissive for update to authenticated
  using (is_leader_or_super_admin())
  with check (is_leader_or_super_admin());
create policy "Leaders read raw comments" on public.comments as permissive for select to authenticated
  using (is_leader_or_super_admin());
create policy "Students add comments" on public.comments as permissive for insert to authenticated
  with check ((( SELECT auth.uid() AS uid) = user_id));
create policy "Users delete own comments" on public.comments as permissive for delete to authenticated
  using (((( SELECT auth.uid() AS uid) = user_id) OR is_leader_or_super_admin()));
create policy "Anyone can view exams" on public.exams as permissive for select to public
  using (true);
create policy "Leaders can delete exams" on public.exams as permissive for delete to authenticated
  using (is_leader_or_super_admin());
create policy "Leaders can insert exams" on public.exams as permissive for insert to authenticated
  with check (is_leader_or_super_admin());
create policy "Leaders manage flashcards" on public.flashcards as permissive for all to authenticated
  using (is_leader_or_super_admin())
  with check (is_leader_or_super_admin());
create policy "Public read active flashcards" on public.flashcards as permissive for select to anon,authenticated
  using ((is_deleted = false));
create policy "Leaders manage lectures" on public.lectures as permissive for all to authenticated
  using (is_leader_or_super_admin())
  with check (is_leader_or_super_admin());
create policy "Public read active lectures" on public.lectures as permissive for select to anon,authenticated
  using ((is_deleted = false));
create policy "Leaders manage reports" on public.link_reports as permissive for all to authenticated
  using (is_leader_or_super_admin())
  with check (is_leader_or_super_admin());
create policy "Students report broken links" on public.link_reports as permissive for insert to authenticated
  with check ((reported_by = ( SELECT auth.uid() AS uid)));
create policy "Leaders manage mcqs" on public.mcqs as permissive for all to authenticated
  using (is_leader_or_super_admin())
  with check (is_leader_or_super_admin());
create policy "Public read active mcqs" on public.mcqs as permissive for select to anon,authenticated
  using ((is_deleted = false));
create policy "Profiles readable by owner leader or super admin" on public.profiles as permissive for select to authenticated
  using (((id = ( SELECT auth.uid() AS uid)) OR is_leader_or_super_admin()));
create policy "Profiles updatable by super admin" on public.profiles as permissive for update to authenticated
  using (is_super_admin())
  with check (is_super_admin());
create policy "Users manage own reactions" on public.reactions as permissive for all to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id))
  with check ((( SELECT auth.uid() AS uid) = user_id));
create policy "Users manage own progress" on public.student_progress as permissive for all to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id))
  with check ((( SELECT auth.uid() AS uid) = user_id));
create policy "Leaders manage subjects" on public.subjects as permissive for all to authenticated
  using (is_leader_or_super_admin())
  with check (is_leader_or_super_admin());
create policy "Public read active subjects" on public.subjects as permissive for select to anon,authenticated
  using ((is_deleted = false));
create policy "Users manage own wrong answers" on public.wrong_answers as permissive for all to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id))
  with check ((( SELECT auth.uid() AS uid) = user_id));
create policy "Allow public reads" on storage.objects as permissive for select to anon,authenticated
  using ((bucket_id = 'lectures-bucket'::text));
create policy "Leaders delete lecture files" on storage.objects as permissive for delete to authenticated
  using (((bucket_id = 'lectures-bucket'::text) AND is_leader_or_super_admin()));
create policy "Leaders update lecture files" on storage.objects as permissive for update to authenticated
  using (((bucket_id = 'lectures-bucket'::text) AND is_leader_or_super_admin()))
  with check (((bucket_id = 'lectures-bucket'::text) AND is_leader_or_super_admin()));
create policy "Leaders upload lecture files" on storage.objects as permissive for insert to authenticated
  with check (((bucket_id = 'lectures-bucket'::text) AND is_leader_or_super_admin()));

-- Comments view (intentionally security definer; see docs/INFRASTRUCTURE.md)
create view public.public_comments_view as
 SELECT c.id,
    c.lecture_id,
    c.content,
    c.is_pinned,
    c.is_anonymous,
    c.created_at,
        CASE
            WHEN c.is_anonymous THEN NULL::uuid
            ELSE c.user_id
        END AS visible_user_id,
        CASE
            WHEN c.is_anonymous THEN 'طالب مجهول'::text
            ELSE COALESCE(p.full_name, 'طالب'::text)
        END AS display_name
   FROM comments c
     LEFT JOIN profiles p ON p.id = c.user_id;

-- Table and view grants for API roles
grant select on public.app_meta to anon;
grant select on public.app_meta to authenticated;
grant references, trigger, truncate on public.app_meta to service_role;
grant select on public.comments to anon;
grant delete, insert, select, update on public.comments to authenticated;
grant references, trigger, truncate on public.comments to service_role;
grant select on public.exams to anon;
grant delete, insert, select on public.exams to authenticated;
grant references, trigger, truncate on public.exams to service_role;
grant select on public.flashcards to anon;
grant delete, insert, select, update on public.flashcards to authenticated;
grant references, trigger, truncate on public.flashcards to service_role;
grant select on public.lectures to anon;
grant delete, insert, select, update on public.lectures to authenticated;
grant references, trigger, truncate on public.lectures to service_role;
grant select on public.link_reports to anon;
grant delete, insert, select, update on public.link_reports to authenticated;
grant references, trigger, truncate on public.link_reports to service_role;
grant select on public.mcqs to anon;
grant delete, insert, select, update on public.mcqs to authenticated;
grant references, trigger, truncate on public.mcqs to service_role;
grant select, update on public.profiles to authenticated;
grant references, trigger, truncate on public.profiles to service_role;
grant select on public.public_comments_view to anon;
grant select on public.public_comments_view to authenticated;
grant references, trigger, truncate on public.public_comments_view to service_role;
grant select on public.reactions to anon;
grant delete, insert, select, update on public.reactions to authenticated;
grant references, trigger, truncate on public.reactions to service_role;
grant select on public.student_progress to anon;
grant delete, insert, select, update on public.student_progress to authenticated;
grant references, trigger, truncate on public.student_progress to service_role;
grant select on public.subjects to anon;
grant delete, insert, select, update on public.subjects to authenticated;
grant references, trigger, truncate on public.subjects to service_role;
grant delete, insert, select, update on public.wrong_answers to authenticated;
grant references, trigger, truncate on public.wrong_answers to service_role;

-- Function execute grants
grant execute on function public.bump_data_version() to postgres;
grant execute on function public.bump_subjects_version() to postgres;
grant execute on function public.get_users_count() to authenticated;
grant execute on function public.get_users_count() to postgres;
grant execute on function public.handle_new_user() to postgres;
grant execute on function public.is_leader_or_super_admin() to authenticated;
grant execute on function public.is_leader_or_super_admin() to postgres;
grant execute on function public.is_super_admin() to authenticated;
grant execute on function public.is_super_admin() to postgres;

-- Storage bucket configuration (file contents are backed up separately)
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types) values ('lectures-bucket','lectures-bucket',true,52428800,array['application/pdf']) on conflict (id) do nothing;

-- Auth trigger to recreate in a fresh project (auth schema is managed by Supabase)
-- CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- Seed required by the app
insert into public.app_meta (key, version_num) values ('data_version', 1) on conflict (key) do nothing;
