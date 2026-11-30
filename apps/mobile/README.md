# CutroGo mobile

Flutter client for the CutroGo public app.

## Run with Supabase and address search

Pass configuration at build/run time; do not commit keys:

```powershell
flutter run `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY `
  --dart-define=GOOGLE_MAPS_API_KEY=YOUR_RESTRICTED_GOOGLE_KEY
```

Restrict the Google key to the mobile bundle/package identifiers and the Places
API. Mobile build-time values are extractable from the app and must not be
treated as server secrets. The admin app reads `GOOGLE_MAPS_API_KEY` from
`apps/admin/.env.local` on the server.
