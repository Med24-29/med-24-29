-- Fix profiles RLS without breaking the platform.
--
-- The previous "Read own profile" policy queried public.profiles from inside
-- a policy on public.profiles. Enabling RLS therefore caused infinite
-- recursion, and every other policy that checks the leader role through
-- profiles failed with it.
--
-- This migration replaces the overlapping policies with non-recursive ones:
-- students can read only their own profile, leaders and super admins can
-- read profiles, and only super admins can update profiles.

drop policy if exists "Only super admin can update roles" on public.profiles;
drop policy if exists "Read own profile" on public.profiles;
drop policy if exists "Read own profile or super admin" on public.profiles;
drop policy if exists "Super admin can update profiles" on public.profiles;
drop policy if exists "Users can view own profile" on public.profiles;

create or replace function public.is_leader_or_super_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select p.role = 'leader' or coalesce(p.is_super_admin, false)
     from public.profiles p
     where p.id = (select auth.uid())),
    false
  );
$$;
revoke all on function public.is_leader_or_super_admin() from public;
grant execute on function public.is_leader_or_super_admin() to authenticated;

create policy "Profiles readable by owner leader or super admin"
on public.profiles
for select
to authenticated
using (
  id = (select auth.uid())
  or public.is_leader_or_super_admin()
);

create policy "Profiles updatable by super admin"
on public.profiles
for update
to authenticated
using (public.is_super_admin())
with check (public.is_super_admin());

revoke all on table public.profiles from anon;
revoke insert, delete, truncate, references, trigger on table public.profiles from authenticated;
grant select, update on table public.profiles to authenticated;

alter table public.profiles enable row level security;
