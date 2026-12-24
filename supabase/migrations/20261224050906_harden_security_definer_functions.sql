-- Harden security-definer functions and the public comments view.
--
-- Trigger functions should not be callable through the API, the user count
-- is only for the super admin, and the comments view is read-only for
-- clients. The view intentionally remains security definer so anonymous
-- comments stay masked while display names can still be shown.

alter function public.bump_data_version() set search_path = '';
alter function public.bump_subjects_version() set search_path = '';
alter function public.handle_new_user() set search_path = '';

create or replace function public.get_users_count()
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when public.is_super_admin() then (select count(*) from public.profiles)
    else null
  end;
$$;

revoke all on function public.bump_data_version() from public, anon, authenticated;
revoke all on function public.bump_subjects_version() from public, anon, authenticated;
revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.get_users_count() from public, anon;
grant execute on function public.get_users_count() to authenticated;
revoke all on function public.is_super_admin() from public, anon;
grant execute on function public.is_super_admin() to authenticated;

revoke insert, update, delete, truncate, references, trigger on table public.public_comments_view from anon, authenticated;
grant select on table public.public_comments_view to anon, authenticated;
