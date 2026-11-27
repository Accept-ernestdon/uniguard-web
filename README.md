# UniGuard — Secure University Management System

A responsive university management web application built with Next.js, TypeScript and Supabase. Brand: **Manage. Protect. Empower.**

## Important project status

The supplied dashboard is a polished interactive frontend. The student add/search/export interactions currently use in-browser demo data. They are not yet persisted to a database. Supabase authentication is wired for passwordless email sign-in once credentials are supplied. Apply the SQL schema and complete the role bootstrap before using real university data. Dashboard figures are illustrative sample figures and must not be presented as verified institutional statistics.

## Requirements

- Windows 11
- Node.js 20.9+ (Node 22 recommended)
- Git
- GitHub account
- Vercel account
- Supabase account (free tier is sufficient for a classroom prototype)

## Run locally (Windows PowerShell)

```powershell
# Extract the project, then open PowerShell in the uniguard folder
npm install
Copy-Item .env.example .env.local
npm run dev
```

Open http://localhost:3000.

## Supabase setup

1. Create a Supabase project at https://supabase.com/dashboard.
2. In Project Settings → API, copy the Project URL and anon/public key.
3. Add them to `.env.local` as `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY`.
4. Open SQL Editor and run `supabase/schema.sql`.
5. Create the first administrator securely. Do not allow public self-registration as Super Admin. For a course demo, create an Auth user in Supabase Authentication and then insert a matching profile with role `super_admin` using the SQL editor, after verifying the user UUID.
6. In Authentication → URL Configuration, set the local and deployed Site URL / redirect URLs.
7. Enable and test MFA/TOTP in Supabase Auth if the project plan and configuration support it. Email OTP / magic-link sign-in is not the same thing as a second factor after password authentication; describe the exact flow implemented in the report.

## Deploy to Vercel

1. Create a new GitHub repository named `uniguard`.
2. Push this folder to that repository.
3. In Vercel, choose Add New → Project and import the `uniguard` repository.
4. Add `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` under Project Settings → Environment Variables.
5. Deploy. Add the deployed domain to Supabase Authentication URL Configuration and redeploy if environment variables change.

## Security design notes for the report

- Supabase Auth manages password storage and password hashing for its users; its internal salt/hash implementation is not directly exposed in this application. Do not claim a custom pepper implementation is active. A pepper requires a server-side secret and a custom authentication design that applies it consistently at enrollment and verification; never expose it to browser code.
- Sensitive columns such as `students.phone_encrypted` are placeholders for application-layer authenticated encryption. Do not store plaintext sensitive values in this column. Implement encryption with a server-only key (for example AES-256-GCM) before using it for real records.
- The included SQL enables PostgreSQL Row Level Security and role-aware policies. Review and test every policy before production use. Initial role assignment must be performed by a trusted administrator.
- Configuration snapshots are deliberately separate from academic business records. A restore workflow should only update allowlisted settings and role assignments, never students, staff, courses, registrations or auth identities. The schema includes snapshot and restore audit tables but not yet a complete restore UI/service.
- Archive, scheduled backups, restore execution, SMS OTP, and complete admin CRUD still require implementation. No AWS integration is included, per project scope.

## Demo dataset

The dashboard's chart and KPI values are clearly sample/demo values. The initial student list is a small UI sample, not the required 50+ database records. Seed the Supabase database with at least 50 synthetic student records and 50 registrations before the final demonstration; do not use real student personal data.

## Suggested Git commands

```powershell
git init
git add .
git commit -m "Build UniGuard university management web app"
git branch -M main
git remote add origin https://github.com/YOUR-USERNAME/uniguard.git
git push -u origin main
```
