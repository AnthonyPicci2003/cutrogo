begin;

select plan(12);

insert into auth.users (id, email, raw_user_meta_data)
values
  ('e3000000-0000-4000-8000-000000000001', 'account-change-user@example.test', '{"account_type":"personal"}'),
  ('e3000000-0000-4000-8000-000000000002', 'account-change-reject@example.test', '{"account_type":"personal"}'),
  ('e3000000-0000-4000-8000-000000000003', 'account-change-admin@example.test', '{"account_type":"personal"}');

insert into public.user_roles (user_id, role)
values ('e3000000-0000-4000-8000-000000000003', 'admin');

select is(has_function_privilege(
  'authenticated',
  'public.request_business_account_type_change(text)',
  'execute'
), true, 'authenticated users can request an account type change');
select is(has_function_privilege(
  'anon',
  'public.request_business_account_type_change(text)',
  'execute'
), false, 'anonymous users cannot request an account type change');
select is(has_table_privilege(
  'authenticated',
  'public.account_type_change_requests',
  'insert'
), false, 'requests can only be created through the validated function');
select is(has_table_privilege(
  'authenticated',
  'public.account_type_change_requests',
  'update'
), false, 'users cannot directly alter request review state');

set local role authenticated;
set local request.jwt.claim.sub = 'e3000000-0000-4000-8000-000000000001';

select lives_ok(
  $$select public.request_business_account_type_change('Attività Uno')$$,
  'a personal user can submit a business account request'
);
select is(
  (select count(*)::integer from public.account_type_change_requests
   where user_id = auth.uid() and status = 'pending'),
  1,
  'the request is visible to its owner'
);
select throws_ok(
  $$select public.request_business_account_type_change('Attività Doppia')$$,
  '23505',
  null,
  'a user cannot create duplicate pending requests'
);
select throws_ok(
  $$update public.profiles set account_type = 'business' where id = auth.uid()$$,
  '42501',
  null,
  'a request does not let the user change their own account type'
);
select is(
  (select account_type from public.profiles where id = auth.uid()),
  'personal',
  'the account remains personal until administrator approval'
);

set local request.jwt.claim.sub = 'e3000000-0000-4000-8000-000000000002';
select lives_ok(
  $$select public.request_business_account_type_change('Associazione Due')$$,
  'another personal user can submit an independent request'
);

set local request.jwt.claim.sub = 'e3000000-0000-4000-8000-000000000003';
select lives_ok(
  $$select public.review_account_type_change_request(
    (select id from public.account_type_change_requests
     where user_id = 'e3000000-0000-4000-8000-000000000001'),
    true,
    null
  )$$,
  'an administrator can approve an account type request'
);
select is(
  (select account_type from public.profiles
   where id = 'e3000000-0000-4000-8000-000000000001'),
  'business',
  'approval changes the profile account type'
);

select * from finish();
rollback;
