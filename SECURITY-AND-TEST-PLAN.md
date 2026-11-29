# UniGuard 2.1 — Security and functional test plan

## Test environment

Use a non-production Supabase project or synthetic records. Never use real student data for classroom testing. Keep `.env.local` and all secret keys outside Git.

## Authentication and MFA

1. Sign in with a provisioned Auth user and complete TOTP verification.
2. Confirm the workspace is not rendered before AAL2.
3. Sign out and verify the protected workspace is no longer available.
4. Disable a test profile and confirm the account is blocked by the application gate.

## Role and database access

1. Test Super Admin and Academic Officer separately.
2. Test Lecturer read access and confirm write operations are rejected by PostgreSQL RLS.
3. Test Student access and confirm academic administration records are not exposed.
4. Attempt profile role changes with a non-Super-Admin account; confirm RLS denies them.
5. With only one active Super Admin, attempt to demote/deactivate that profile; confirm the database trigger rejects the update.

## Academic records

1. Confirm the seeded synthetic students and registrations are visible according to RLS.
2. Create and edit synthetic student, staff, department and course rows.
3. Create a registration; test the duplicate registration constraint.
4. Archive a synthetic student and restore it. Confirm the row remains in the database throughout.
5. Export CSV and confirm the `phone_encrypted` placeholder is not included.

## Audit and configuration recovery

1. Perform a student/staff/course/registration write and verify a trigger-generated audit event.
2. Create and export a configuration snapshot.
3. Restore a test snapshot as an AAL2 Super Admin. Verify only department names/codes are changed and a restore event is recorded.
4. Confirm profile role mappings, Auth identities and academic records are not modified by configuration restore.
5. Confirm full database recovery is handled through Supabase managed backups, not the UniGuard configuration snapshot.

## Known boundaries

- Supabase Auth provider-level login logs are inspected in the Supabase Dashboard, not represented as UniGuard audit events.
- New Auth identities must be provisioned through Supabase Auth or a trusted server-side process. The browser bundle must never contain a service-role key.
- `phone_encrypted` is a placeholder, not a production encryption implementation. Do not put plaintext phone numbers in it.
- Supabase Auth handles password storage. The project's salt/pepper assignment demonstration is educational and separate from Supabase's internal implementation.
- The app and migration require a successful local production build and live Supabase tests before production deployment.
