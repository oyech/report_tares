-- Allow users to change their own work area and discover other registered
-- users in the same area for PIC selection.
drop policy if exists "Users can read own profile" on public.profiles;
drop policy if exists "Area members can read profiles" on public.profiles;
create policy "Area members can read profiles"
  on public.profiles for select
  to authenticated
  using (
    id = auth.uid()
    or area_kerja = public.current_area_kerja()
  );

drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile"
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (
    id = auth.uid()
    and area_kerja in (
      'Tower A', 'Tower B', 'Tower C', 'Tower D', 'Tower E', 'Tower F',
      'Elektronik (NOC)', 'Public Area Sipil', 'Public Area MEP-HVAC', 'Shift'
    )
  );
