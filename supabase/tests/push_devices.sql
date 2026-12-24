-- Local DB check for push notifications (migration
-- 20261224170000_push_devices): a user reaches only their own devices and
-- can't write what the server sent; each release and version is claimed
-- once; dropped shows are left out; the cron job calls nothing without the
-- Vault secret or a device.
--
-- Run on the local stack (safe to run again, everything is rolled back):
--   docker exec -i supabase_db_cinemuse-app psql -U postgres -v ON_ERROR_STOP=1 < supabase/tests/push_devices.sql
-- Any failed check stops with an error; success prints "push_devices: ok".

begin;

delete from public.push_devices;
delete from public.upcoming_agenda_cache;

insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-0000000000a1', 'push-a@test.local'),
  ('00000000-0000-4000-8000-0000000000b2', 'push-b@test.local');

-- What comes out: a show, a dropped show, a film, a full season.
insert into public.upcoming_agenda_cache (tmdb_id, media_type, release_date, event_data) values
  (1, 'tv', '2026-12-24', '{"series_name": "Bear", "episodes": [
    {"season_number": 3, "episode_number": 3, "air_date": "2026-12-17"},
    {"season_number": 3, "episode_number": 4, "air_date": "2026-12-24"},
    {"season_number": 3, "episode_number": 5, "air_date": null}]}'),
  (2, 'tv', '2026-12-24', '{"series_name": "Dropped", "episodes": [
    {"season_number": 1, "episode_number": 1, "air_date": "2026-12-24"}]}'),
  (3, 'movie', '2026-12-24', '{"title": "Film"}'),
  (4, 'tv', '2026-12-25', '{"series_name": "Season", "episodes": [
    {"season_number": 2, "episode_number": 1, "air_date": "2026-12-25"},
    {"season_number": 2, "episode_number": 2, "air_date": "2026-12-25"}]}'),
  (5, 'tv', '2026-12-24', '{"series_name": "No episodes"}');

insert into public.watch_history (user_id, tmdb_id, media_type, status) values
  ('00000000-0000-4000-8000-0000000000a1', 1, 'tv', 'watching'),
  ('00000000-0000-4000-8000-0000000000a1', 2, 'tv', 'dropped'),
  ('00000000-0000-4000-8000-0000000000a1', 5, 'tv', 'watching'),
  ('00000000-0000-4000-8000-0000000000b2', 4, 'tv', 'watching');
-- The dropped show is on a list too, the film only on a list.
insert into public.list_items (list_id, tmdb_id, media_type, sort_order)
select l.id, t.id, t.kind::public.media_kind, t.id
from (select id from public.lists
      where user_id = '00000000-0000-4000-8000-0000000000a1' limit 1) l,
  (values (1, 'tv'), (2, 'tv'), (3, 'movie')) t (id, kind);

set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-0000000000b2","role":"authenticated"}', true);
insert into public.push_devices (token, platform, language, agenda_on, updates_on)
values ('b-web', 'web', 'en', true, false);

select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-0000000000a1","role":"authenticated"}', true);
insert into public.push_devices (token, platform, language, agenda_on, updates_on)
values ('a-phone', 'android', 'it', false, true), ('a-web', 'web', 'en', true, true);
-- The app's save: the same device again, with a switch changed.
insert into public.push_devices (token, platform, language, agenda_on, updates_on)
values ('a-phone', 'android', 'it', true, true)
on conflict (token) do update set token = excluded.token,
  platform = excluded.platform, language = excluded.language,
  agenda_on = excluded.agenda_on, updates_on = excluded.updates_on;

do $$
declare
  err text;
begin
  assert (select array_agg(token order by token) from public.push_devices)
         = array['a-phone', 'a-web'], 'a user sees another user''s device';
  delete from public.push_devices where token = 'b-web';
  assert not found, 'a user can delete another user''s device';
  begin
    update public.push_devices set agenda_sent_on = '2026-12-24';
  exception when insufficient_privilege then err := 'denied';
  end;
  assert err = 'denied', 'a user can write agenda_sent_on';
  err := null;
  begin
    insert into public.push_devices (token, platform, language, user_id)
    values ('x', 'web', 'en', '00000000-0000-4000-8000-0000000000b2');
  exception when insufficient_privilege then err := 'denied';
  end;
  assert err = 'denied', 'a user can add a device for someone else';
  err := null;
  begin
    perform public.claim_agenda_pushes('2026-12-24');
  exception when insufficient_privilege then err := 'denied';
  end;
  assert err = 'denied', 'a user can claim the agenda messages';
  err := null;
  begin
    perform public.claim_update_pushes('v1');
  exception when insufficient_privilege then err := 'denied';
  end;
  assert err = 'denied', 'a user can claim the update messages';
end $$;

reset role;
set local role anon;
do $$
declare
  err text;
begin
  begin
    perform 1 from public.push_devices;
  exception when insufficient_privilege then err := 'denied';
  end;
  assert err = 'denied', 'a signed-out visitor can read push_devices';
end $$;

reset role;
set local role service_role;

create temp table today as select * from public.claim_agenda_pushes('2026-12-24');
create temp table tomorrow as select * from public.claim_agenda_pushes('2026-12-25');

do $$
begin
  assert (select array_agg(token order by token) from today)
         = array['a-phone', 'a-web'], 'the wrong devices were told about today';
  assert (select releases from today where token = 'a-phone') = '[
      {"tmdb_id": 1, "media_type": "tv", "title": "Bear", "season": 3, "episode": 4, "episodes": 1},
      {"tmdb_id": 3, "media_type": "movie", "title": "Film", "season": null, "episode": null, "episodes": 1}
    ]'::jsonb, 'the wrong releases';
  assert not exists (select 1 from public.claim_agenda_pushes('2026-12-25')),
    'the same day was claimed twice';
  assert (select array_agg(token) from tomorrow) = array['b-web'],
    'the wrong devices were told about tomorrow';
  assert (select releases -> 0 from tomorrow)
         @> '{"season": 2, "episode": 1, "episodes": 2}', 'a season is not one line';

  -- The first time only notes the version; the next one is told, once.
  assert not exists (select 1 from public.claim_update_pushes('v2.2.0')),
    'a new device was told about the version it has';
  assert (select array_agg(token || ' ' || previous order by token)
          from public.claim_update_pushes('v2.3.0'))
         = array['a-phone v2.2.0', 'a-web v2.2.0'], 'the new version was not told';
  assert not exists (select 1 from public.claim_update_pushes('v2.3.0')),
    'the same version was claimed twice';
end $$;

reset role;

-- The cron job: nothing without the Vault secret or a device.
do $$
declare
  cmd text := (select command from cron.job where jobname = 'send-notifications');
  before bigint := (select count(*) from net.http_request_queue);
begin
  execute cmd;
  assert (select count(*) from net.http_request_queue) = before,
    'the cron job called out without the project_url secret';
  perform vault.create_secret('http://127.0.0.1:9', 'project_url');
  execute cmd;
  assert (select url from net.http_request_queue order by id desc limit 1)
         = 'http://127.0.0.1:9/functions/v1/send-notifications',
    'the cron job called the wrong URL';
  delete from public.push_devices;
  execute cmd;
  assert (select count(*) from net.http_request_queue) = before + 1,
    'the cron job called out with no device';
end $$;

-- Deleting a user deletes their devices.
insert into public.push_devices (token, user_id, platform, language)
values ('a-phone', '00000000-0000-4000-8000-0000000000a1', 'android', 'it');
delete from auth.users where id = '00000000-0000-4000-8000-0000000000a1';
do $$
begin
  assert not exists (select 1 from public.push_devices), 'a deleted user keeps a device';
end $$;

select 'push_devices: ok';

rollback;
