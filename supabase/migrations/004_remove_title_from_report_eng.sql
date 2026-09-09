-- Area kerja replaces the former report title and is tied to the signed-in
-- user's profile through the RLS policies created in migration 002.
alter table public.report_eng
  drop column if exists title;
