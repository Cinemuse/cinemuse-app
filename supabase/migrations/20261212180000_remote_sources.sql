-- Private per-source scripts run on the device instead of being compiled into
-- the public app. Each script belongs to an entry in `server_addresses`
-- (keeping every address and display name in one place) and has a `kind` so
-- the same table can hold stream sources, review readers, schedules, etc.
-- Scripts are entered by hand in the Supabase dashboard or via private server
-- tooling, never in public migrations.

create table public.remote_sources (
  address_key text not null references public.server_addresses(key) on delete cascade,
  kind text not null check (kind ~ '^[a-z][a-z0-9_]*$'),
  categories text[] not null default '{}',
  script text not null check (length(trim(script)) > 0),
  enabled boolean not null default true,
  updated_at timestamptz not null default now(),
  primary key (address_key, kind)
);

alter table public.remote_sources enable row level security;

create policy "Signed-in users read remote sources"
  on public.remote_sources
  for select
  to authenticated
  using (true);

grant select on table public.remote_sources to authenticated;
