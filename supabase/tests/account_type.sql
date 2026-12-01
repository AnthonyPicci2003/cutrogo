begin;

select plan(3);

insert into auth.users (id, email, raw_user_meta_data)
values
  ('e1000000-0000-4000-8000-000000000001', 'personal@example.test', '{"account_type":"personal"}'),
  ('e1000000-0000-4000-8000-000000000002', 'business@example.test', '{"account_type":"business"}');

select is((select account_type from public.profiles where id = 'e1000000-0000-4000-8000-000000000001'), 'personal',
  'personal registration creates a personal profile');
select is((select account_type from public.profiles where id = 'e1000000-0000-4000-8000-000000000002'), 'business',
  'business registration creates a business profile');

insert into public.businesses (id, municipality_id, name, slug, status)
select 'e2000000-0000-4000-8000-000000000001', id, 'Account type test', 'account-type-test', 'pending'
from public.municipalities where slug = 'cutro';

select throws_ok(
  $$insert into public.business_memberships (business_id, user_id, status)
    values ('e2000000-0000-4000-8000-000000000001', 'e1000000-0000-4000-8000-000000000001', 'pending')$$,
  '42501', null, 'personal profiles cannot create pending business memberships'
);

select * from finish();
rollback;
