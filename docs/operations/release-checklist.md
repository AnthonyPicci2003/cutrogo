# MVP release checklist

- Configure distinct local, staging, and production Supabase projects.
- Apply and review all SQL migrations before each deployment.
- Verify the account-type and membership-review audit migrations and their SQL
  tests before enabling the business-account signup flow.
- Assign the first super admin through the protected SQL procedure in
  `docs/database/access-control.md`.
- Set the Next.js public Supabase URL and publishable key in each environment.
- Supply Flutter `SUPABASE_URL` and `SUPABASE_ANON_KEY` using build-time
  defines; never add a service-role key to either client.
- Deploy the `delete-account` Edge Function with platform-provided Supabase
  credentials; do not add those credentials to this repository.
- Set up backups, recovery tests, privacy policy, terms, and verified content
  sources before production.
- Follow [service content review](service-content-review.md): published
  services require a source and verification date and are reviewed every
  90 days.
- Run the web lint/typecheck/build, Flutter format/analyze/tests/debug Android
  build, and Supabase
  RLS tests against the release candidate.
- Test admin login, request approval/rejection, owner isolation, Storage uploads,
  and anonymous publication access in staging.
- Build iOS with macOS/Xcode; Windows builds do not replace iOS verification.
- Follow [mobile release preparation](mobile-release.md) for signing keys,
  package IDs, and platform-specific work that must stay outside the repository.
