# CutroGo mobile

Flutter client for the CutroGo public app.

## Run with Supabase and address search

Pass configuration at build/run time; do not commit keys:

```powershell
flutter run `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY `
  --dart-define=GEOAPIFY_API_KEY=YOUR_GEOAPIFY_KEY
```

Geoapify address autocomplete returns both the selected address and its
coordinates. The free plan requires "Powered by Geoapify" attribution, which
is shown beside the address field. Mobile build-time values are extractable
from the app: monitor the key's usage and do not treat it as a server secret.
The admin app reads `GEOAPIFY_API_KEY` from `apps/admin/.env.local` on the
server.

The places map uses OpenStreetMap's public raster tiles and does not require an
API key. The app identifies its tile requests with its Android application ID
and uses `flutter_map`'s built-in tile cache. Public OSM tiles are best-effort;
follow the [tile usage policy](https://operations.osmfoundation.org/policies/tiles/)
and use a hosted OSM tile provider for workloads that need an SLA.
