-- Daily reports table for report_tares web app
create table if not exists public.report_eng (
  id text primary key,
  created_date timestamptz not null default now(),
  pic text,
  report_items jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists report_eng_created_date_idx
  on public.report_eng (created_date desc);

alter table public.report_eng enable row level security;

create policy "Allow public read access"
  on public.report_eng
  for select
  using (true);

create policy "Allow public insert access"
  on public.report_eng
  for insert
  with check (true);

create policy "Allow public update access"
  on public.report_eng
  for update
  using (true);

create policy "Allow public delete access"
  on public.report_eng
  for delete
  using (true);
