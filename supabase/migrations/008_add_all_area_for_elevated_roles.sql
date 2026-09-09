-- Admin and SPV may select the special All Area profile value. Ordinary users
-- remain restricted to one operational area.
drop policy if exists "Users can update own profile" on public.profiles;

create policy "Users can update own profile"
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (
    id = auth.uid()
    and (
      area_kerja in (
        'Tower A', 'Tower B', 'Tower C', 'Tower D', 'Tower E', 'Tower F',
        'Elektronik (NOC)', 'Public Area Sipil', 'Public Area MEP-HVAC', 'Shift'
      )
      or (
        area_kerja = 'All Area'
        and public.current_user_role() in ('admin', 'spv')
      )
    )
  );
