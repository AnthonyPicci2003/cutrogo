begin;

drop trigger if exists businesses_protect_status on public.businesses;
create trigger businesses_protect_status
before update on public.businesses
for each row execute function public.prevent_member_status_changes();

revoke select on public.businesses, public.events from authenticated;
grant select (
  id, municipality_id, category_id, name, slug, short_description, description,
  logo_path, address, phone, email, website_url, whatsapp_number,
  latitude, longitude, status, created_at, updated_at
) on public.businesses to authenticated;
grant select (
  id, municipality_id, title, slug, summary, description, cover_path,
  starts_at, ends_at, venue_name, address, latitude, longitude,
  organizer_name, contact_url, price_label, status, created_at, updated_at
) on public.events to authenticated;

commit;
