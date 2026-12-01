# Database access control

Every application table exposed through Supabase has row-level security
enabled. Table grants and RLS policies are both required: grants enable only
the operations each client needs, while policies constrain which rows those
operations can touch. The hardening migration revokes broad default grants
for `anon` and `authenticated`, then grants back explicit access for the MVP.
The trusted `service_role` keeps full table access for server-side account
deletion and must never be used in a client.
Public clients can read published catalog entries. Admin/editor access is
derived from `user_roles`; business owners gain write access only through an
`active` row in `business_memberships`.

`profiles.account_type` controls which onboarding area the mobile app shows:
existing profiles default to `personal`, while new signups can select
`personal` or `business`. A pending membership insert requires a business
profile. This account type does not grant catalog access: the active membership
and RLS policies remain mandatory for edits. The admin review RPC records the
reviewer, timestamp, and required rejection reason.

## Initial super admin

The first super admin must be assigned by a trusted operator after creating
the account in Supabase Auth. Run this statement in the Supabase SQL editor
for the intended account:

```sql
insert into public.user_roles (user_id, role)
select id, 'super_admin'
from auth.users
where email = 'ADMIN_ACCOUNT_EMAIL'
on conflict (user_id, role) do nothing;
```

Replace the placeholder with the administrator account email; do not commit
the real address or credentials. Subsequent role assignments are available
only in the admin panel to super admins. A normal client cannot assign itself
roles.

The last super-admin role is protected by a database trigger. Editors can
manage catalog content, but only `admin` and `super_admin` accounts can read
or review business membership requests.

## Business-owner workflow

The mobile app submits a new business request through the
`submit_business_request` database function. It creates a `pending` business
and `pending` membership atomically. Requests to manage an existing published
business use `request_business_membership`. Neither grants write access.

Direct client inserts, updates, and deletes on `business_memberships` are
revoked. Requests must go through the checked RPCs, and only the review RPC can
change a pending membership to active or revoked. A submitted business creator
can read their own pending request; active members can edit content but cannot
change the business identity, municipality, creator, or publication status.

An admin reviews requests through `review_business_membership`. Approval
activates the membership and publishes a newly submitted business; rejection
revokes the membership. Owners cannot change publication status themselves,
and administrators cannot approve their own membership requests.

## Storage

`business-media`, `event-media`, and `place-media` are public image buckets;
their public URLs can be downloaded without listing object metadata. Upload,
update, and delete operations require an admin/editor role or an active
membership for the business folder. `user-avatars` stays private, with access
limited to the user and admins. All buckets restrict uploads to JPEG, PNG, or
WebP and enforce their configured size limits. Private keys remain server-side.

Database constraints validate slugs, URLs, coordinates, opening intervals,
event timestamps, and source plus verification date for published useful
services. `business_hours` permits multiple rows per weekday for split shifts.
Event instants are stored as `timestamptz`; clients display them in
`Europe/Rome`.

Clients receive explicit column grants for businesses and events that exclude
the internal `created_by` auth UUID. App queries select their required fields
explicitly so the creator identifier is not exposed through `select(*)`.

Run the pgTAP RLS and privilege checks with:

```sh
supabase test db
```
