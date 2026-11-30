begin;

alter table public.useful_services
  add column image_path text;

insert into storage.buckets (
  id, name, public, file_size_limit, allowed_mime_types
)
values (
  'service-media',
  'service-media',
  true,
  10485760,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update set
  name = excluded.name,
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy "Public service media is readable" on storage.objects for select
using (bucket_id = 'service-media');

create policy "Admins upload service media" on storage.objects for insert
to authenticated
with check (bucket_id = 'service-media' and public.has_admin_role());

create policy "Admins update service media" on storage.objects for update
to authenticated
using (bucket_id = 'service-media' and public.has_admin_role())
with check (bucket_id = 'service-media' and public.has_admin_role());

create policy "Admins delete service media" on storage.objects for delete
to authenticated
using (bucket_id = 'service-media' and public.has_admin_role());

commit;
