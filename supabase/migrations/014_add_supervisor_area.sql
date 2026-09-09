-- Supervisor is an operational area for SPV reports, not an access role.
-- SPV still retains visibility across all report areas through migration 006.
begin;

drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile"
  on public.profiles for update to authenticated
  using (id = auth.uid())
  with check (
    id = auth.uid()
    and (
      area_kerja in (
        'Tower A', 'Tower B', 'Tower C', 'Tower D', 'Tower E', 'Tower F',
        'Elektronik (NOC)', 'Public Area Sipil', 'Public Area MEP-HVAC', 'Shift'
      )
      or (
        area_kerja in ('All Area', 'Supervisor')
        and public.current_user_role() in ('admin', 'spv')
      )
    )
  );

-- Existing supervisors start new reports in their own operational area.
update public.profiles
set area_kerja = 'Supervisor'
where role = 'spv';

-- SPV can maintain their own Supervisor reports even after changing their
-- profile area (for example, back to All Area).
drop policy if exists "SPV can update own Supervisor reports" on public.report_eng;
create policy "SPV can update own Supervisor reports"
  on public.report_eng for update to authenticated
  using (
    public.current_user_role() = 'spv'
    and user_id = auth.uid() and area_kerja = 'Supervisor'
  )
  with check (
    public.current_user_role() = 'spv'
    and user_id = auth.uid() and area_kerja = 'Supervisor'
  );

commit;
