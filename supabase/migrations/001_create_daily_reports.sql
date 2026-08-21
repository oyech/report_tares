-- Daily reports table for report_tares web app
create table if not exists public.daily_reports (
  id text primary key,
  title text not null default '',
  created_date timestamptz not null default now(),
  pic text,
  report_items jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists daily_reports_created_date_idx
  on public.daily_reports (created_date desc);

alter table public.daily_reports enable row level security;

create policy "Allow public read access"
  on public.daily_reports
  for select
  using (true);

create policy "Allow public insert access"
  on public.daily_reports
  for insert
  with check (true);

create policy "Allow public update access"
  on public.daily_reports
  for update
  using (true);

create policy "Allow public delete access"
  on public.daily_reports
  for delete
  using (true);
