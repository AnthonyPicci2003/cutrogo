-- Minimal bootstrap data for local development.
-- No demo users or published content are included in the configured seed.
insert into public.municipalities (name, slug, province, region, country_code)
values
  ('Cutro', 'cutro', 'Crotone', 'Calabria', 'IT'),
  ('Cutrofiano', 'cutrofiano', 'Lecce', 'Puglia', 'IT')
on conflict (slug) do update set
  name = excluded.name,
  province = excluded.province,
  region = excluded.region,
  country_code = excluded.country_code;

insert into public.business_categories (name, slug, description, sort_order, is_active)
values
  ('Ristorazione', 'ristorazione', 'Ristoranti, bar e locali.', 10, true),
  ('Alloggio', 'alloggio', 'Strutture ricettive.', 20, true),
  ('Negozi', 'negozi', 'Negozi e botteghe.', 30, true),
  ('Servizi', 'servizi', 'Servizi per residenti e visitatori.', 40, true),
  ('Professionisti', 'professionisti', 'Professionisti locali.', 50, true)
on conflict (slug) do update set
  name = excluded.name,
  description = excluded.description,
  sort_order = excluded.sort_order,
  is_active = excluded.is_active;

insert into public.event_categories (name, slug, sort_order, is_active)
values
  ('Cultura', 'cultura', 10, true),
  ('Musica', 'musica', 20, true),
  ('Tradizioni', 'tradizioni', 30, true),
  ('Sport', 'sport', 40, true),
  ('Famiglie', 'famiglie', 50, true)
on conflict (slug) do update set
  name = excluded.name,
  sort_order = excluded.sort_order,
  is_active = excluded.is_active;
