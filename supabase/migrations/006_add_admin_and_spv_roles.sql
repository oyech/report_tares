-- Elevated profiles can access reports and PIC names from every work area.
-- Roles must be assigned by a trusted operator through SQL/Dashboard only.
alter table public.profiles
  add column if not exists role text not null default 'user';

alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles
  add constraint profiles_role_check check (role in ('user', 'spv', 'admin'));

create or replace function public.current_user_role()
returns text
language sql
stable
security definer set search_path = ''
as $$
  select coalesce(role, 'user') from public.profiles where id = auth.uid()
$$;

revoke all on function public.current_user_role() from public;
grant execute on function public.current_user_role() to authenticated;

-- Bootstrap the requested administrator account. This is intentionally done
-- in a trusted migration, never from the Flutter client.
update public.profiles
set role = 'admin'
where lower(display_name) = 'solehudin';

drop policy if exists "Area members can read profiles" on public.profiles;
create policy "Area members can read profiles"
  on public.profiles for select to authenticated
  using (
    id = auth.uid()
    or public.current_user_role() in ('admin', 'spv')
    or area_kerja = public.current_area_kerja()
  );

drop policy if exists "Area members can read reports" on public.report_eng;
create policy "Area members can read reports"
  on public.report_eng for select to authenticated
  using (
    public.current_user_role() in ('admin', 'spv')
    or area_kerja = public.current_area_kerja()
  );

drop policy if exists "Area members can update reports" on public.report_eng;
create policy "Area members can update reports"
  on public.report_eng for update to authenticated
  using (
    public.current_user_role() = 'admin'
    or area_kerja = public.current_area_kerja()
  )
  with check (
    public.current_user_role() = 'admin'
    or area_kerja = public.current_area_kerja()
  );

drop policy if exists "Area members can delete reports" on public.report_eng;
create policy "Area members can delete reports"
  on public.report_eng for delete to authenticated
  using (
    public.current_user_role() = 'admin'
    or area_kerja = public.current_area_kerja()
  );

-- After creating the accounts through the app, assign their roles with:
-- update public.profiles set role = 'admin' where lower(display_name) = 'admin';
-- update public.profiles set role = 'spv' where lower(display_name) = 'spv';
