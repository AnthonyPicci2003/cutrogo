create extension if not exists pgcrypto with schema extensions;

create type public.business_status as enum ('draft', 'pending', 'published', 'suspended', 'archived');
create type public.membership_role as enum ('owner', 'manager');
create type public.membership_status as enum ('pending', 'active', 'revoked');
create type public.event_status as enum ('draft', 'pending', 'published', 'cancelled', 'archived');
create type public.content_status as enum ('draft', 'published', 'archived');
create type public.app_role as enum ('super_admin', 'admin', 'editor');

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create table public.municipalities (
  id uuid primary key default extensions.gen_random_uuid(),
  name text not null,
  slug text not null unique,
  province text,
  region text,
  country_code text not null default 'IT',
  created_at timestamptz not null default now()
);

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  avatar_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.user_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.app_role not null,
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);

create table public.business_categories (
  id uuid primary key default extensions.gen_random_uuid(),
  name text not null,
  slug text not null unique,
  description text,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.businesses (
  id uuid primary key default extensions.gen_random_uuid(),
  municipality_id uuid not null references public.municipalities(id) on delete restrict,
  category_id uuid references public.business_categories(id) on delete set null,
  name text not null check (length(trim(name)) > 0),
  slug text not null,
  short_description text,
  description text,
  logo_path text,
  address text,
  phone text,
  email text,
  website_url text,
  whatsapp_number text,
  latitude numeric check (latitude is null or latitude between -90 and 90),
  longitude numeric check (longitude is null or longitude between -180 and 180),
  status public.business_status not null default 'draft',
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (municipality_id, slug)
);

create table public.business_memberships (
  id uuid primary key default extensions.gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  membership_role public.membership_role not null default 'owner',
  status public.membership_status not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (business_id, user_id)
);

create table public.business_hours (
  id uuid primary key default extensions.gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  weekday smallint not null check (weekday between 0 and 6),
  opens_at time,
  closes_at time,
  is_closed boolean not null default false,
  check (is_closed or (opens_at is not null and closes_at is not null and opens_at < closes_at))
);

comment on column public.business_hours.weekday is
  'Day of week: 0=Sunday through 6=Saturday.';

create table public.business_images (
  id uuid primary key default extensions.gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  storage_path text not null,
  alt_text text,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  unique (storage_path)
);

create table public.events (
  id uuid primary key default extensions.gen_random_uuid(),
  municipality_id uuid not null references public.municipalities(id) on delete restrict,
  title text not null check (length(trim(title)) > 0),
  slug text not null,
  summary text,
  description text,
  cover_path text,
  starts_at timestamptz not null,
  ends_at timestamptz,
  venue_name text,
  address text,
  latitude numeric check (latitude is null or latitude between -90 and 90),
  longitude numeric check (longitude is null or longitude between -180 and 180),
  organizer_name text,
  contact_url text,
  price_label text,
  status public.event_status not null default 'draft',
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at is null or ends_at >= starts_at),
  unique (municipality_id, slug)
);

create table public.event_categories (
  id uuid primary key default extensions.gen_random_uuid(),
  name text not null,
  slug text not null unique,
  sort_order integer not null default 0,
  is_active boolean not null default true
);

create table public.event_category_links (
  event_id uuid not null references public.events(id) on delete cascade,
  category_id uuid not null references public.event_categories(id) on delete cascade,
  primary key (event_id, category_id)
);

create table public.places (
  id uuid primary key default extensions.gen_random_uuid(),
  municipality_id uuid not null references public.municipalities(id) on delete restrict,
  name text not null check (length(trim(name)) > 0),
  slug text not null,
  description text,
  cover_path text,
  address text,
  latitude numeric check (latitude is null or latitude between -90 and 90),
  longitude numeric check (longitude is null or longitude between -180 and 180),
  website_url text,
  status public.content_status not null default 'draft',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (municipality_id, slug)
);

create table public.useful_services (
  id uuid primary key default extensions.gen_random_uuid(),
  municipality_id uuid not null references public.municipalities(id) on delete restrict,
  title text not null check (length(trim(title)) > 0),
  category text not null,
  description text,
  phone text,
  website_url text,
  address text,
  source_url text,
  verified_at timestamptz,
  status public.content_status not null default 'draft',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.favorite_businesses (
  user_id uuid not null references auth.users(id) on delete cascade,
  business_id uuid not null references public.businesses(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, business_id)
);

create table public.favorite_events (
  user_id uuid not null references auth.users(id) on delete cascade,
  event_id uuid not null references public.events(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, event_id)
);

create table public.favorite_places (
  user_id uuid not null references auth.users(id) on delete cascade,
  place_id uuid not null references public.places(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, place_id)
);

create index businesses_public_directory_idx on public.businesses (municipality_id, category_id, name) where status = 'published';
create index businesses_created_by_idx on public.businesses (created_by);
create index business_memberships_user_status_idx on public.business_memberships (user_id, status);
create index business_memberships_business_status_idx on public.business_memberships (business_id, status);
create index business_hours_business_weekday_idx on public.business_hours (business_id, weekday);
create index business_images_business_order_idx on public.business_images (business_id, sort_order);
create index events_public_calendar_idx on public.events (municipality_id, starts_at) where status = 'published';
create index places_public_idx on public.places (municipality_id, name) where status = 'published';
create index useful_services_public_idx on public.useful_services (municipality_id, category) where status = 'published';

create trigger profiles_set_updated_at before update on public.profiles
for each row execute function public.set_updated_at();
create trigger businesses_set_updated_at before update on public.businesses
for each row execute function public.set_updated_at();
create trigger memberships_set_updated_at before update on public.business_memberships
for each row execute function public.set_updated_at();
create trigger events_set_updated_at before update on public.events
for each row execute function public.set_updated_at();
create trigger places_set_updated_at before update on public.places
for each row execute function public.set_updated_at();
create trigger services_set_updated_at before update on public.useful_services
for each row execute function public.set_updated_at();

create or replace function public.has_admin_role()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = (select auth.uid())
      and role in ('super_admin', 'admin', 'editor')
  );
$$;

create or replace function public.prevent_member_status_changes()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if auth.uid() is not null
     and not public.has_admin_role()
     and new.status is distinct from old.status then
    raise exception 'Only administrators can change business publication status'
      using errcode = '42501';
  end if;
  return new;
end;
$$;

create trigger businesses_protect_status
before update of status on public.businesses
for each row execute function public.prevent_member_status_changes();

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, nullif(new.raw_user_meta_data ->> 'display_name', ''))
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

create or replace function public.has_active_business_membership(target_business_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.business_memberships
    where business_id = target_business_id
      and user_id = (select auth.uid())
      and status = 'active'
  );
$$;

create or replace function public.has_super_admin_role()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = (select auth.uid())
      and role = 'super_admin'
  );
$$;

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
  if length(trim(business_name)) = 0 or length(trim(business_slug)) = 0 then
    raise exception 'Business name and slug are required' using errcode = '22023';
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

create or replace function public.request_business_membership(target_business_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  requester_id uuid := auth.uid();
  requested_membership_id uuid;
begin
  if requester_id is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.businesses
    where id = target_business_id and status = 'published'
  ) then
    raise exception 'Published business not found' using errcode = 'P0002';
  end if;

  insert into public.business_memberships (business_id, user_id, membership_role, status)
  values (target_business_id, requester_id, 'owner', 'pending')
  on conflict (business_id, user_id) do update
  set status = 'pending', updated_at = now()
  where public.business_memberships.status = 'revoked'
  returning id into requested_membership_id;

  if requested_membership_id is null then
    raise exception 'A membership request already exists' using errcode = '23505';
  end if;
  return requested_membership_id;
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
  if not public.has_admin_role() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;

  select * into target
  from public.business_memberships
  where id = target_membership_id
  for update;

  if not found or target.status <> 'pending' then
    raise exception 'Pending membership not found' using errcode = 'P0002';
  end if;

  select * into target_business
  from public.businesses
  where id = target.business_id
  for update;

  update public.business_memberships
  set status = case when approve then 'active'::public.membership_status else 'revoked'::public.membership_status end
  where id = target.id;

  if target_business.created_by = target.user_id and target_business.status = 'pending' then
    update public.businesses
    set status = case when approve then 'published'::public.business_status else 'archived'::public.business_status end
    where id = target_business.id;
  end if;
end;
$$;

create or replace function public.replace_event_categories(
  target_event_id uuid,
  target_category_ids uuid[]
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.has_admin_role() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  if not exists (select 1 from public.events where id = target_event_id) then
    raise exception 'Event not found' using errcode = 'P0002';
  end if;
  if exists (
    select 1
    from unnest(coalesce(target_category_ids, array[]::uuid[])) as requested(category_id)
    left join public.event_categories c on c.id = requested.category_id
    where c.id is null
  ) then
    raise exception 'One or more event categories do not exist' using errcode = '23503';
  end if;

  delete from public.event_category_links
  where event_id = target_event_id;

  insert into public.event_category_links (event_id, category_id)
  select target_event_id, category_id
  from (
    select distinct requested.category_id
    from unnest(coalesce(target_category_ids, array[]::uuid[])) as requested(category_id)
  ) selected_categories;
end;
$$;

grant execute on function public.has_admin_role() to authenticated;
grant execute on function public.has_active_business_membership(uuid) to authenticated;
grant execute on function public.has_super_admin_role() to authenticated;
grant execute on function public.submit_business_request(text, text, text, text, text, uuid) to authenticated;
grant execute on function public.request_business_membership(uuid) to authenticated;
grant execute on function public.review_business_membership(uuid, boolean) to authenticated;
grant execute on function public.replace_event_categories(uuid, uuid[]) to authenticated;

alter table public.municipalities enable row level security;
alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.business_categories enable row level security;
alter table public.businesses enable row level security;
alter table public.business_memberships enable row level security;
alter table public.business_hours enable row level security;
alter table public.business_images enable row level security;
alter table public.events enable row level security;
alter table public.event_categories enable row level security;
alter table public.event_category_links enable row level security;
alter table public.places enable row level security;
alter table public.useful_services enable row level security;
alter table public.favorite_businesses enable row level security;
alter table public.favorite_events enable row level security;
alter table public.favorite_places enable row level security;

create policy "Municipalities are readable" on public.municipalities for select using (true);
create policy "Profiles are readable by owner or admin" on public.profiles for select to authenticated
using (id = (select auth.uid()) or public.has_admin_role());
create policy "Users update their own profile" on public.profiles for update to authenticated
using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy "Admins manage profiles" on public.profiles for all to authenticated
using (public.has_admin_role()) with check (public.has_admin_role());
create policy "Admins read user roles" on public.user_roles for select to authenticated
using (public.has_admin_role());
create policy "Super admins manage user roles" on public.user_roles for all to authenticated
using (public.has_super_admin_role()) with check (public.has_super_admin_role());
create policy "Active business categories are readable" on public.business_categories for select
using (is_active or public.has_admin_role());
create policy "Admins manage business categories" on public.business_categories for all to authenticated
using (public.has_admin_role()) with check (public.has_admin_role());
create policy "Businesses are public when published" on public.businesses for select
using (
  status = 'published'
  or public.has_admin_role()
  or created_by = (select auth.uid())
  or public.has_active_business_membership(id)
);
create policy "Admins create businesses" on public.businesses for insert to authenticated
with check (public.has_admin_role());
create policy "Authenticated users submit pending businesses" on public.businesses for insert to authenticated
with check (created_by = (select auth.uid()) and status = 'pending');
create policy "Active members update their businesses" on public.businesses for update to authenticated
using (public.has_active_business_membership(id) or public.has_admin_role())
with check (
  public.has_admin_role()
  or (
    public.has_active_business_membership(id)
    and status in ('draft', 'pending', 'published', 'suspended', 'archived')
  )
);
create policy "Admins delete businesses" on public.businesses for delete to authenticated
using (public.has_admin_role());
create policy "Users see own memberships; admins see all" on public.business_memberships for select to authenticated
using (user_id = (select auth.uid()) or public.has_admin_role());
create policy "Users request pending memberships" on public.business_memberships for insert to authenticated
with check (user_id = (select auth.uid()) and status = 'pending');
create policy "Admins manage memberships" on public.business_memberships for update to authenticated
using (public.has_admin_role()) with check (public.has_admin_role());
create policy "Admins delete memberships" on public.business_memberships for delete to authenticated
using (public.has_admin_role());
create policy "Business hours follow business access" on public.business_hours for select
using (
  exists (select 1 from public.businesses b where b.id = business_id and b.status = 'published')
  or public.has_admin_role()
  or public.has_active_business_membership(business_id)
);
create policy "Members manage business hours" on public.business_hours for all to authenticated
using (public.has_active_business_membership(business_id) or public.has_admin_role())
with check (public.has_active_business_membership(business_id) or public.has_admin_role());
create policy "Business images follow business access" on public.business_images for select
using (
  exists (select 1 from public.businesses b where b.id = business_id and b.status = 'published')
  or public.has_admin_role()
  or public.has_active_business_membership(business_id)
);
create policy "Members manage business images" on public.business_images for all to authenticated
using (public.has_active_business_membership(business_id) or public.has_admin_role())
with check (public.has_active_business_membership(business_id) or public.has_admin_role());
create policy "Published events are public" on public.events for select
using (status = 'published' or public.has_admin_role());
create policy "Admins manage events" on public.events for all to authenticated
using (public.has_admin_role()) with check (public.has_admin_role());
create policy "Active event categories are readable" on public.event_categories for select
using (is_active or public.has_admin_role());
create policy "Admins manage event categories" on public.event_categories for all to authenticated
using (public.has_admin_role()) with check (public.has_admin_role());
create policy "Event links follow event access" on public.event_category_links for select
using (exists (select 1 from public.events e where e.id = event_id and e.status = 'published') or public.has_admin_role());
create policy "Admins manage event links" on public.event_category_links for all to authenticated
using (public.has_admin_role()) with check (public.has_admin_role());
create policy "Published places are public" on public.places for select
using (status = 'published' or public.has_admin_role());
create policy "Admins manage places" on public.places for all to authenticated
using (public.has_admin_role()) with check (public.has_admin_role());
create policy "Published services are public" on public.useful_services for select
using (status = 'published' or public.has_admin_role());
create policy "Admins manage services" on public.useful_services for all to authenticated
using (public.has_admin_role()) with check (public.has_admin_role());
create policy "Users manage own business favorites" on public.favorite_businesses for all to authenticated
using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "Users manage own event favorites" on public.favorite_events for all to authenticated
using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "Users manage own place favorites" on public.favorite_places for all to authenticated
using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('business-media', 'business-media', true, 10485760, array['image/jpeg', 'image/png', 'image/webp']),
  ('event-media', 'event-media', true, 10485760, array['image/jpeg', 'image/png', 'image/webp']),
  ('place-media', 'place-media', true, 10485760, array['image/jpeg', 'image/png', 'image/webp']),
  ('user-avatars', 'user-avatars', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "Public media is readable" on storage.objects for select
using (bucket_id in ('business-media', 'event-media', 'place-media'));
create policy "Users read own avatar" on storage.objects for select to authenticated
using (
  bucket_id = 'user-avatars'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);
create policy "Admins read avatars" on storage.objects for select to authenticated
using (bucket_id = 'user-avatars' and public.has_admin_role());
create policy "Users upload own avatar" on storage.objects for insert to authenticated
with check (bucket_id = 'user-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "Users delete own avatar" on storage.objects for delete to authenticated
using (bucket_id = 'user-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "Users update own avatar" on storage.objects for update to authenticated
using (bucket_id = 'user-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'user-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "Admins upload event and place media" on storage.objects for insert to authenticated
with check (bucket_id in ('event-media', 'place-media') and public.has_admin_role());
create policy "Admins update event and place media" on storage.objects for update to authenticated
using (bucket_id in ('event-media', 'place-media') and public.has_admin_role())
with check (bucket_id in ('event-media', 'place-media') and public.has_admin_role());
create policy "Business members upload business media" on storage.objects for insert to authenticated
with check (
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
create policy "Business members update business media" on storage.objects for update to authenticated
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
)
with check (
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
