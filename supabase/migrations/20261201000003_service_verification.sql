alter table public.useful_services
  add constraint useful_services_published_source_check
  check (
    status <> 'published'
    or (source_url is not null and verified_at is not null)
  ) not valid;
