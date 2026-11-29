# First Super Administrator setup

UniGuard deliberately has no public sign-up flow and does not allow a user to choose their own role. Provision the first administrator from the Supabase dashboard.

1. In Supabase, open **Authentication → Users → Add user**.
2. Enter your own email address and a strong password. Confirm the user if the dashboard offers that option. Do not share the password with anyone.
3. Copy the new user's UUID from the Users table.
4. Open **SQL Editor → New query** and run the statement below after replacing the two placeholders with your own values. Use the exact UUID from Supabase and the same email used to create the Auth user.

```sql
insert into public.profiles (id, full_name, email, role, is_active)
values (
  'PASTE-AUTH-USER-UUID-HERE',
  'YOUR FULL NAME HERE',
  'YOUR-EMAIL-HERE',
  'super_admin',
  true
);
```

5. In **Authentication → URL Configuration**, add `http://localhost:3000` to the allowed redirect URLs. Password sign-in is used by the current UniGuard login gate.
6. Configure the app's `.env.local` from `.env.example` using the Supabase Project URL and **publishable** key. Never use the `service_role` or secret key in a `NEXT_PUBLIC_` variable.
7. Sign in to UniGuard. On first sign-in, the application requires TOTP enrollment. Scan the QR code with Google Authenticator or Microsoft Authenticator, then enter the six-digit code to verify it. Subsequent sign-ins require a fresh TOTP code.

## MFA enforcement

The app checks the Supabase Auth assurance level and does not render the workspace until the session reaches AAL2. The SQL helper `has_any_role` also requires the JWT `aal` claim to be `aal2` for role-gated policies. Test this with separate accounts and roles before presenting the project.

## Important operational notes

- TOTP is implemented through Supabase Auth MFA. Enable TOTP MFA in Supabase Authentication settings if it is not already enabled for the project.
- Keep recovery codes/backup access procedures documented for the administrator. Do not store authenticator secrets in the database or source repository.
- The student, staff, course and registration tables are protected by RLS. The included seed statements create fictional demo records only.
- This is a classroom project baseline, not a production security certification. Review RLS policies, account recovery, rate limits, backup strategy and deployment settings before real institutional use.
