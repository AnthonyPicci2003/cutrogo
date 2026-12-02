-- Optional local-only UI demo fixtures for CutroGo.
-- This file is intentionally not referenced by supabase/config.toml.
-- Re-running this file upserts the same rows instead of creating duplicates.
-- These are fictional examples; only Cutro is shown by the MVP interface.
-- SAFETY: never run this file or configure it as a seed for staging/production.
-- It contains fictional records marked as published for local UI development.

-- Municipality options include Cutrofiano for place administration; demo
-- business and content records remain focused on Cutro.
insert into public.municipalities (id, name, slug, province, region, country_code)
values
  ('10000000-0000-4000-8000-000000000001', 'Cutro', 'cutro', 'Crotone', 'Calabria', 'IT'),
  ('10000000-0000-4000-8000-000000000002', 'Crotone (demo)', 'crotone-demo', 'Crotone', 'Calabria', 'IT'),
  ('10000000-0000-4000-8000-000000000003', 'Isola di Capo Rizzuto (demo)', 'isola-capo-rizzuto-demo', 'Crotone', 'Calabria', 'IT'),
  ('10000000-0000-4000-8000-000000000004', 'San Mauro Marchesato (demo)', 'san-mauro-marchesato-demo', 'Crotone', 'Calabria', 'IT'),
  ('10000000-0000-4000-8000-000000000005', 'Roccabernarda (demo)', 'roccabernarda-demo', 'Crotone', 'Calabria', 'IT'),
  ('10000000-0000-4000-8000-000000000006', 'Cutrofiano', 'cutrofiano', 'Lecce', 'Puglia', 'IT')
on conflict (slug) do update set
  name = excluded.name,
  province = excluded.province,
  region = excluded.region,
  country_code = excluded.country_code;

-- Demo accounts exist only in the local Auth database. Their fixed IDs make
-- all sample references repeatable. They intentionally have no passwords.
insert into auth.users (id, email, raw_user_meta_data)
values
  ('11000000-0000-4000-8000-000000000001', 'demo.superadmin@cutrogo.local', '{"display_name":"Demo Super Admin"}'::jsonb),
  ('11000000-0000-4000-8000-000000000002', 'demo.admin@cutrogo.local', '{"display_name":"Demo Admin"}'::jsonb),
  ('11000000-0000-4000-8000-000000000003', 'demo.editor1@cutrogo.local', '{"display_name":"Demo Editor Uno"}'::jsonb),
  ('11000000-0000-4000-8000-000000000004', 'demo.editor2@cutrogo.local', '{"display_name":"Demo Editor Due"}'::jsonb),
  ('11000000-0000-4000-8000-000000000005', 'demo.editor3@cutrogo.local', '{"display_name":"Demo Editor Tre"}'::jsonb),
  ('11000000-0000-4000-8000-000000000006', 'demo.requester1@cutrogo.local', '{"display_name":"Demo Richiedente Uno"}'::jsonb),
  ('11000000-0000-4000-8000-000000000007', 'demo.requester2@cutrogo.local', '{"display_name":"Demo Richiedente Due"}'::jsonb)
on conflict (id) do update set
  email = excluded.email,
  raw_user_meta_data = excluded.raw_user_meta_data;

insert into public.profiles (id, display_name)
values
  ('11000000-0000-4000-8000-000000000001', 'Demo Super Admin'),
  ('11000000-0000-4000-8000-000000000002', 'Demo Admin'),
  ('11000000-0000-4000-8000-000000000003', 'Demo Editor Uno'),
  ('11000000-0000-4000-8000-000000000004', 'Demo Editor Due'),
  ('11000000-0000-4000-8000-000000000005', 'Demo Editor Tre'),
  ('11000000-0000-4000-8000-000000000006', 'Demo Richiedente Uno'),
  ('11000000-0000-4000-8000-000000000007', 'Demo Richiedente Due')
on conflict (id) do update set display_name = excluded.display_name;

-- Keep prior admin decisions when this optional fixture is re-run.
insert into public.account_type_change_requests (
  id, user_id, business_name, status, created_at
)
values
  ('61000000-0000-4000-8000-000000000001', '11000000-0000-4000-8000-000000000006', 'Associazione Demo Cutro', 'pending', now() - interval '2 days'),
  ('61000000-0000-4000-8000-000000000002', '11000000-0000-4000-8000-000000000007', 'Bottega Demo del Borgo', 'pending', now() - interval '1 day')
on conflict (id) do nothing;

insert into public.user_roles (user_id, role)
values
  ('11000000-0000-4000-8000-000000000001', 'super_admin'),
  ('11000000-0000-4000-8000-000000000002', 'admin'),
  ('11000000-0000-4000-8000-000000000003', 'editor'),
  ('11000000-0000-4000-8000-000000000004', 'editor'),
  ('11000000-0000-4000-8000-000000000005', 'editor')
on conflict (user_id, role) do nothing;

insert into public.business_categories (name, slug, description, sort_order, is_active)
values
  ('Ristorazione', 'ristorazione', 'Ristoranti, bar e locali demo.', 10, true),
  ('Alloggio', 'alloggio', 'Strutture ricettive demo.', 20, true),
  ('Negozi', 'negozi', 'Negozi e botteghe demo.', 30, true),
  ('Servizi', 'servizi', 'Servizi per residenti e visitatori demo.', 40, true),
  ('Professionisti', 'professionisti', 'Professionisti locali demo.', 50, true)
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

insert into public.businesses (
  id, municipality_id, category_id, name, slug, short_description,
  description, address, phone, email, website_url, whatsapp_number,
  latitude, longitude, status, created_by
)
values
  ('20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', (select id from public.business_categories where slug='ristorazione'), 'Trattoria del Borgo (demo)', 'trattoria-del-borgo-demo', 'Esempio di scheda ristorante.', 'Attività fittizia per provare la directory CutroGo.', 'Via Roma 10, Cutro', '+390000000101', 'trattoria@example.invalid', 'https://example.com/trattoria', '+390000000101', 39.0340, 16.9850, 'published', '11000000-0000-4000-8000-000000000001'),
  ('20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', (select id from public.business_categories where slug='alloggio'), 'Casa Ospiti Ionio (demo)', 'casa-ospiti-ionio-demo', 'Esempio di struttura ricettiva.', 'Alloggio fittizio per verificare schede, orari e preferiti.', 'Via Demo 20, Cutro', '+390000000102', 'ospitalita@example.invalid', 'https://example.com/ospitalita', '+390000000102', 39.0800, 17.1200, 'published', '11000000-0000-4000-8000-000000000002'),
  ('20000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000001', (select id from public.business_categories where slug='negozi'), 'Bottega del Capo (demo)', 'bottega-del-capo-demo', 'Esempio di negozio locale.', 'Scheda di esempio, senza riferimenti a un esercizio reale.', 'Piazza Demo 3, Cutro', '+390000000103', 'bottega@example.invalid', 'https://example.com/bottega', '+390000000103', 38.9600, 17.0950, 'published', '11000000-0000-4000-8000-000000000003'),
  ('20000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000001', (select id from public.business_categories where slug='servizi'), 'Sportello Servizi (demo)', 'sportello-servizi-demo', 'Esempio di scheda servizio.', 'Contenuto fittizio per testare ricerca e filtri.', 'Via Demo 5, Cutro', '+390000000104', 'servizi@example.invalid', 'https://example.com/servizi', '+390000000104', 39.1050, 16.9150, 'published', '11000000-0000-4000-8000-000000000004'),
  ('20000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000001', (select id from public.business_categories where slug='professionisti'), 'Studio Esempio (demo)', 'studio-esempio-demo', 'Esempio di profilo professionale.', 'Attività fittizia per coprire gli stati e le relazioni del database.', 'Via Demo 8, Cutro', '+390000000105', 'studio@example.invalid', 'https://example.com/studio', '+390000000105', 39.1300, 16.9600, 'published', '11000000-0000-4000-8000-000000000005')
on conflict (id) do update set
  municipality_id=excluded.municipality_id, category_id=excluded.category_id,
  name=excluded.name, slug=excluded.slug, short_description=excluded.short_description,
  description=excluded.description, address=excluded.address, phone=excluded.phone,
  email=excluded.email, website_url=excluded.website_url,
  whatsapp_number=excluded.whatsapp_number, latitude=excluded.latitude,
  longitude=excluded.longitude, status=excluded.status, created_by=excluded.created_by;

insert into public.business_memberships (business_id, user_id, membership_role, status)
values
  ('20000000-0000-4000-8000-000000000001', '11000000-0000-4000-8000-000000000001', 'owner', 'active'),
  ('20000000-0000-4000-8000-000000000002', '11000000-0000-4000-8000-000000000002', 'owner', 'active'),
  ('20000000-0000-4000-8000-000000000003', '11000000-0000-4000-8000-000000000003', 'owner', 'active'),
  ('20000000-0000-4000-8000-000000000004', '11000000-0000-4000-8000-000000000004', 'owner', 'active'),
  ('20000000-0000-4000-8000-000000000005', '11000000-0000-4000-8000-000000000005', 'owner', 'active')
on conflict (business_id, user_id) do update set
  membership_role=excluded.membership_role, status=excluded.status;

insert into public.business_hours (id, business_id, weekday, opens_at, closes_at, is_closed)
values
  ('21000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', 1, '08:00', '12:30', false),
  ('21000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000001', 1, '16:00', '20:00', false),
  ('21000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000002', 2, '09:00', '18:00', false),
  ('21000000-0000-4000-8000-000000000004', '20000000-0000-4000-8000-000000000003', 3, null, null, true),
  ('21000000-0000-4000-8000-000000000005', '20000000-0000-4000-8000-000000000004', 4, '09:00', '13:00', false),
  ('21000000-0000-4000-8000-000000000006', '20000000-0000-4000-8000-000000000005', 5, '10:00', '17:00', false)
on conflict (id) do update set
  business_id=excluded.business_id, weekday=excluded.weekday,
  opens_at=excluded.opens_at, closes_at=excluded.closes_at, is_closed=excluded.is_closed;

insert into public.business_images (id, business_id, storage_path, alt_text, sort_order)
values
  ('22000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', 'demo/business-1/cover.jpg', 'Immagine dimostrativa ristorante', 0),
  ('22000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000002', 'demo/business-2/cover.jpg', 'Immagine dimostrativa alloggio', 0),
  ('22000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000003', 'demo/business-3/cover.jpg', 'Immagine dimostrativa negozio', 0),
  ('22000000-0000-4000-8000-000000000004', '20000000-0000-4000-8000-000000000004', 'demo/business-4/cover.jpg', 'Immagine dimostrativa servizio', 0),
  ('22000000-0000-4000-8000-000000000005', '20000000-0000-4000-8000-000000000005', 'demo/business-5/cover.jpg', 'Immagine dimostrativa professionista', 0)
on conflict (id) do update set
  business_id=excluded.business_id, storage_path=excluded.storage_path,
  alt_text=excluded.alt_text, sort_order=excluded.sort_order;

insert into public.events (
  id, municipality_id, title, slug, summary, description, starts_at, ends_at,
  venue_name, address, latitude, longitude, organizer_name, contact_url,
  price_label, status, created_by
)
values
  ('30000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', 'Passeggiata culturale (demo)', 'passeggiata-culturale-demo', 'Evento dimostrativo gratuito.', 'Evento fittizio per verificare il calendario.', '2030-05-10 09:00:00+02', '2030-05-10 11:00:00+02', 'Centro storico (demo)', 'Cutro', 39.0340, 16.9850, 'CutroGo Demo', 'https://example.com/evento-1', 'Gratuito', 'published', '11000000-0000-4000-8000-000000000001'),
  ('30000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', 'Concerto in piazza (demo)', 'concerto-piazza-demo', 'Musica dal vivo, esempio.', 'Evento fittizio per testare filtri e pagine evento.', '2030-06-12 20:00:00+02', '2030-06-12 22:00:00+02', 'Piazza demo', 'Crotone', 39.0800, 17.1200, 'CutroGo Demo', 'https://example.com/evento-2', 'Gratuito', 'published', '11000000-0000-4000-8000-000000000002'),
  ('30000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000001', 'Laboratorio per famiglie (demo)', 'laboratorio-famiglie-demo', 'Attività dimostrativa per famiglie.', 'Evento fittizio per provare le relazioni tra categorie.', '2030-07-14 10:00:00+02', '2030-07-14 12:00:00+02', 'Spazio demo', 'Isola di Capo Rizzuto', 38.9600, 17.0950, 'CutroGo Demo', 'https://example.com/evento-3', 'Su prenotazione', 'published', '11000000-0000-4000-8000-000000000003'),
  ('30000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000001', 'Camminata sportiva (demo)', 'camminata-sportiva-demo', 'Percorso dimostrativo non reale.', 'Evento fittizio per testare date, mappe e stati.', '2030-08-18 08:30:00+02', '2030-08-18 10:30:00+02', 'Punto di ritrovo demo', 'San Mauro Marchesato', 39.1050, 16.9150, 'CutroGo Demo', 'https://example.com/evento-4', 'Gratuito', 'published', '11000000-0000-4000-8000-000000000004'),
  ('30000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000001', 'Mostra temporanea (demo)', 'mostra-temporanea-demo', 'Scheda esempio per una mostra.', 'Evento fittizio per coprire collegamenti e contenuti del catalogo.', '2030-09-21 17:00:00+02', '2030-09-21 19:00:00+02', 'Sala demo', 'Roccabernarda', 39.1300, 16.9600, 'CutroGo Demo', 'https://example.com/evento-5', 'Ingresso libero', 'published', '11000000-0000-4000-8000-000000000005')
on conflict (id) do update set
  municipality_id=excluded.municipality_id, title=excluded.title, slug=excluded.slug,
  summary=excluded.summary, description=excluded.description,
  starts_at=excluded.starts_at, ends_at=excluded.ends_at, venue_name=excluded.venue_name,
  address=excluded.address, latitude=excluded.latitude, longitude=excluded.longitude,
  organizer_name=excluded.organizer_name, contact_url=excluded.contact_url,
  price_label=excluded.price_label, status=excluded.status, created_by=excluded.created_by;

insert into public.event_category_links (event_id, category_id)
values
  ('30000000-0000-4000-8000-000000000001', (select id from public.event_categories where slug='cultura')),
  ('30000000-0000-4000-8000-000000000002', (select id from public.event_categories where slug='musica')),
  ('30000000-0000-4000-8000-000000000003', (select id from public.event_categories where slug='famiglie')),
  ('30000000-0000-4000-8000-000000000004', (select id from public.event_categories where slug='sport')),
  ('30000000-0000-4000-8000-000000000005', (select id from public.event_categories where slug='tradizioni'))
on conflict (event_id, category_id) do nothing;

insert into public.places (
  id, municipality_id, name, slug, description, address,
  latitude, longitude, website_url, status
)
values
  ('40000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', 'Belvedere demo di Cutro', 'belvedere-demo-cutro', 'Luogo fittizio di esempio, non usare per indicazioni reali.', 'Cutro (demo)', 39.0340, 16.9850, 'https://example.com/luogo-1', 'published'),
  ('40000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', 'Percorso urbano demo', 'percorso-urbano-demo', 'Scheda di esempio per il catalogo luoghi.', 'Cutro (demo)', 39.0800, 17.1200, 'https://example.com/luogo-2', 'published'),
  ('40000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000001', 'Area panoramica demo', 'area-panoramica-demo', 'Contenuto dimostrativo senza coordinate turistiche verificate.', 'Cutro (demo)', 38.9600, 17.0950, 'https://example.com/luogo-3', 'published'),
  ('40000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000001', 'Spazio culturale demo', 'spazio-culturale-demo', 'Scheda fittizia per testare la navigazione.', 'Cutro (demo)', 39.1050, 16.9150, 'https://example.com/luogo-4', 'published'),
  ('40000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000001', 'Punto di interesse demo', 'punto-interesse-demo', 'Luogo di esempio per le viste mappa e dettaglio.', 'Cutro (demo)', 39.1300, 16.9600, 'https://example.com/luogo-5', 'published')
on conflict (id) do update set
  municipality_id=excluded.municipality_id, name=excluded.name, slug=excluded.slug,
  description=excluded.description, address=excluded.address, latitude=excluded.latitude,
  longitude=excluded.longitude, website_url=excluded.website_url, status=excluded.status;

insert into public.useful_services (
  id, municipality_id, title, category, description, phone, website_url,
  address, source_url, verified_at, status
)
values
  ('50000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', 'Servizio demo informazioni', 'informazioni', 'Scheda fittizia di servizio, non usare come contatto reale.', '+390000000201', 'https://example.com/servizio-1', 'Cutro (demo)', 'https://example.com/fonte-1', '2026-01-01 12:00:00+01', 'published'),
  ('50000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', 'Servizio demo mobilità', 'mobilita', 'Contenuto di esempio per verificare categorie e ricerche.', '+390000000202', 'https://example.com/servizio-2', 'Cutro (demo)', 'https://example.com/fonte-2', '2026-01-02 12:00:00+01', 'published'),
  ('50000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000001', 'Servizio demo assistenza', 'assistenza', 'Scheda dimostrativa con fonte e verifica valorizzate.', '+390000000203', 'https://example.com/servizio-3', 'Cutro (demo)', 'https://example.com/fonte-3', '2026-01-03 12:00:00+01', 'published'),
  ('50000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000001', 'Servizio demo cultura', 'cultura', 'Dato fittizio per provare la sezione servizi utili.', '+390000000204', 'https://example.com/servizio-4', 'Cutro (demo)', 'https://example.com/fonte-4', '2026-01-04 12:00:00+01', 'published'),
  ('50000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000001', 'Servizio demo emergenze', 'emergenze', 'Scheda fittizia: non è un riferimento di emergenza.', '+390000000205', 'https://example.com/servizio-5', 'Cutro (demo)', 'https://example.com/fonte-5', '2026-01-05 12:00:00+01', 'published')
on conflict (id) do update set
  municipality_id=excluded.municipality_id, title=excluded.title, category=excluded.category,
  description=excluded.description, phone=excluded.phone, website_url=excluded.website_url,
  address=excluded.address, source_url=excluded.source_url,
  verified_at=excluded.verified_at, status=excluded.status;

insert into public.favorite_businesses (user_id, business_id)
values
  ('11000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001'),
  ('11000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000002'),
  ('11000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000003'),
  ('11000000-0000-4000-8000-000000000004', '20000000-0000-4000-8000-000000000004'),
  ('11000000-0000-4000-8000-000000000005', '20000000-0000-4000-8000-000000000005')
on conflict (user_id, business_id) do nothing;

insert into public.favorite_events (user_id, event_id)
values
  ('11000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001'),
  ('11000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000002'),
  ('11000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000003'),
  ('11000000-0000-4000-8000-000000000004', '30000000-0000-4000-8000-000000000004'),
  ('11000000-0000-4000-8000-000000000005', '30000000-0000-4000-8000-000000000005')
on conflict (user_id, event_id) do nothing;

insert into public.favorite_places (user_id, place_id)
values
  ('11000000-0000-4000-8000-000000000001', '40000000-0000-4000-8000-000000000001'),
  ('11000000-0000-4000-8000-000000000002', '40000000-0000-4000-8000-000000000002'),
  ('11000000-0000-4000-8000-000000000003', '40000000-0000-4000-8000-000000000003'),
  ('11000000-0000-4000-8000-000000000004', '40000000-0000-4000-8000-000000000004'),
  ('11000000-0000-4000-8000-000000000005', '40000000-0000-4000-8000-000000000005')
on conflict (user_id, place_id) do nothing;
