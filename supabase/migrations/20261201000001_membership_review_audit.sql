alter table public.business_memberships
  add column reviewed_at timestamptz,
  add column reviewed_by uuid references auth.users(id) on delete set null,
  add column review_note text;

create or replace function public.clear_membership_review_on_resubmit()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.status = 'revoked' and new.status = 'pending' then
    new.reviewed_at := null;
    new.reviewed_by := null;
    new.review_note := null;
  end if;
  return new;
end;
$$;

create trigger business_memberships_clear_review_on_resubmit
before update of status on public.business_memberships
for each row execute function public.clear_membership_review_on_resubmit();

create or replace function public.review_business_membership_with_note(
  target_membership_id uuid,
  approve boolean,
  decision_note text default null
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
  if not approve and length(trim(coalesce(decision_note, ''))) = 0 then
    raise exception 'A rejection reason is required' using errcode = '22023';
  end if;

  perform public.review_business_membership(target_membership_id, approve);
  update public.business_memberships
  set reviewed_at = now(),
      reviewed_by = auth.uid(),
      review_note = nullif(trim(decision_note), '')
  where id = target_membership_id;
end;
$$;

revoke execute on function public.review_business_membership_with_note(uuid, boolean, text) from public, anon;
grant execute on function public.review_business_membership_with_note(uuid, boolean, text) to authenticated;
revoke execute on function public.clear_membership_review_on_resubmit() from public, anon, authenticated;
