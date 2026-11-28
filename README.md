# CutroGo

CutroGo is a monorepo for the public Flutter app, business-owner tools, the
Next.js administration panel, and the shared Supabase backend.

## Repository layout

- `apps/mobile`: Flutter app for residents, visitors, and approved business owners.
- `apps/admin`: Next.js administration panel.
- `supabase`: local Supabase configuration, SQL migrations, and seed data.
- `docs`: setup and operational documentation.

## Local setup

See [docs/operations/local-development.md](docs/operations/local-development.md)
for prerequisites, environment variables, and run commands. Public browsing
works without credentials; authenticated and database-backed features require a
configured Supabase project.

For complete local, staging, and production Supabase setup, see
[docs/operations/supabase-setup.md](docs/operations/supabase-setup.md).

Never commit `.env` files, private keys, or Supabase `service_role` credentials.
