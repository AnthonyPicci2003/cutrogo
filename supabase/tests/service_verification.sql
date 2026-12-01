begin;

select plan(3);

select throws_ok(
  $$insert into public.useful_services (municipality_id, title, category, status)
    select id, 'Service without source', 'test', 'published'
    from public.municipalities where slug = 'cutro'$$,
  '23514',
  null,
  'published services require a source and verification date'
);

select throws_ok(
  $$insert into public.useful_services (
      municipality_id, title, category, source_url, status
    )
    select id, 'Service without review date', 'test',
      'https://example.com/source', 'published'
    from public.municipalities where slug = 'cutro'$$,
  '23514',
  null,
  'a source alone is not enough to publish a service'
);

select lives_ok(
  $$insert into public.useful_services (
      municipality_id, title, category, source_url, verified_at, status
    )
    select id, 'Verified service fixture', 'test',
      'https://example.com/source', now(), 'published'
    from public.municipalities where slug = 'cutro'$$,
  'a verified service can be published'
);

select * from finish();
rollback;
