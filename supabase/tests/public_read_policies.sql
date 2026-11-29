begin;

select plan(9);

insert into public.municipalities (name, slug)
values ('Test Municipality', 'test-rls')
on conflict (slug) do nothing;

insert into public.businesses (municipality_id, name, slug, status)
select id, 'Published RLS fixture', 'rls-public-fixture', 'published'
from public.municipalities
where slug = 'test-rls'
on conflict (municipality_id, slug) do update
set status = excluded.status;

insert into public.events (municipality_id, title, slug, starts_at, status)
select id, 'Published RLS event', 'rls-public-event', now(), 'published'
from public.municipalities
where slug = 'test-rls'
on conflict (municipality_id, slug) do update
set status = excluded.status;

insert into public.events (municipality_id, title, slug, starts_at, status)
select id, 'Draft RLS event', 'rls-private-event', now(), 'draft'
from public.municipalities
where slug = 'test-rls'
on conflict (municipality_id, slug) do update
set status = excluded.status;

insert into public.places (municipality_id, name, slug, status)
select id, 'Published RLS place', 'rls-public-place', 'published'
from public.municipalities
where slug = 'test-rls'
on conflict (municipality_id, slug) do update
set status = excluded.status;

insert into public.places (municipality_id, name, slug, status)
select id, 'Draft RLS place', 'rls-private-place', 'draft'
from public.municipalities
where slug = 'test-rls'
on conflict (municipality_id, slug) do update
set status = excluded.status;

insert into public.useful_services (
  municipality_id, title, category, source_url, verified_at, status
)
select id, 'Published RLS service', 'test', 'https://example.com/source', now(), 'published'
from public.municipalities
where slug = 'test-rls';

insert into public.useful_services (municipality_id, title, category, status)
select id, 'Draft RLS service', 'test', 'draft'
from public.municipalities
where slug = 'test-rls';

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

select is((select count(*)::integer from public.events where slug = 'rls-public-event'), 1,
  'anonymous visitors can read published events');
select is((select count(*)::integer from public.events where slug = 'rls-private-event'), 0,
  'anonymous visitors cannot read draft events');
select is((select count(*)::integer from public.places where slug = 'rls-public-place'), 1,
  'anonymous visitors can read published places');
select is((select count(*)::integer from public.places where slug = 'rls-private-place'), 0,
  'anonymous visitors cannot read draft places');
select is((select count(*)::integer from public.useful_services where title = 'Published RLS service'), 1,
  'anonymous visitors can read published services');
select is((select count(*)::integer from public.useful_services where title = 'Draft RLS service'), 0,
  'anonymous visitors cannot read draft services');
select is(has_table_privilege('anon', 'public.user_roles', 'select'), false,
  'anonymous visitors have no privilege to read global roles');

reset role;
select * from finish();
rollback;
