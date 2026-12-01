-- Harden the MVP schema against direct client writes and accidental grants.
begin;

-- Keep future objects private by default. Every API permission must be granted
-- deliberately alongside its RLS policy.
alter default privileges in schema public
  revoke all on tables from anon, authenticated;
alter default privileges in schema public
  grant all on tables to service_role;
alter default privileges
  revoke execute on functions from public;
alter default privileges in schema public
  revoke execute on functions from anon, authenticated;

-- Normalize identifiers and reject malformed or blank values at the database
-- boundary, regardless of which client submits them.
alter table public.municipalities
  add constraint municipalities_slug_format_check
    check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  add constraint municipalities_country_code_format_check
    check (country_code ~ '^[A-Z]{2}$');

alter table public.business_categories
  add constraint business_categories_name_nonempty_check
    check (length(trim(name)) > 0),
  add constraint business_categories_slug_format_check
    check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$');

alter table public.businesses
  add constraint businesses_slug_format_check
    check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  add constraint businesses_coordinates_pair_check
    check ((latitude is null) = (longitude is null)),
  add constraint businesses_website_url_check
    check (website_url is null or website_url ~* '^https?://[^[:space:]]+$');

alter table public.business_hours
  drop constraint business_hours_check,
  add constraint business_hours_interval_check
    check (
      (is_closed and opens_at is null and closes_at is null)
      or (
        not is_closed
        and opens_at is not null
        and closes_at is not null
        and opens_at < closes_at
      )
    );
comment on table public.business_hours is
  'One row per opening interval. Multiple rows per weekday support split shifts; weekday is 0=Sunday through 6=Saturday. Overnight intervals must be represented across adjacent weekdays.';

alter table public.events
  add constraint events_slug_format_check
    check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  add constraint events_coordinates_pair_check
    check ((latitude is null) = (longitude is null)),
  add constraint events_contact_url_check
    check (contact_url is null or contact_url ~* '^https?://[^[:space:]]+$');
comment on column public.events.starts_at is
  'Stored as an absolute timestamptz instant; clients display it in Europe/Rome.';
comment on column public.events.ends_at is
  'Stored as an absolute timestamptz instant; clients display it in Europe/Rome.';

alter table public.event_categories
  add constraint event_categories_name_nonempty_check
    check (length(trim(name)) > 0),
  add constraint event_categories_slug_format_check
    check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$');

alter table public.places
  add constraint places_slug_format_check
    check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  add constraint places_coordinates_pair_check
    check ((latitude is null) = (longitude is null)),
  add constraint places_website_url_check
    check (website_url is null or website_url ~* '^https?://[^[:space:]]+$');

alter table public.useful_services
  add constraint useful_services_title_nonempty_check
    check (length(trim(title)) > 0),
  add constraint useful_services_category_nonempty_check
    check (length(trim(category)) > 0),
  add constraint useful_services_website_url_check
    check (website_url is null or website_url ~* '^https?://[^[:space:]]+$'),
  add constraint useful_services_source_url_check
    check (source_url is null or source_url ~* '^https?://[^[:space:]]+$'),
  add constraint useful_services_published_verification_check
    check (status <> 'published' or (source_url is not null and verified_at is not null));

-- Index every foreign key used for joins, deletes, tenant filtering, and RLS.
create index if not exists businesses_category_id_idx
  on public.businesses (category_id);
create index if not exists events_created_by_idx
  on public.events (created_by);
create index if not exists event_category_links_category_id_idx
  on public.event_category_links (category_id);
create index if not exists useful_services_municipality_id_idx
  on public.useful_services (municipality_id);
create index if not exists favorite_businesses_business_id_idx
  on public.favorite_businesses (business_id);
create index if not exists favorite_events_event_id_idx
  on public.favorite_events (event_id);
create index if not exists favorite_places_place_id_idx
  on public.favorite_places (place_id);
create index if not exists user_roles_role_user_id_idx
  on public.user_roles (role, user_id);
create index if not exists business_memberships_pending_created_at_idx
  on public.business_memberships (created_at) where status = 'pending';
create index if not exists business_categories_active_order_idx
  on public.business_categories (sort_order, name) where is_active;
create index if not exists event_categories_active_order_idx
  on public.event_categories (sort_order, name) where is_active;

-- An editor may manage catalog content, but only admins/super admins may
-- inspect or approve owner-membership requests.
create or replace function public.has_membership_reviewer_role()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.user_roles
    where user_id = (select auth.uid())
      and role in ('super_admin', 'admin')
  );
$$;

drop policy if exists "Admins read user roles" on public.user_roles;
create policy "Super admins read user roles" on public.user_roles
for select to authenticated
using (public.has_super_admin_role());

drop policy if exists "Users see own memberships; admins see all"
  on public.business_memberships;
create policy "Users see own memberships; reviewers see all"
  on public.business_memberships for select to authenticated
using (
  user_id = (select auth.uid())
  or public.has_membership_reviewer_role()
);

-- New businesses and membership requests must go through the atomic RPCs.
drop policy if exists "Authenticated users submit pending businesses"
  on public.businesses;
drop policy if exists "Users request pending memberships"
  on public.business_memberships;
drop policy if exists "Admins manage memberships"
  on public.business_memberships;
drop policy if exists "Admins delete memberships"
  on public.business_memberships;

create or replace function public.prevent_member_status_changes()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if auth.uid() is not null and not public.has_admin_role() then
    if new.id is distinct from old.id
       or new.municipality_id is distinct from old.municipality_id
       or new.created_by is distinct from old.created_by then
      raise exception 'Business identity and municipality are immutable to members'
        using errcode = '42501';
    end if;
    if new.status is distinct from old.status then
      raise exception 'Only administrators can change business publication status'
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;

create or replace function public.prevent_last_super_admin_removal()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.role = 'super_admin'
     and (tg_op = 'DELETE' or new.role is distinct from old.role
          or new.user_id is distinct from old.user_id)
     and not exists (
       select 1
       from public.user_roles
       where role = 'super_admin'
         and user_id <> old.user_id
     ) then
    raise exception 'Cannot remove the last super admin'
      using errcode = '23514';
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

drop trigger if exists user_roles_protect_last_super_admin
  on public.user_roles;
create trigger user_roles_protect_last_super_admin
before update or delete on public.user_roles
for each row execute function public.prevent_last_super_admin_removal();

create or replace function public.submit_business_request(
  business_name text,
  business_slug text,
  business_description text default null,
  business_address text default null,
  business_phone text default null,
  business_category_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  requester_id uuid := auth.uid();
  municipality_id uuid;
  created_business_id uuid;
begin
  if requester_id is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;
  if business_name is null or length(trim(business_name)) = 0
     or business_slug is null or length(trim(business_slug)) = 0 then
    raise exception 'Business name and slug are required' using errcode = '22023';
  end if;
  if business_slug !~ '^[a-z0-9]+(-[a-z0-9]+)*$' then
    raise exception 'Business slug has an invalid format' using errcode = '22023';
  end if;
  if business_category_id is not null and not exists (
    select 1 from public.business_categories
    where id = business_category_id and is_active
  ) then
    raise exception 'Active business category not found' using errcode = '22023';
  end if;

  select id into municipality_id
  from public.municipalities
  where slug = 'cutro';
  if municipality_id is null then
    raise exception 'Cutro municipality is not seeded';
  end if;

  insert into public.businesses (
    municipality_id, category_id, name, slug, short_description,
    address, phone, status, created_by
  )
  values (
    municipality_id, business_category_id, trim(business_name), trim(business_slug),
    nullif(trim(business_description), ''), nullif(trim(business_address), ''),
    nullif(trim(business_phone), ''), 'pending', requester_id
  )
  returning id into created_business_id;

  insert into public.business_memberships (
    business_id, user_id, membership_role, status
  )
  values (created_business_id, requester_id, 'owner', 'pending');

  return created_business_id;
end;
$$;

create or replace function public.review_business_membership(
  target_membership_id uuid,
  approve boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.business_memberships%rowtype;
  target_business public.businesses%rowtype;
begin
  if not public.has_membership_reviewer_role() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;

  select * into target
  from public.business_memberships
  where id = target_membership_id
  for update;

  if not found or target.status <> 'pending' then
    raise exception 'Pending membership not found' using errcode = 'P0002';
  end if;
  if target.user_id = (select auth.uid()) then
    raise exception 'Cannot review own membership request' using errcode = '42501';
  end if;

  select * into target_business
  from public.businesses
  where id = target.business_id
  for update;

  update public.business_memberships
  set status = case when approve then 'active'::public.membership_status
                    else 'revoked'::public.membership_status end
  where id = target.id;

  if target_business.created_by = target.user_id
     and target_business.status = 'pending' then
    update public.businesses
    set status = case when approve then 'published'::public.business_status
                      else 'archived'::public.business_status end
    where id = target_business.id;
  end if;
end;
$$;

-- Explicit table grants complement RLS. RLS limits rows; grants limit allowed
-- operations. Keep the Data API on only for the MVP tables used by clients.
revoke all privileges on all tables in schema public from anon, authenticated;
grant all privileges on all tables in schema public to service_role;
grant usage on schema public to anon, authenticated, service_role;

grant select on
  public.municipalities,
  public.business_categories,
  public.business_hours,
  public.business_images,
  public.event_categories,
  public.event_category_links,
  public.places,
  public.useful_services
to anon, authenticated;

-- Creator UUIDs are internal auth identifiers, not catalog fields. Grant
-- clients only the business/event columns they need, never created_by.
grant select (
  id, municipality_id, category_id, name, slug, short_description, description,
  logo_path, address, phone, email, website_url, whatsapp_number,
  latitude, longitude, status, created_at, updated_at
) on public.businesses to anon, authenticated;
grant select (
  id, municipality_id, title, slug, summary, description, cover_path,
  starts_at, ends_at, venue_name, address, latitude, longitude,
  organizer_name, contact_url, price_label, status, created_at, updated_at
) on public.events to anon, authenticated;

grant select, insert, update, delete on
  public.profiles,
  public.user_roles,
  public.business_categories,
  public.business_hours,
  public.business_images,
  public.event_categories,
  public.event_category_links,
  public.places,
  public.useful_services
to authenticated;
grant insert, update, delete on public.businesses, public.events
to authenticated;

grant select on public.business_memberships to authenticated;
grant select, insert, delete on
  public.favorite_businesses,
  public.favorite_events,
  public.favorite_places
to authenticated;

-- Role checks used by RLS are safe for anonymous callers: they only answer
-- questions about auth.uid(). Mutating RPCs are unavailable to anon/PUBLIC.
revoke execute on function public.set_updated_at() from public, anon, authenticated;
revoke execute on function public.prevent_member_status_changes() from public, anon, authenticated;
revoke execute on function public.prevent_last_super_admin_removal() from public, anon, authenticated;
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.has_admin_role() from public, anon, authenticated;
revoke execute on function public.has_active_business_membership(uuid) from public, anon, authenticated;
revoke execute on function public.has_super_admin_role() from public, anon, authenticated;
revoke execute on function public.has_membership_reviewer_role() from public, anon, authenticated;
revoke execute on function public.submit_business_request(text, text, text, text, text, uuid) from public, anon, authenticated;
revoke execute on function public.request_business_membership(uuid) from public, anon, authenticated;
revoke execute on function public.review_business_membership(uuid, boolean) from public, anon, authenticated;
revoke execute on function public.replace_event_categories(uuid, uuid[]) from public, anon, authenticated;

grant execute on function public.has_admin_role() to anon, authenticated;
grant execute on function public.has_active_business_membership(uuid) to anon, authenticated;
grant execute on function public.has_super_admin_role() to authenticated;
grant execute on function public.has_membership_reviewer_role() to authenticated;
grant execute on function public.submit_business_request(text, text, text, text, text, uuid) to authenticated;
grant execute on function public.request_business_membership(uuid) to authenticated;
grant execute on function public.review_business_membership(uuid, boolean) to authenticated;
grant execute on function public.replace_event_categories(uuid, uuid[]) to authenticated;

-- Public buckets serve files through their public URL; do not grant anonymous
-- object listing. Upload/update/delete remain subject to per-folder policies.
drop policy if exists "Public media is readable" on storage.objects;
drop policy if exists "Admins delete event and place media" on storage.objects;
create policy "Admins delete event and place media" on storage.objects
for delete to authenticated
using (
  bucket_id in ('event-media', 'place-media')
  and public.has_admin_role()
);
drop policy if exists "Business members delete business media" on storage.objects;
create policy "Business members delete business media" on storage.objects
for delete to authenticated
using (
  bucket_id = 'business-media'
  and (
    public.has_admin_role()
    or exists (
      select 1 from public.business_memberships m
      where m.business_id::text = (storage.foldername(name))[1]
        and m.user_id = (select auth.uid())
        and m.status = 'active'
    )
  )
);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('business-media', 'business-media', true, 10485760, array['image/jpeg', 'image/png', 'image/webp']),
  ('event-media', 'event-media', true, 10485760, array['image/jpeg', 'image/png', 'image/webp']),
  ('place-media', 'place-media', true, 10485760, array['image/jpeg', 'image/png', 'image/webp']),
  ('user-avatars', 'user-avatars', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set
  name = excluded.name,
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

commit;
