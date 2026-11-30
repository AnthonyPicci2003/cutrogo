begin;

drop function public.submit_business_request(text, text, text, text, text, uuid);

create function public.submit_business_request(
  business_name text,
  business_slug text,
  business_description text default null,
  business_address text default null,
  business_phone text default null,
  business_category_id uuid default null,
  business_latitude numeric default null,
  business_longitude numeric default null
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
  if (business_latitude is null) <> (business_longitude is null) then
    raise exception 'Both coordinates must be provided together'
      using errcode = '22023';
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
    address, latitude, longitude, phone, status, created_by
  )
  values (
    municipality_id, business_category_id, trim(business_name), trim(business_slug),
    nullif(trim(business_description), ''), nullif(trim(business_address), ''),
    business_latitude, business_longitude, nullif(trim(business_phone), ''),
    'pending', requester_id
  )
  returning id into created_business_id;

  insert into public.business_memberships (
    business_id, user_id, membership_role, status
  )
  values (created_business_id, requester_id, 'owner', 'pending');

  return created_business_id;
end;
$$;

revoke execute on function public.submit_business_request(
  text, text, text, text, text, uuid, numeric, numeric
) from public, anon, authenticated;
grant execute on function public.submit_business_request(
  text, text, text, text, text, uuid, numeric, numeric
) to authenticated;

commit;
