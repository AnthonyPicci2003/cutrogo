# Database access control

Every application table exposed through Supabase has row-level security
enabled in the initial migration. Public clients can read only published
catalog entries. Admin/editor access is derived from `user_roles`; business
owners gain write access only through an `active` row in
`business_memberships`.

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

## Business-owner workflow

The mobile app submits a new business request through the
`submit_business_request` database function. It creates a `pending` business
and `pending` membership atomically. Requests to manage an existing published
business use `request_business_membership`. Neither grants write access.

An admin reviews requests through `review_business_membership`. Approval
activates the membership and publishes a newly submitted business; rejection
revokes the membership. Owners cannot change publication status themselves.

## Storage

Public image buckets allow reads only. Uploads require an admin role or an
active membership for the business folder. Private keys remain server-side.

Run the pgTAP policy checks with:

```sh
supabase test db
```
