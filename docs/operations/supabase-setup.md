# Supabase setup

This runbook follows [CutroGo's technical plan](../../CutroGo_Pianificazione_Tecnica.md).
It covers the local stack and the hosted projects used by the Flutter app and
the Next.js administration panel. Keep development, staging, and production in
separate Supabase projects. Never put a secret or `service_role` key in either
client or in this repository.

## What is already in the repository

- `supabase/config.toml` configures the local API, Auth redirects, and the four
  Storage buckets.
- `supabase/migrations/` contains the initial PostgreSQL schema, RLS policies,
  Storage policies, and the `delete-account` function's database dependencies.
- `supabase/seed.sql` adds only Cutro and starter categories. It contains no
  demo users or published demo content.
- `supabase/seed.local-demo.sql` is an optional UI fixture file and is not
  referenced by the Supabase CLI configuration. Never include it in hosted
  deployments.
- `supabase/functions/delete-account/` contains the account deletion Edge
  Function.
- `apps/admin/.env.example` shows the two public values required by the admin
  app. Copy it to `apps/admin/.env.local` and replace the placeholders.

## Local Supabase

Install Docker Desktop and the Supabase CLI, then run from the repository root:

```powershell
npx supabase start
npx supabase db reset
```

`db reset` erases and recreates the **local** database, then applies all
migrations and the development seed. Never use it against a hosted project.
The CLI prints the local API URL and public key. Put those values in
`apps/admin/.env.local`:

```env
NEXT_PUBLIC_SUPABASE_URL=http://127.0.0.1:54321
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=your-local-publishable-or-anon-key
```

The admin account-review page requires all migrations to be applied, including
`20261201000002_account_type_change_requests.sql`. To preview fictional
account-change requests locally, run the optional
`supabase/seed.local-demo.sql` against the local database only, for example:

```powershell
psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" -f supabase/seed.local-demo.sql
```

This fixture creates two pending requests for demo-only users so an admin can
approve or reject them. Never run it against staging or production.

Run the Flutter app with the same public values. Android emulators use
`10.0.2.2` to reach the host computer; desktop, web, and iOS simulators can use
`127.0.0.1`:

```powershell
cd apps/mobile
flutter run --dart-define=SUPABASE_URL=http://10.0.2.2:54321 --dart-define=SUPABASE_ANON_KEY=your-local-publishable-or-anon-key
```

The `SUPABASE_ANON_KEY` Dart define accepts the project's public anon or
publishable key. It is not a secret. Never substitute a secret/service-role
key.

Local Auth emails are captured by Mailpit at `http://localhost:54324`. The
local redirect scheme `it.cutrogo.mobile://login-callback/` is already allowed
and registered by the Android and iOS apps.

## Create hosted projects

Create separate Supabase projects for staging and production in the Supabase
Dashboard. Record each project's **project ref**, API URL, public publishable
key, and database password in a trusted password manager. Do not put the
database password, access token, or secret/service-role key in this repository
or in a mobile/web client.

For each project, configure **Authentication → URL Configuration**:

- Set the Site URL to the deployed admin site's canonical HTTPS origin.
- Add the admin local URL `http://localhost:3000/**` and each deployed admin
  callback URL.
- Add `it.cutrogo.mobile://login-callback/` for mobile email confirmation.
- Add any exact staging URLs to staging only; avoid broad production wildcards.

The mobile app sends that deep link as its email confirmation redirect, and
both native app manifests already register the URI scheme. Supabase uses Site
URL as the fallback when a flow does not provide a redirect. See the official
[redirect URL guide](https://supabase.com/docs/guides/auth/redirect-urls).

Keep email confirmation enabled for real users. Configure a custom SMTP
provider and test confirmation and recovery emails before inviting users; the
default Supabase mail service is restricted and is not intended for production.
See [Supabase custom SMTP](https://supabase.com/docs/guides/auth/auth-smtp).

## Apply the schema to a hosted project

Install the CLI if needed, authenticate, and link the intended project from the
repository root. Use the staging ref first:

```powershell
npx supabase login
npx supabase link --project-ref YOUR_STAGING_PROJECT_REF
npx supabase migration list --remote
npx supabase db push --dry-run --remote
npx supabase db push --remote
```

Review the dry run and migration list before applying. If the hosted database
already contains manually created schema, inspect and capture that schema
before pushing migrations; do not blindly overwrite or reset it. Repeat the
review and push steps for production only after staging has been checked. Do
not use `--include-seed` in production; the configured seed is for local
bootstrap, while optional fictional UI fixtures live in an unconfigured file.

After applying migrations, open **Project Settings → API** and copy the
project URL and public publishable key to `apps/admin/.env.local` for local web
development. Configure the same values as deployment environment variables
for the admin site. Build Flutter with the matching values, for example:

```powershell
flutter build appbundle --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_PUBLISHABLE_KEY
```

Use a separate URL and key for staging and production builds. The publishable
key is expected in clients; secret/service-role keys are never acceptable
there.

## Bootstrap the first administrator

1. In **Authentication → Users**, invite or create the administrator account
   with the intended email. The admin app is sign-in only; it does not expose
   administrator self-registration. Confirm the email if confirmation is
   enabled.
2. In that project's SQL Editor, run the one-time statement from
   [database access control](../database/access-control.md), replacing the
   placeholder email with the intended account email.
3. Sign in again and confirm the protected admin pages load. Subsequent role
   assignments are restricted to super admins in the app.

Never grant a role by adding a client-side field or by exposing a service-role
key.

## Deploy account deletion

The function requires the platform's Supabase URL, anon key, and service-role
key at runtime. Supabase supplies its reserved `SUPABASE_*` environment
variables to Edge Functions; do not copy them into app settings, commit them,
or try to set them as custom function secrets. Deploy separately to each
intended hosted project after linking it:

```powershell
npx supabase functions deploy delete-account --project-ref YOUR_PROJECT_REF
```

The function is configured with JWT verification enabled. Verify the function
appears in the Dashboard and test deletion using a disposable account in
staging before production.

## Release checks

- Confirm the Dashboard project ref before every remote operation.
- Confirm migrations are applied and RLS remains enabled on every exposed
  application table.
- Confirm only published catalog entries are readable anonymously and an
  unapproved business request cannot edit its business.
- Confirm admin login, owner membership approval, and Storage uploads work in
  staging.
- Confirm public business/event/place images load while user avatars remain
  private.
- Confirm account deletion works in staging.
- Configure backups and perform a recovery exercise before production.
- Run the SQL policy suite with `npx supabase test db` against the local stack.

The project's current local setup is documented in
[local development](local-development.md); the security rules and bootstrap
SQL live in [database access control](../database/access-control.md).
