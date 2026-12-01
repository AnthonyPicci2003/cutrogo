begin;

select plan(24);

insert into auth.users (id, email, raw_user_meta_data)
values
  ('f1000000-0000-4000-8000-000000000001', 'rls-owner-a@example.test', '{"account_type":"business"}'),
  ('f1000000-0000-4000-8000-000000000002', 'rls-owner-b@example.test', '{"account_type":"business"}'),
  ('f1000000-0000-4000-8000-000000000003', 'rls-admin@example.test', '{"account_type":"business"}'),
  ('f1000000-0000-4000-8000-000000000004', 'rls-editor@example.test', '{"account_type":"business"}'),
  ('f1000000-0000-4000-8000-000000000005', 'rls-superadmin@example.test', '{"account_type":"business"}');

insert into public.user_roles (user_id, role)
values
  ('f1000000-0000-4000-8000-000000000003', 'admin'),
  ('f1000000-0000-4000-8000-000000000004', 'editor'),
  ('f1000000-0000-4000-8000-000000000005', 'super_admin');

insert into public.businesses (id, municipality_id, name, slug, status, created_by)
select 'f2000000-0000-4000-8000-000000000001', id, 'Owned Published', 'rls-owned-published',
       'published', 'f1000000-0000-4000-8000-000000000001'
from public.municipalities where slug = 'cutro';
insert into public.businesses (id, municipality_id, name, slug, status, created_by)
select 'f2000000-0000-4000-8000-000000000002', id, 'Owned Pending', 'rls-owned-pending',
       'pending', 'f1000000-0000-4000-8000-000000000001'
from public.municipalities where slug = 'cutro';
insert into public.businesses (id, municipality_id, name, slug, status, created_by)
select 'f2000000-0000-4000-8000-000000000003', id, 'Other Draft', 'rls-other-draft',
       'draft', 'f1000000-0000-4000-8000-000000000002'
from public.municipalities where slug = 'cutro';
insert into public.businesses (id, municipality_id, name, slug, status, created_by)
select 'f2000000-0000-4000-8000-000000000004', id, 'Admin Pending', 'rls-admin-pending',
       'pending', 'f1000000-0000-4000-8000-000000000003'
from public.municipalities where slug = 'cutro';

insert into public.business_memberships (id, business_id, user_id, status)
values
  ('f3000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001', 'active'),
  ('f3000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000002', 'f1000000-0000-4000-8000-000000000001', 'pending'),
  ('f3000000-0000-4000-8000-000000000003', 'f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000002', 'pending'),
  ('f3000000-0000-4000-8000-000000000004', 'f2000000-0000-4000-8000-000000000004', 'f1000000-0000-4000-8000-000000000003', 'pending');

insert into public.favorite_businesses (user_id, business_id)
values ('f1000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000001');

set local role authenticated;
set local request.jwt.claim.sub = 'f1000000-0000-4000-8000-000000000001';

select is((select count(*)::integer from public.business_memberships), 2,
  'an owner sees all of their own membership requests');
select is((select count(*)::integer from public.business_memberships
  where user_id = 'f1000000-0000-4000-8000-000000000002'), 0,
  'an owner cannot read another user memberships');
select is((select count(*)::integer from public.businesses
  where id = 'f2000000-0000-4000-8000-000000000002'), 1,
  'a requester can see the pending business they submitted');
select is((select count(*)::integer from public.businesses
  where id = 'f2000000-0000-4000-8000-000000000003'), 0,
  'a user cannot see another users draft');
select results_eq(
  $$update public.businesses set description = 'Owner edit'
    where id = 'f2000000-0000-4000-8000-000000000001' returning description$$,
  array['Owner edit'::text],
  'an active owner can update their business content'
);
select throws_ok(
  $$update public.businesses set status = 'suspended'
    where id = 'f2000000-0000-4000-8000-000000000001'$$,
  '42501', 'Only administrators can change business publication status',
  'an owner cannot change publication status'
);
select throws_ok(
  $$update public.businesses set created_by = 'f1000000-0000-4000-8000-000000000002'
    where id = 'f2000000-0000-4000-8000-000000000001'$$,
  '42501', 'Business identity and municipality are immutable to members',
  'an owner cannot transfer the business creator identity'
);
select is_empty(
  $$update public.businesses set description = 'Unauthorized edit'
    where id = 'f2000000-0000-4000-8000-000000000003' returning id$$,
  'a non-member cannot update another business'
);
select is((select count(*)::integer from public.favorite_businesses), 0,
  'a user cannot read another users favorites');
select is((select count(*)::integer from public.user_roles), 0,
  'ordinary users cannot read global role assignments');
select set_config(
  'cutrogo.test_atomic_business_id',
  public.submit_business_request(
    'Atomic Request', 'rls-atomic-request', null, null, null, null, null, null
  )::text,
  true
);
select results_eq(
  $$select status::text from public.businesses
    where id = current_setting('cutrogo.test_atomic_business_id')::uuid$$,
  array['pending'::text],
  'business submission creates a pending business'
);
select set_config(
  'cutrogo.test_atomic_membership_business_id',
  public.submit_business_request(
    'Atomic Membership', 'rls-atomic-membership', null, null, null, null, null, null
  )::text,
  true
);
select results_eq(
  $$select status::text from public.business_memberships
    where business_id = current_setting('cutrogo.test_atomic_membership_business_id')::uuid
      and user_id = 'f1000000-0000-4000-8000-000000000001'$$,
  array['pending'::text],
  'business submission atomically creates a pending membership'
);

set local request.jwt.claim.sub = 'f1000000-0000-4000-8000-000000000003';
select lives_ok(
  $$select public.review_business_membership('f3000000-0000-4000-8000-000000000002', true)$$,
  'an admin can approve a pending owner request'
);
select is((select status::text from public.business_memberships
  where id = 'f3000000-0000-4000-8000-000000000002'), 'active',
  'approval activates the membership');
select is((select status::text from public.businesses
  where id = 'f2000000-0000-4000-8000-000000000002'), 'published',
  'approval publishes a business submitted by that requester');
select throws_ok(
  $$select public.review_business_membership_with_note('f3000000-0000-4000-8000-000000000003', false, null)$$,
  '22023', 'A rejection reason is required',
  'a membership rejection requires a reason'
);
select lives_ok(
  $$select public.review_business_membership_with_note('f3000000-0000-4000-8000-000000000003', false, 'Richiedi una prova di titolarità')$$,
  'an admin can reject with a reason'
);
select is((select review_note from public.business_memberships
  where id = 'f3000000-0000-4000-8000-000000000003'), 'Richiedi una prova di titolarità',
  'the rejection reason is recorded');
select is((select reviewed_by from public.business_memberships
  where id = 'f3000000-0000-4000-8000-000000000003'), 'f1000000-0000-4000-8000-000000000003'::uuid,
  'the reviewer identity is recorded');
select throws_ok(
  $$select public.review_business_membership('f3000000-0000-4000-8000-000000000004', true)$$,
  '42501', 'Cannot review own membership request',
  'an admin cannot approve their own membership request'
);

set local request.jwt.claim.sub = 'f1000000-0000-4000-8000-000000000004';
select is((select count(*)::integer from public.business_memberships), 0,
  'an editor cannot inspect membership requests');
select throws_ok(
  $$select public.review_business_membership('f3000000-0000-4000-8000-000000000003', true)$$,
  '42501', 'Administrator access required',
  'an editor cannot approve a membership request'
);

set local request.jwt.claim.sub = 'f1000000-0000-4000-8000-000000000002';
select throws_ok(
  $$select public.request_business_membership('f2000000-0000-4000-8000-000000000003')$$,
  'P0002', 'Published business not found',
  'a user cannot request association to an unpublished business'
);

set local request.jwt.claim.sub = 'f1000000-0000-4000-8000-000000000005';
select throws_ok(
  $$delete from public.user_roles
    where user_id = 'f1000000-0000-4000-8000-000000000005'
      and role = 'super_admin'$$,
  '23514', 'Cannot remove the last super admin',
  'the last super admin cannot remove their own role'
);

reset role;
select * from finish();
rollback;
