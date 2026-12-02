insert into public.municipalities (name, slug, province, region, country_code)
values ('Cutrofiano', 'cutrofiano', 'Lecce', 'Puglia', 'IT')
on conflict (slug) do update set
  name = excluded.name,
  province = excluded.province,
  region = excluded.region,
  country_code = excluded.country_code;
