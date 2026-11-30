# Local development

## Requirements

- Node.js 22 or newer and npm.
- Flutter stable and Android tooling for mobile development.
- Docker and the Supabase CLI to run the local backend.

## Supabase

For hosted staging/production setup, Auth URLs, the first admin, and Edge
Function deployment, see [Supabase setup](supabase-setup.md).

From the repository root:

```sh
supabase start
supabase db reset
```

The seed file creates Cutro and starter categories. `supabase db reset`
recreates the local database and must not be used against production.

Copy the local API URL and anon/publishable key printed by `supabase start`
into `apps/admin/.env.local`:

```env
NEXT_PUBLIC_SUPABASE_URL=http://127.0.0.1:54321
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=your-local-publishable-or-anon-key
```

For the mobile client, pass the same values at launch:

```sh
flutter run -d chrome --dart-define=SUPABASE_URL=http://127.0.0.1:54321 --dart-define=SUPABASE_PUBLISHABLE_KEY=your-local-publishable-key
```

On Windows, from the repository root, you can instead load the URL and key from
`apps/admin/.env.local` and launch Flutter with:

```powershell
.\apps\mobile\run-local.ps1
```

To launch on an Android emulator, pass its device ID (for example,
`emulator-5554`); the script maps the local backend address to `10.0.2.2`
automatically:

```powershell
.\apps\mobile\run-local.ps1 -Device emulator-5554
```

Use `127.0.0.1` for desktop/web and `10.0.2.2` for the Android emulator.
Never put a `service_role` key in either client.

## Admin web

```sh
cd apps/admin
npm ci
npm run dev
```

The admin app is available at `http://localhost:3000`. If Supabase
environment variables are absent, it shows a setup message rather than
pretending that authentication or data operations succeeded.

## Flutter mobile

```powershell
.\apps\mobile\run-local.ps1
```

Without Supabase variables, public lists show an explicit backend
configuration state. To compile an iOS app, use macOS and Xcode.

## Checks

```sh
cd apps/admin
npm run lint
npx tsc --noEmit
npm run build

cd ../mobile
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

The initial administrator must be provisioned by a trusted operator using
the Supabase SQL editor or a protected server-side process. Never allow a
client to assign itself an administrative role.
