# UniGuard — Secure University Management System

**Version:** 2.1.0  
**Tagline:** Manage. Protect. Empower.

UniGuard is a Next.js + Supabase university management project. This package upgrades the original academic workspace while preserving its Supabase project, existing schema, authentication identities, and TOTP setup.

## Included capabilities

- Supabase email/password authentication with mandatory TOTP enrollment/verification before the workspace is rendered.
- Database-backed dashboard totals for students, staff, departments, courses, registrations, and profiles (subject to the signed-in user's RLS visibility).
- Database CRUD screens for students, staff, departments, courses, and registrations.
- Existing profile management for roles and account activation. Creating Auth identities is deliberately not exposed in the browser; provision identities through Supabase Auth first.
- Student soft-archive and restore (requires the v2 SQL migration).
- PostgreSQL academic audit log viewer for Super Admin accounts.
- Configuration snapshots containing department definitions and profile role mappings only; JSON export is available. A protected AAL2 Super Admin restore operation restores department definitions only.
- A clear handoff to Supabase Auth logs for provider-level login activity. The browser client cannot safely read internal Auth event logs.
- Responsive interface and CSV export for academic tables.

## Requirements

- Node.js 20.9+ (Node 22 LTS recommended)
- npm
- Existing Supabase project with the original UniGuard schema applied

## Local setup

1. Extract the ZIP.
2. Open a terminal in the `uniguard` folder.
3. Install dependencies:

   ```bash
   npm install
   ```

4. Copy `.env.example` to `.env.local` and set the values:

   ```env
   NEXT_PUBLIC_SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co
   NEXT_PUBLIC_SUPABASE_ANON_KEY=YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY
   ```

   The value can be the Supabase publishable key or legacy anon key. Never put a `service_role` or secret key in a `NEXT_PUBLIC_` variable.

5. In Supabase SQL Editor, run **once**:

   `supabase/migrations/20261129_uniguard_v2_upgrade.sql`

   This is an additive migration for the existing schema. Do not rerun `supabase/schema.sql` on the existing project. The migration adds recoverable student archive fields, indexes, audit redaction for the placeholder phone field, a last-active-Super-Admin lockout guard, and a protected department-only restore RPC with restore-event logging. It does not drop data or recreate accounts.

6. In Supabase Authentication → URL Configuration, add your local URL (for example `http://localhost:3000`) to the allowed redirect URLs.
7. Ensure the first administrator's `profiles` row exists, has `role = 'super_admin'`, and `is_active = true`. TOTP is required by the app.
8. Start the app:

   ```bash
   npm run dev
   ```

9. Open `http://localhost:3000`.

## Build and deploy

```bash
npm run lint
npm run build
npm run start
```

Deploy the `uniguard` project root to Vercel. Configure the two environment variables above in Vercel for Production (and Preview if needed). Add the deployed domain to Supabase Auth's allowed redirect URLs. Do not commit `.env.local`.

## Important security and scope notes

- Supabase Row Level Security is the authority for data access. UI visibility is not a security boundary.
- Role-gated policies in the original schema require JWT assurance level `aal2`; complete the TOTP challenge before database operations.
- New Auth users must be created through Supabase Authentication (or a trusted server-side admin workflow), then provisioned in `profiles`. This client application intentionally does not contain a service-role key.
- `phone_encrypted` in the original schema is only a placeholder. Do not store plaintext phone numbers in it. Real encryption requires a server-side endpoint/function and a separately managed encryption key.
- The original schema does not implement a custom password pepper. Supabase Auth manages password hashing. The assignment's salt/pepper demonstration must be presented as a separate educational demonstration, not as a claim about Supabase's internal password storage.
- Configuration snapshots are not full database backups. They contain department definitions and profile role mappings only. The restore RPC restores department names/codes only; it deliberately excludes profile role mappings, auth identities, and academic records. Downloaded JSON is a configuration export. Use Supabase managed backups for full database disaster recovery.
- Automatic role-map restore is intentionally disabled to prevent accidental privilege escalation or administrator lockout. A database trigger also prevents demoting or deactivating the final active Super Admin.
- Provider-level login history is available in Supabase Dashboard → Authentication → Logs. UniGuard does not mislabel academic audit events as login history.
- Demo student identities are synthetic. Do not enter real student personal data until privacy, retention, encryption, authorization, and institutional approval requirements have been reviewed.

## Main folders

- `app/` — Next.js application and styling
- `components/AuthGate.tsx` — Supabase Auth + TOTP gate
- `lib/` — Supabase browser client
- `supabase/schema.sql` — original initial schema (reference for a fresh installation only)
- `supabase/migrations/` — additive upgrade scripts for an existing installation

## Current limitations

This is an academic project release, not a certified production university information system. It does not provide automated Auth user provisioning, provider-level login-log ingestion inside UniGuard, full Supabase backup orchestration, role-map restore, server-side field encryption, or a custom password-pepper authentication implementation. The user/role screen manages existing profile rows only. Confirm RLS policies, test with non-admin roles, run the migration in a non-production copy first, and complete institutional security review before real deployment.
