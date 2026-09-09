-- Correct the account name and its name-based login, preserving its user ID.
-- Apply through the Supabase SQL Editor with database administrator access.
begin;

do $$
declare
  target_user_id uuid;
begin
  select id into strict target_user_id
  from auth.users
  where lower(email) in (
    'ikbal.heriyanto@report-tares.app',
    'iqbal.heriyanto@report-tares.app'
  );

  update public.profiles
  set display_name = 'Iqbal Heriyanto'
  where id = target_user_id;

  update auth.users
  set email = 'iqbal.heriyanto@report-tares.app',
      raw_user_meta_data = coalesce(raw_user_meta_data, '{}'::jsonb)
        || jsonb_build_object('display_name', 'Iqbal Heriyanto'),
      updated_at = now()
  where id = target_user_id;

  update auth.identities
  set identity_data = identity_data
        || jsonb_build_object('email', 'iqbal.heriyanto@report-tares.app'),
      updated_at = now()
  where user_id = target_user_id and provider = 'email';
end
$$;

commit;
