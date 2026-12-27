alter table public.lectures
  add column if not exists owner_only boolean not null default false;

create index if not exists lectures_owner_only_idx
  on public.lectures (owner_only)
  where owner_only = true;

-- Lectures: public content stays public; owner-only content is visible and
-- manageable only by the مالك. Leaders keep managing ordinary content.
drop policy if exists "Public read active lectures" on public.lectures;
drop policy if exists "Leaders manage lectures" on public.lectures;

create policy "Public read active lectures"
  on public.lectures for select to anon, authenticated
  using (is_deleted = false and owner_only = false);

create policy "Leaders read ordinary lectures"
  on public.lectures for select to authenticated
  using (public.is_leader_or_super_admin() and owner_only = false);

create policy "Owner reads all lectures"
  on public.lectures for select to authenticated
  using (public.is_super_admin());

create policy "Leaders insert ordinary lectures"
  on public.lectures for insert to authenticated
  with check (public.is_leader_or_super_admin() and owner_only = false);

create policy "Owner inserts lectures"
  on public.lectures for insert to authenticated
  with check (public.is_super_admin());

create policy "Leaders update ordinary lectures"
  on public.lectures for update to authenticated
  using (public.is_leader_or_super_admin() and owner_only = false)
  with check (public.is_leader_or_super_admin() and owner_only = false);

create policy "Owner updates lectures"
  on public.lectures for update to authenticated
  using (public.is_super_admin())
  with check (public.is_super_admin());

create policy "Leaders delete ordinary lectures"
  on public.lectures for delete to authenticated
  using (public.is_leader_or_super_admin() and owner_only = false);

create policy "Owner deletes lectures"
  on public.lectures for delete to authenticated
  using (public.is_super_admin());

-- Questions and cards inherit the visibility of their lecture.
drop policy if exists "Public read active mcqs" on public.mcqs;
drop policy if exists "Leaders manage mcqs" on public.mcqs;

create policy "Public read active mcqs"
  on public.mcqs for select to anon, authenticated
  using (
    is_deleted = false
    and exists (
      select 1 from public.lectures l
      where l.id = mcqs.lecture_id and l.owner_only = false
    )
  );

create policy "Leaders manage ordinary mcqs"
  on public.mcqs for all to authenticated
  using (
    public.is_leader_or_super_admin()
    and exists (
      select 1 from public.lectures l
      where l.id = mcqs.lecture_id and l.owner_only = false
    )
  )
  with check (
    public.is_leader_or_super_admin()
    and exists (
      select 1 from public.lectures l
      where l.id = mcqs.lecture_id and l.owner_only = false
    )
  );

create policy "Owner manages mcqs"
  on public.mcqs for all to authenticated
  using (public.is_super_admin())
  with check (public.is_super_admin());

drop policy if exists "Public read active flashcards" on public.flashcards;
drop policy if exists "Leaders manage flashcards" on public.flashcards;

create policy "Public read active flashcards"
  on public.flashcards for select to anon, authenticated
  using (
    is_deleted = false
    and exists (
      select 1 from public.lectures l
      where l.id = flashcards.lecture_id and l.owner_only = false
    )
  );

create policy "Leaders manage ordinary flashcards"
  on public.flashcards for all to authenticated
  using (
    public.is_leader_or_super_admin()
    and exists (
      select 1 from public.lectures l
      where l.id = flashcards.lecture_id and l.owner_only = false
    )
  )
  with check (
    public.is_leader_or_super_admin()
    and exists (
      select 1 from public.lectures l
      where l.id = flashcards.lecture_id and l.owner_only = false
    )
  );

create policy "Owner manages flashcards"
  on public.flashcards for all to authenticated
  using (public.is_super_admin())
  with check (public.is_super_admin());

-- Comments on owner-only lectures must not leak through the public view or
-- through leader moderation access.
create or replace view public.public_comments_view as
select
  c.id,
  c.lecture_id,
  c.content,
  c.is_pinned,
  c.is_anonymous,
  c.created_at,
  case when c.is_anonymous then null::uuid else c.user_id end as visible_user_id,
  case when c.is_anonymous then 'طالب مجهول'::text else coalesce(p.full_name, 'طالب'::text) end as display_name
from public.comments c
left join public.profiles p on p.id = c.user_id
where not exists (
  select 1 from public.lectures l
  where l.id = c.lecture_id and l.owner_only = true
);

drop policy if exists "Students add comments" on public.comments;
create policy "Students add comments"
  on public.comments for insert to authenticated
  with check (
    (select auth.uid()) = user_id
    and (
      public.is_super_admin()
      or not exists (
        select 1 from public.lectures l
        where l.id = comments.lecture_id and l.owner_only = true
      )
    )
  );

drop policy if exists "Leaders read raw comments" on public.comments;
create policy "Leaders read raw comments"
  on public.comments for select to authenticated
  using (
    public.is_super_admin()
    or (
      public.is_leader_or_super_admin()
      and not exists (
        select 1 from public.lectures l
        where l.id = comments.lecture_id and l.owner_only = true
      )
    )
  );

drop policy if exists "Leaders pin comments" on public.comments;
create policy "Leaders pin comments"
  on public.comments for update to authenticated
  using (
    public.is_super_admin()
    or (
      public.is_leader_or_super_admin()
      and not exists (
        select 1 from public.lectures l
        where l.id = comments.lecture_id and l.owner_only = true
      )
    )
  )
  with check (
    public.is_super_admin()
    or (
      public.is_leader_or_super_admin()
      and not exists (
        select 1 from public.lectures l
        where l.id = comments.lecture_id and l.owner_only = true
      )
    )
  );

drop policy if exists "Users delete own comments" on public.comments;
create policy "Users delete own comments"
  on public.comments for delete to authenticated
  using (
    public.is_super_admin()
    or (
      ((select auth.uid()) = user_id or public.is_leader_or_super_admin())
      and not exists (
        select 1 from public.lectures l
        where l.id = comments.lecture_id and l.owner_only = true
      )
    )
  );

-- Private PDFs live in a non-public bucket and are opened with signed URLs.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('owner-private', 'owner-private', false, 52428800, array['application/pdf'])
on conflict (id) do update
set public = false,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Owner manages private files" on storage.objects;
create policy "Owner manages private files"
  on storage.objects for all to authenticated
  using (bucket_id = 'owner-private' and public.is_super_admin())
  with check (bucket_id = 'owner-private' and public.is_super_admin());
