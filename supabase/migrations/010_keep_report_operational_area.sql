-- `All Area` is an account access scope, never a report location.
alter table public.report_eng
  drop constraint if exists report_eng_operational_area_check;
alter table public.report_eng
  add constraint report_eng_operational_area_check
  check (area_kerja <> 'All Area');

drop policy if exists "Area members can create reports" on public.report_eng;
create policy "Area members can create reports"
  on public.report_eng for insert to authenticated
  with check (
    user_id = auth.uid()
    and (
      public.current_user_role() in ('admin', 'spv')
      or area_kerja = public.current_area_kerja()
    )
    and area_kerja <> 'All Area'
  );
