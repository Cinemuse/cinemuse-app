-- Push notifications: the phones and installed web apps that asked for them,
-- and what each one was already sent.

create table public.push_devices (
  -- The device's address at Firebase Cloud Messaging.
  token text primary key check (token <> ''),
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  platform text not null check (platform in ('android', 'web')),
  language text not null check (language in ('en', 'it')),
  agenda_on boolean not null default false,
  updates_on boolean not null default false,
  -- Written only by the server: the last day and version already sent.
  agenda_sent_on date,
  update_sent text
);

create index push_devices_user_id_idx on public.push_devices (user_id);

alter table public.push_devices enable row level security;

create policy "Users manage own push devices" on public.push_devices
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

revoke all on table public.push_devices from public, anon, authenticated;
grant select, delete on table public.push_devices to authenticated;
grant insert (token, platform, language, agenda_on, updates_on),
      update (token, platform, language, agenda_on, updates_on)
  on table public.push_devices to authenticated;
grant all on table public.push_devices to service_role;

-- The devices still to tell about p_day, each with its user's releases of
-- that day: one line per title, shows the user dropped left out. Marked as
-- sent here, in one step, so two runs at once can't both send. A device with
-- nothing out that day is not returned.
create function public.claim_agenda_pushes(p_day date)
  returns table (token text, platform text, language text, releases jsonb)
  language sql
  security invoker
  set search_path = ''
as $$
  with followed as (
    select h.user_id, h.tmdb_id, h.media_type::text as media_type
    from public.watch_history h
    union
    select l.user_id, i.tmdb_id, i.media_type::text
    from public.list_items i
    join public.lists l on l.id = i.list_id
  ),
  out_today as (
    select c.tmdb_id, c.media_type,
      coalesce(c.event_data ->> 'title', c.event_data ->> 'original_title') as title,
      null::integer as season, null::integer as episode, 1 as episodes
    from public.upcoming_agenda_cache c
    where c.media_type = 'movie' and c.release_date = p_day
    union all
    select c.tmdb_id, c.media_type, c.event_data ->> 'series_name',
      (e ->> 'season_number')::integer, min((e ->> 'episode_number')::integer),
      count(*)::integer
    from public.upcoming_agenda_cache c
    cross join lateral jsonb_array_elements(
      case when jsonb_typeof(c.event_data -> 'episodes') = 'array'
        then c.event_data -> 'episodes' else '[]'::jsonb end) e
    where c.media_type = 'tv' and e ->> 'air_date' = p_day::text
    group by c.tmdb_id, c.media_type, c.event_data ->> 'series_name',
      (e ->> 'season_number')::integer
  ),
  per_user as (
    select f.user_id, jsonb_agg(jsonb_build_object(
        'tmdb_id', o.tmdb_id, 'media_type', o.media_type, 'title', o.title,
        'season', o.season, 'episode', o.episode, 'episodes', o.episodes)
      order by o.title, o.tmdb_id) as releases
    from followed f
    join out_today o on o.tmdb_id = f.tmdb_id and o.media_type = f.media_type
    where o.title <> ''
      and not exists (
        select 1 from public.watch_history h
        where h.user_id = f.user_id and h.tmdb_id = f.tmdb_id
          and h.media_type::text = f.media_type and h.status = 'dropped')
    group by f.user_id
  )
  update public.push_devices d
  set agenda_sent_on = p_day
  from per_user u
  where d.user_id = u.user_id
    and d.agenda_on
    and d.agenda_sent_on is distinct from p_day
  returning d.token, d.platform, d.language, u.releases;
$$;

-- The devices to tell about the app's version p_version, marked as sent in
-- the same step. A device seen for the first time only notes the version:
-- it is told from the next one on.
create function public.claim_update_pushes(p_version text)
  returns table (token text, platform text, language text, previous text)
  language sql
  security invoker
  set search_path = ''
as $$
  with due as (
    select d.token, d.update_sent
    from public.push_devices d
    where d.updates_on and d.update_sent is distinct from p_version
    for update
  ),
  marked as (
    update public.push_devices d
    set update_sent = p_version
    from due
    where d.token = due.token
    returning d.token, d.platform, d.language, due.update_sent as previous
  )
  select m.token, m.platform, m.language, m.previous
  from marked m
  where m.previous is not null;
$$;

revoke execute on function public.claim_agenda_pushes(date) from public, anon, authenticated;
revoke execute on function public.claim_update_pushes(text) from public, anon, authenticated;
grant execute on function public.claim_agenda_pushes(date) to service_role;
grant execute on function public.claim_update_pushes(text) to service_role;

-- Every hour; the function itself keeps to the Italian daytime hours.
select cron.schedule('send-notifications', '5 * * * *', $cron$
  select net.http_post(
    url := s.decrypted_secret || '/functions/v1/send-notifications',
    headers := '{"Content-Type": "application/json"}'::jsonb,
    body := '{}'::jsonb,
    timeout_milliseconds := 60000)
  from vault.decrypted_secrets s
  where s.name = 'project_url'
    and exists (select 1 from public.push_devices where agenda_on or updates_on);
$cron$);
