-- The status page's file: one small file (status.json) that the daily check
-- replaces every morning, in a private Storage bucket. Signed-in users read
-- it; only an account marked `status_writer` in its app metadata writes it
-- (users can't change their own app metadata).

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('status', 'status', false, 65536, array['application/json']);

create policy "Signed-in users read the status" on storage.objects
  for select to authenticated
  using (bucket_id = 'status');

create policy "The daily check adds the status" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'status' and name = 'status.json'
    and (select auth.jwt() -> 'app_metadata' ->> 'status_writer') = 'true'
  );

create policy "The daily check replaces the status" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'status' and name = 'status.json'
    and (select auth.jwt() -> 'app_metadata' ->> 'status_writer') = 'true'
  )
  with check (
    bucket_id = 'status' and name = 'status.json'
    and (select auth.jwt() -> 'app_metadata' ->> 'status_writer') = 'true'
  );
