# UniGuard v2.1 deployment checklist

## Before local testing
- [ ] Keep the existing Supabase project; do not create a replacement.
- [ ] Keep the existing administrator Auth user and verified TOTP factor.
- [ ] Apply `supabase/migrations/20261129_uniguard_v2_upgrade.sql` once in Supabase SQL Editor.
- [ ] Verify the migration completes successfully.
- [ ] Confirm it creates `students.archived_at`, `students.archived_by`, `students.archive_reason`, the last-Super-Admin protection trigger, and `restore_configuration_snapshot(uuid)`.
- [ ] Create `.env.local` from `.env.example`; use only the publishable/anon key.
- [ ] Confirm `.env.local` is ignored by Git.
- [ ] Add `http://localhost:3000` to Supabase Auth allowed redirect URLs.

## Local functional tests
- [ ] Sign in with the existing Super Admin account.
- [ ] Complete the authenticator challenge and confirm the workspace opens.
- [ ] Confirm dashboard totals match the rows visible in Supabase.
- [ ] View the 50 seeded demo students.
- [ ] Add a synthetic student; confirm it appears in Supabase and the app.
- [ ] Edit the synthetic student; confirm the update persists.
- [ ] Archive the synthetic student; confirm it disappears from Students and appears in Archive.
- [ ] Restore the synthetic student; confirm it returns to Students.
- [ ] Create/edit a synthetic staff member, department and course.
- [ ] Create and remove a synthetic course registration.
- [ ] Check that audit events are generated and visible to Super Admin.
- [ ] Update an existing profile role only with a deliberate test account; never demote the only Super Admin.
- [ ] Create and download a configuration snapshot.
- [ ] Restore a test snapshot and verify that only department names/codes are restored and a `restore_events` row is recorded.
- [ ] Verify the last active Super Admin cannot be demoted or deactivated.
- [ ] Confirm a non-admin account cannot perform administrator-only operations.
- [ ] Run `npm run lint` and `npm run build`.

## Vercel
- [ ] Push the tested source to the existing GitHub repository.
- [ ] Import the existing repository into Vercel (or update its existing project).
- [ ] Set `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` in Vercel.
- [ ] Deploy the `uniguard` folder as the project root.
- [ ] Add the production domain to Supabase Auth allowed redirect URLs.
- [ ] Test sign-in, TOTP, read/write operations, and role restrictions on the deployed domain.
- [ ] Do not publish real student data before institutional security and privacy review.

## Rollback
The v2 migration is additive and does not delete records. If an application issue occurs, roll back the Git deployment to the previous commit. Do not drop the new columns while archived student rows may exist.
