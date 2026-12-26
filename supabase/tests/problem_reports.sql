-- Local DB check for "Report a problem" (migration
-- 20261226200000_problem_reports): a signed-in user sends a report and a
-- picture as themself, reads none, can't fill in the server's columns, and
-- can't send an empty report; a visitor sends nothing.
--
-- Run on the local stack (safe to run again, everything is rolled back):
--   docker exec -i supabase_db_cinemuse-app psql -U postgres -v ON_ERROR_STOP=1 < supabase/tests/problem_reports.sql
-- Any failed check stops with an error; success prints "problem_reports: ok".

begin;

insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-0000000000a1', 'report-a@test.local'),
  ('00000000-0000-4000-8000-0000000000b2', 'report-b@test.local');

do $$
begin
  assert (select not public and file_size_limit = 5242880
          from storage.buckets where id = 'problem-reports'),
    'the folder is missing, public or without its size limit';
end $$;

set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-0000000000a1","role":"authenticated"}', true);
insert into public.problem_reports (message, app_version, device)
  values ('No posters', '2.3.0', 'Windows 11');
insert into public.problem_reports (title, error, app_version, device, log)
  values ('Dark', 'Nothing plays', '2.3.0', 'Windows 11', 'a line');
insert into storage.objects (bucket_id, name) values
  ('problem-reports', '00000000-0000-4000-8000-0000000000a1/one.png');

do $$
declare
  err text;
begin
  begin
    perform 1 from public.problem_reports;
  exception when insufficient_privilege then err := 'denied';
  end;
  assert err = 'denied', 'a user can read reports';

  err := null;
  begin
    insert into public.problem_reports (user_id, message, app_version, device)
      values ('00000000-0000-4000-8000-0000000000b2', 'x', '1', 'x');
  exception when insufficient_privilege then err := 'denied';
  end;
  assert err = 'denied', 'a user can send as someone else';

  err := null;
  begin
    insert into public.problem_reports (message, app_version, device)
      values ('', '1', 'x');
  exception when check_violation then err := 'refused';
  end;
  assert err = 'refused', 'an empty report is accepted';

  assert (select count(*) from storage.objects
          where bucket_id = 'problem-reports') = 0,
    'a user can see the pictures';

  err := null;
  begin
    insert into storage.objects (bucket_id, name) values
      ('problem-reports', '00000000-0000-4000-8000-0000000000b2/two.png');
  exception when insufficient_privilege then err := 'denied';
  end;
  assert err = 'denied', 'a user can add a picture to another user''s folder';
end $$;

set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);
do $$
declare
  err text;
begin
  begin
    insert into public.problem_reports (message, app_version, device)
      values ('x', '1', 'x');
  exception when insufficient_privilege then err := 'denied';
  end;
  assert err = 'denied', 'a visitor can send a report';
end $$;

reset role;
do $$
begin
  assert (select count(*) from public.problem_reports
          where user_id = '00000000-0000-4000-8000-0000000000a1') = 2,
    'the reports are not saved under their sender';
  delete from auth.users where id = '00000000-0000-4000-8000-0000000000a1';
  assert (select count(*) from public.problem_reports
          where user_id = '00000000-0000-4000-8000-0000000000a1') = 0,
    'a deleted account leaves its reports behind';
end $$;

rollback;
select 'problem_reports: ok' as result;
