-- Local DB check for the status page's file (migration
-- 20261226100000_status_file): a signed-in user reads it and can't write it,
-- a visitor can't read it, the marked account writes that one file only.
--
-- Run on the local stack (safe to run again, everything is rolled back):
--   docker exec -i supabase_db_cinemuse-app psql -U postgres -v ON_ERROR_STOP=1 < supabase/tests/status_file.sql
-- Any failed check stops with an error; success prints "status_file: ok".

begin;

do $$
begin
  assert (select not public from storage.buckets where id = 'status'),
    'the bucket is missing or public';
end $$;

set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-0000000000a1","role":"authenticated","app_metadata":{"status_writer":true}}', true);
insert into storage.objects (bucket_id, name) values ('status', 'status.json');
do $$
declare
  err text;
begin
  update storage.objects set metadata = '{"size": 1}'
    where bucket_id = 'status' and name = 'status.json';
  assert found, 'the marked account can''t replace the file';
  begin
    insert into storage.objects (bucket_id, name) values ('status', 'other.json');
  exception when insufficient_privilege then err := 'denied';
  end;
  assert err = 'denied', 'the marked account can add another file';
end $$;

-- A user who marks themself in the metadata they can change stays a reader.
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-0000000000b2","role":"authenticated","app_metadata":{},"user_metadata":{"status_writer":true}}', true);
do $$
declare
  err text;
begin
  assert (select count(*) from storage.objects where bucket_id = 'status') = 1,
    'a signed-in user can''t read the file';
  update storage.objects set metadata = '{"size": 2}' where bucket_id = 'status';
  assert not found, 'a signed-in user can replace the file';
  begin
    insert into storage.objects (bucket_id, name) values ('status', 'mine.json');
  exception when insufficient_privilege then err := 'denied';
  end;
  assert err = 'denied', 'a signed-in user can add a file';
end $$;

set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);
do $$
begin
  assert (select count(*) from storage.objects where bucket_id = 'status') = 0,
    'a visitor can read the file';
end $$;

reset role;
rollback;
select 'status_file: ok' as result;
