-- User profile and area-based access control.
-- Run 001 first, then this migration in the new Supabase project's SQL editor.

-- Compatibility for projects where migration 001 previously created the
-- table under its old name.
do $$
begin
  if to_regclass('public.report_eng') is null
     and to_regclass('public.daily_reports') is not null then
    alter table public.daily_reports rename to report_eng;
  end if;
end
$$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  area_kerja text not null,
  created_at timestamptz not null default now(),
  constraint profiles_display_name_not_blank check (length(trim(display_name)) >= 3),
  constraint profiles_area_kerja_not_blank check (length(trim(area_kerja)) > 0)
);

alter table public.profiles enable row level security;

drop policy if exists "Users can read own profile" on public.profiles;
create policy "Users can read own profile"
  on public.profiles for select
  to authenticated
  using (id = auth.uid());

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, area_kerja)
  values (
    new.id,
    trim(coalesce(new.raw_user_meta_data ->> 'display_name', '')),
    trim(coalesce(new.raw_user_meta_data ->> 'area_kerja', ''))
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

alter table public.report_eng
  add column if not exists user_id uuid references auth.users(id) on delete cascade,
  add column if not exists area_kerja text;

create index if not exists report_eng_area_kerja_idx
  on public.report_eng (area_kerja, created_date desc);

drop policy if exists "Allow public read access" on public.report_eng;
drop policy if exists "Allow public insert access" on public.report_eng;
drop policy if exists "Allow public update access" on public.report_eng;
drop policy if exists "Allow public delete access" on public.report_eng;

create or replace function public.current_area_kerja()
returns text
language sql
stable
security definer set search_path = ''
as $$
  select area_kerja from public.profiles where id = auth.uid()
$$;

revoke all on function public.current_area_kerja() from public;
grant execute on function public.current_area_kerja() to authenticated;

drop policy if exists "Area members can read reports" on public.report_eng;
create policy "Area members can read reports"
  on public.report_eng for select
  to authenticated
  using (area_kerja = public.current_area_kerja());

drop policy if exists "Area members can create reports" on public.report_eng;
create policy "Area members can create reports"
  on public.report_eng for insert
  to authenticated
  with check (
    user_id = auth.uid()
    and area_kerja = public.current_area_kerja()
  );

drop policy if exists "Area members can update reports" on public.report_eng;
create policy "Area members can update reports"
  on public.report_eng for update
  to authenticated
  using (area_kerja = public.current_area_kerja())
  with check (area_kerja = public.current_area_kerja());

drop policy if exists "Area members can delete reports" on public.report_eng;
create policy "Area members can delete reports"
  on public.report_eng for delete
  to authenticated
  using (area_kerja = public.current_area_kerja());
