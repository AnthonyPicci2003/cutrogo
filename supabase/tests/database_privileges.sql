begin;

select plan(35);

select is(
  (
    select count(*)::integer
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relkind = 'r'
      and c.relname = any(array[
        'municipalities', 'profiles', 'user_roles', 'business_categories',
        'businesses', 'business_memberships', 'business_hours', 'business_images',
        'events', 'event_categories', 'event_category_links', 'places',
        'useful_services', 'favorite_businesses', 'favorite_events', 'favorite_places',
        'account_type_change_requests'
      ])
      and c.relrowsecurity
  ),
  17,
  'RLS is enabled on every MVP application table'
);
select is(has_table_privilege('anon', 'public.municipalities', 'select'), true,
  'anonymous clients can read municipalities');
select is(has_column_privilege('anon', 'public.businesses', 'id', 'select'), true,
  'anonymous clients can read permitted business catalog columns');
select is(has_column_privilege('anon', 'public.businesses', 'created_by', 'select'), false,
  'anonymous clients cannot read business creator user IDs');
select is(has_column_privilege('authenticated', 'public.events', 'created_by', 'select'), false,
  'signed-in clients cannot read event creator user IDs');
select is(has_column_privilege('anon', 'public.events', 'id', 'select'), true,
  'anonymous clients can read permitted event catalog columns');
select is(has_table_privilege('anon', 'public.profiles', 'select'), false,
  'anonymous clients have no profile table privilege');
select is(has_table_privilege('anon', 'public.user_roles', 'select'), false,
  'anonymous clients have no role table privilege');
select is(has_table_privilege('anon', 'public.businesses', 'insert'), false,
  'anonymous clients cannot insert businesses');
select is(has_table_privilege('authenticated', 'public.businesses', 'insert'), true,
  'authenticated admin clients can use the RLS-protected business insert');
select is(has_table_privilege('authenticated', 'public.business_memberships', 'select'), true,
  'authenticated clients can read memberships allowed by RLS');
select is(has_table_privilege('authenticated', 'public.business_memberships', 'insert'), false,
  'membership requests must use the checked database function');
select is(has_table_privilege('authenticated', 'public.business_memberships', 'update'), false,
  'membership status cannot be changed through direct table updates');
select is(has_table_privilege('authenticated', 'public.business_memberships', 'delete'), false,
  'memberships cannot be deleted through direct table deletes');
select is(has_table_privilege('authenticated', 'public.user_roles', 'select'), true,
  'authenticated role reads remain controlled by super-admin RLS');
select is(has_table_privilege('authenticated', 'public.favorite_businesses', 'insert'), true,
  'authenticated users can create favorites subject to owner RLS');
select is(has_table_privilege('authenticated', 'public.favorite_businesses', 'update'), false,
  'favorites do not allow unnecessary updates');
select is(has_table_privilege('anon', 'public.account_type_change_requests', 'select'), false,
  'anonymous clients cannot read account type requests');
select is(has_table_privilege('authenticated', 'public.account_type_change_requests', 'select'), true,
  'authenticated clients can read only requests allowed by RLS');
select is(has_table_privilege('authenticated', 'public.account_type_change_requests', 'insert'), false,
  'account type requests must use the validated function');
select is(has_table_privilege('authenticated', 'public.account_type_change_requests', 'update'), false,
  'clients cannot update account request review state directly');
select is(has_table_privilege('authenticated', 'public.account_type_change_requests', 'delete'), false,
  'clients cannot delete account type requests directly');
select is(has_table_privilege('service_role', 'public.businesses', 'delete'), true,
  'trusted server functions retain table access for account deletion');

select is(has_function_privilege(
  'anon', 'public.submit_business_request(text,text,text,text,text,uuid,numeric,numeric)', 'execute'
), false, 'anonymous clients cannot execute the business submission function');
select is(has_function_privilege(
  'authenticated', 'public.submit_business_request(text,text,text,text,text,uuid,numeric,numeric)', 'execute'
), true, 'signed-in users can submit a checked business request');
select is(has_function_privilege(
  'anon', 'public.review_business_membership(uuid,boolean)', 'execute'
), false, 'anonymous clients cannot execute membership review');
select is(has_function_privilege(
  'authenticated', 'public.review_business_membership(uuid,boolean)', 'execute'
), true, 'signed-in admins can call the role-checked membership review');
select is(has_function_privilege(
  'anon', 'public.review_business_membership_with_note(uuid,boolean,text)', 'execute'
), false, 'anonymous clients cannot review membership requests with notes');
select is(has_function_privilege(
  'authenticated', 'public.review_business_membership_with_note(uuid,boolean,text)', 'execute'
), true, 'authenticated clients can call the checked membership review with notes');
select is(has_function_privilege(
  'anon', 'public.request_business_account_type_change(text)', 'execute'
), false, 'anonymous clients cannot request account type changes');
select is(has_function_privilege(
  'authenticated', 'public.request_business_account_type_change(text)', 'execute'
), true, 'authenticated clients can submit checked account type requests');
select is(has_function_privilege(
  'anon', 'public.review_account_type_change_request(uuid,boolean,text)', 'execute'
), false, 'anonymous clients cannot review account type requests');
select is(has_function_privilege(
  'authenticated', 'public.review_account_type_change_request(uuid,boolean,text)', 'execute'
), true, 'authenticated clients can call the role-checked account type review');
select is(has_function_privilege('anon', 'public.has_admin_role()', 'execute'), true,
  'RLS can call the safe anonymous admin-role predicate');
select is(has_function_privilege(
  'authenticated', 'public.has_membership_reviewer_role()', 'execute'
), true, 'authenticated RLS can call the membership reviewer predicate');

select * from finish();
rollback;
