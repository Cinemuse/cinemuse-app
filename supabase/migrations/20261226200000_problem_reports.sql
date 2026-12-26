-- "Report a problem": what a user sends from the app, and the folder for the
-- screenshots. Users only send: nobody reads a report from the app, not even
-- their own. They are read in the dashboard.

create table public.problem_reports (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  message text check (char_length(message) <= 4000),
  -- What the player's error screen showed; empty from Settings.
  title text check (char_length(title) <= 500),
  error text check (char_length(error) <= 2000),
  app_version text not null check (char_length(app_version) <= 100),
  device text not null check (char_length(device) <= 500),
  -- The last lines of the app's log, with every link cut to its site.
  log text not null default '' check (char_length(log) <= 100000),
  -- The picture's path in the problem-reports folder.
  screenshot text check (char_length(screenshot) <= 200),
  constraint problem_reports_says_something
    check (coalesce(message, '') <> '' or coalesce(error, '') <> '')
);

create index problem_reports_user_id_idx on public.problem_reports (user_id);

alter table public.problem_reports enable row level security;

create policy "Users send own problem reports" on public.problem_reports
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

revoke all on table public.problem_reports from public, anon, authenticated;
grant insert (message, title, error, app_version, device, log, screenshot)
  on table public.problem_reports to authenticated;
grant all on table public.problem_reports to service_role;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('problem-reports', 'problem-reports', false, 5242880,
  array['image/png', 'image/jpeg', 'image/webp']);

create policy "Users send own problem screenshots" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'problem-reports'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
