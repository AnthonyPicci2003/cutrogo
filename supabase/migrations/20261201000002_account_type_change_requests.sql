create table public.account_type_change_requests (
  id uuid primary key default extensions.gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  business_name text not null check (length(trim(business_name)) between 1 and 160),
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected')),
  review_note text,
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create unique index account_type_change_requests_one_pending_per_user_idx
  on public.account_type_change_requests (user_id)
  where status = 'pending';

alter table public.account_type_change_requests enable row level security;

create policy "Users and administrators read account type requests"
  on public.account_type_change_requests for select to authenticated
  using (user_id = (select auth.uid()) or public.has_admin_role());

create or replace function public.request_business_account_type_change(
  requested_business_name text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  request_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if length(trim(coalesce(requested_business_name, ''))) not between 1 and 160 then
    raise exception 'A valid business name is required' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.profiles
    where id = auth.uid() and account_type = 'personal'
  ) then
    raise exception 'Only personal accounts can request this change'
      using errcode = '42501';
  end if;

  insert into public.account_type_change_requests (user_id, business_name)
  values (auth.uid(), trim(requested_business_name))
  returning id into request_id;

  return request_id;
end;
$$;

create or replace function public.review_account_type_change_request(
  target_request_id uuid,
  approve boolean,
  decision_note text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  change_request public.account_type_change_requests%rowtype;
begin
  if not public.has_admin_role() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  if not approve and length(trim(coalesce(decision_note, ''))) = 0 then
    raise exception 'A rejection reason is required' using errcode = '22023';
  end if;

  select * into change_request
  from public.account_type_change_requests
  where id = target_request_id and status = 'pending'
  for update;
  if not found then
    raise exception 'Pending request not found' using errcode = 'P0002';
  end if;

  if approve then
    update public.profiles
    set account_type = 'business',
        business_name = change_request.business_name
    where id = change_request.user_id
      and account_type = 'personal';
    if not found then
      raise exception 'The account can no longer be changed' using errcode = '22023';
    end if;
  end if;

  update public.account_type_change_requests
  set status = case when approve then 'approved' else 'rejected' end,
      review_note = nullif(trim(decision_note), ''),
      reviewed_by = auth.uid(),
      reviewed_at = now()
  where id = target_request_id;
end;
$$;

revoke all on public.account_type_change_requests from anon, authenticated;
grant select on public.account_type_change_requests to authenticated;
revoke execute on function public.request_business_account_type_change(text)
  from public, anon;
grant execute on function public.request_business_account_type_change(text)
  to authenticated;
revoke execute on function public.review_account_type_change_request(uuid, boolean, text)
  from public, anon;
grant execute on function public.review_account_type_change_request(uuid, boolean, text)
  to authenticated;
