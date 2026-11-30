begin;

create table public.app_section_badges (
  category text primary key
    check (category in ('activities', 'discover', 'services')),
  image_path text not null,
  updated_at timestamptz not null default now()
);

alter table public.app_section_badges enable row level security;

create policy "Public section badges are readable"
on public.app_section_badges for select
using (true);

create policy "Admins manage section badges"
on public.app_section_badges for all to authenticated
using (public.has_admin_role())
with check (public.has_admin_role());

grant select on public.app_section_badges to anon, authenticated;
grant insert, update, delete on public.app_section_badges to authenticated;

insert into storage.buckets (
  id, name, public, file_size_limit, allowed_mime_types
)
values (
  'section-badges',
  'section-badges',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update set
  name = excluded.name,
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy "Public section badge media is readable" on storage.objects for select
using (bucket_id = 'section-badges');

create policy "Admins upload section badge media" on storage.objects for insert
to authenticated
with check (bucket_id = 'section-badges' and public.has_admin_role());

create policy "Admins update section badge media" on storage.objects for update
to authenticated
using (bucket_id = 'section-badges' and public.has_admin_role())
with check (bucket_id = 'section-badges' and public.has_admin_role());

create policy "Admins delete section badge media" on storage.objects for delete
to authenticated
using (bucket_id = 'section-badges' and public.has_admin_role());

commit;
