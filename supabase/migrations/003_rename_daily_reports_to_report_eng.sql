-- Compatibility migration for databases that already ran migrations 001/002
-- before the table was renamed.
do $$
begin
  if to_regclass('public.report_eng') is null
     and to_regclass('public.daily_reports') is not null then
    alter table public.daily_reports rename to report_eng;
  end if;
end
$$;

alter index if exists public.daily_reports_created_date_idx
  rename to report_eng_created_date_idx;

alter index if exists public.daily_reports_area_kerja_idx
  rename to report_eng_area_kerja_idx;
