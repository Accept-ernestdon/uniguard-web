# UniGuard deployment checklist

## Before sharing the live link
- [ ] Create Supabase project and configure URL + anon key.
- [ ] Apply `supabase/schema.sql` in SQL Editor.
- [ ] Create first administrator identity and profile securely.
- [ ] Configure Supabase allowed redirect URLs for localhost and Vercel domain.
- [ ] Configure email provider and test sign-in email delivery.
- [ ] Enable and test TOTP MFA if required for the assignment.
- [ ] Test RLS with at least two different roles; verify unauthorized reads/writes are rejected.
- [ ] Populate at least 50 synthetic students and 50 registrations (seed SQL is included).
- [ ] Confirm dashboard demo metrics are labeled as illustrative, or replace them with database-derived counts.
- [ ] Do not enter real student personal data until encryption, access rules and backups are tested.
- [ ] Add environment variables in Vercel; never commit `.env.local` or secret keys.
- [ ] Test deployed app on desktop and mobile browser sizes.

## Feature truth table

| Feature | Current package state |
|---|---|
| Responsive dashboard UI | Implemented |
| Student search / add / CSV export | Browser-session demo only |
| Supabase email sign-in request | Wired; requires credentials and provider setup |
| PostgreSQL tables and RLS policies | SQL supplied; must be applied and tested |
| Argon2/salt/pepper custom implementation | Not implemented; Supabase Auth owns password hashing |
| TOTP second factor | Requires Supabase MFA setup and UI integration |
| Encrypted sensitive fields | Schema placeholder only; encryption service not implemented |
| Archive workflow | Schema supplied; workflow not implemented |
| Configuration-only restore | Snapshot/audit schema supplied; restore service not implemented |
| Automated backups | Not implemented; no AWS integration by instruction |
