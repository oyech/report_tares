-- Prevent client sessions from changing their own role. Role changes must be
-- performed by a trusted database administrator or server-side service role.
revoke update on table public.profiles from authenticated;
grant update (area_kerja) on table public.profiles to authenticated;
