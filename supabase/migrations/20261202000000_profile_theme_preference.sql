alter table public.profiles
  add column if not exists theme_preference text not null default 'system'
  check (theme_preference in ('system', 'light', 'dark'));

comment on column public.profiles.theme_preference is
  'Preferenza tema UI: system = automatico, light = chiaro, dark = scuro';
