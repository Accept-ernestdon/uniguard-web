# Safely replacing an existing UniGuard project

This release is designed to update the existing project without replacing your Supabase project or administrator account.

## Before replacing files

1. Stop the local Next.js server (`Ctrl + C` in its terminal).
2. Make a copy of the existing `.env.local` somewhere private. Never upload or commit it.
3. Keep the existing `.git` directory so your current GitHub repository connection and commit history remain intact.
4. Keep your existing Supabase project. Do not create a new project and do not rerun `supabase/schema.sql`.

## Replace the application source

1. Extract this ZIP.
2. Open its `uniguard` folder.
3. Copy its project files into your existing local `uniguard` folder, allowing source files to be replaced.
4. Do **not** replace or delete your existing `.git` directory or `.env.local` file. You may also leave `node_modules` in place; it will be refreshed by `npm install`.
5. Confirm `.env.local` still contains your existing Supabase project URL and publishable/anon key variable. Do not paste either value into chat.

## Database upgrade

1. Before changing the database, create or verify a Supabase backup.
2. Open Supabase SQL Editor.
3. Open `supabase/migrations/20261129_uniguard_v2_upgrade.sql` from this package and run it once.
4. Do not rerun the original `supabase/schema.sql` against the existing project.
5. If the migration reports an error, stop and share the error text (redact secrets); do not try random SQL changes.

## Local verification

```bash
npm install
npm run lint
npm run build
npm run dev
```

Then sign in using the existing administrator account and complete TOTP. Follow `DEPLOYMENT-CHECKLIST.md` and `SECURITY-AND-TEST-PLAN.md` before deploying.
