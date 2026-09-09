-- Explicit administrator access to every report, including Shift and reports
-- created by other users. Existing policies for other roles remain in force.
begin;

drop policy if exists "Admins can read all reports" on public.report_eng;
create policy "Admins can read all reports"
  on public.report_eng for select to authenticated
  using (public.current_user_role() = 'admin');

drop policy if exists "Admins can update all reports" on public.report_eng;
create policy "Admins can update all reports"
  on public.report_eng for update to authenticated
  using (public.current_user_role() = 'admin')
  with check (public.current_user_role() = 'admin');

drop policy if exists "Admins can delete all reports" on public.report_eng;
create policy "Admins can delete all reports"
  on public.report_eng for delete to authenticated
  using (public.current_user_role() = 'admin');

commit;
