insert into public.municipalities (name, slug, province, region, country_code)
values ('Cutro', 'cutro', 'Crotone', 'Calabria', 'IT')
on conflict (slug) do nothing;

insert into public.business_categories (name, slug, sort_order)
values
  ('Ristorazione', 'ristorazione', 10),
  ('Alloggio', 'alloggio', 20),
  ('Negozi', 'negozi', 30),
  ('Servizi', 'servizi', 40),
  ('Professionisti', 'professionisti', 50)
on conflict (slug) do nothing;

insert into public.event_categories (name, slug, sort_order)
values
  ('Cultura', 'cultura', 10),
  ('Musica', 'musica', 20),
  ('Tradizioni', 'tradizioni', 30),
  ('Sport', 'sport', 40)
on conflict (slug) do nothing;
