begin;

select plan(3);

insert into public.municipalities (name, slug)
values ('Test Municipality', 'test-rls')
on conflict (slug) do nothing;

insert into public.businesses (municipality_id, name, slug, status)
select id, 'Published RLS fixture', 'rls-public-fixture', 'published'
from public.municipalities
where slug = 'test-rls'
on conflict (municipality_id, slug) do update
set status = excluded.status;

insert into public.businesses (municipality_id, name, slug, status)
select id, 'Draft RLS fixture', 'rls-private-fixture', 'draft'
from public.municipalities
where slug = 'test-rls'
on conflict (municipality_id, slug) do update
set status = excluded.status;

set local role anon;

select is(
  (select count(*)::integer from public.businesses where slug = 'rls-public-fixture'),
  1,
  'anonymous visitors can read published businesses'
);

select is(
  (select count(*)::integer from public.businesses where slug = 'rls-private-fixture'),
  0,
  'anonymous visitors cannot read draft businesses'
);

select is(
  (select count(*)::integer from public.user_roles),
  0,
  'anonymous visitors cannot read global roles'
);

reset role;
select * from finish();
rollback;
