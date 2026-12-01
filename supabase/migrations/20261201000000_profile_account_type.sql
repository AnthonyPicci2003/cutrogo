alter table public.profiles
  add column account_type text not null default 'personal'
  check (account_type in ('personal', 'business')),
  add column business_name text;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, account_type, business_name)
  values (
    new.id,
    nullif(new.raw_user_meta_data ->> 'display_name', ''),
    case when new.raw_user_meta_data ->> 'account_type' = 'business'
      then 'business' else 'personal' end,
    nullif(new.raw_user_meta_data ->> 'business_name', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create or replace function public.prevent_profile_account_type_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.account_type is distinct from old.account_type
     and not public.has_admin_role() then
    raise exception 'Only administrators can change account type'
      using errcode = '42501';
  end if;
  return new;
end;
$$;

create trigger profiles_protect_account_type
before update of account_type on public.profiles
for each row execute function public.prevent_profile_account_type_change();

create or replace function public.require_business_account_for_membership()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'pending'
     and not exists (
       select 1 from public.profiles p
       where p.id = new.user_id and p.account_type = 'business'
     ) then
    raise exception 'Business or association account required'
      using errcode = '42501';
  end if;
  return new;
end;
$$;

create trigger business_memberships_require_business_account
before insert or update of status on public.business_memberships
for each row execute function public.require_business_account_for_membership();

revoke execute on function public.prevent_profile_account_type_change() from public, anon, authenticated;
revoke execute on function public.require_business_account_for_membership() from public, anon, authenticated;
