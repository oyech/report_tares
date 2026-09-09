-- Assign trusted management roles for the requested accounts.
-- Run this migration after 006_add_admin_and_spv_roles.sql.
update public.profiles
set role = 'admin', area_kerja = 'All Area'
where lower(display_name) = 'iska arina';

update public.profiles
set role = 'spv', area_kerja = 'All Area'
where lower(display_name) in ('darmawan sutiyadi', 'supriyanta');
