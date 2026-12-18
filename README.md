# Trust Micro-Credit — full-stack starter

Brand: **Trust Micro-Credit** · **The best trusted savers** · Currency: GH₵ / GHS.

## Included
- Responsive public website with Home, About, Savings Services and Contact sections.
- Mobile-friendly navigation and tap-to-call contact link for 0501214114.
- Customer login and registration entry points from the public website.
- Supabase email/password registration and sign-in.
- Database-triggered permanent account numbers (`TMC-000001`, etc.).
- Customer savings dashboard and transaction history.
- Staff/admin customer list, customer account creation and verified cash/bank deposit posting.
- RLS policies and server-side database functions; balances are derived from completed ledger entries.
- Hubtel deliberately remains disabled until the institution has an approved merchant account and secure server-side credentials.

## Run immediately in demo mode
1. Install Node.js 20+.
2. Open this project folder in a terminal.
3. Run `npm install` then `npm run dev`.
4. Open the local URL printed by Vite.
5. Demo administrator login: `admin@trustmicrocredit.com` / `Admin123!`.
6. Use the public website buttons to open the sign-in or registration screen. Register a demo customer to test customer account creation and dashboards.

Demo data is stored in this browser's local storage. It is only for preview and testing; it is not secure, shared across devices, or suitable for real customers or money. Clear browser site data to reset the demo.

## Supabase project configuration
The deployment ZIP intentionally excludes `.env.local`. Configure `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` as environment variables in Vercel before deploying. These are browser-side public settings; never use a secret/service-role key. This only configures the client; it does not create tables or apply SQL automatically.

## Connect Supabase database
1. Create/open your Supabase project.
2. Because this project already has the earlier `profiles`, `customers`, and `transactions` tables, run the supplied `supabase/compatibility-migration.sql` in Supabase SQL Editor. It preserves the existing `customer_id`, `account_number`, `full_name`, and `balance` view columns and appends the fields the website needs. Do not rerun `supabase/schema.sql` over the existing database.
3. In Authentication > URL Configuration, set the Site URL and allowed redirect URLs for your eventual deployed domain.
4. The supplied `.env.local` already contains the project URL and publishable key. Keep it private from public repositories, and never replace the publishable key with a secret/service-role key. If you need to configure it again, use:
   - `VITE_SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co`
   - `VITE_SUPABASE_PUBLISHABLE_KEY=sb_publishable_...` (or your project's anon public key).
   Never use `sb_secret_...` or service_role in Vite/browser variables.
5. Restart the development server after adding `.env.local`.
6. Create your own administrator login using the app. In Supabase Authentication > Users, copy that user's UUID. In SQL Editor run:
   `update public.profiles set role='admin' where id='YOUR_AUTH_USER_UUID';`
   Sign out and back in to refresh role.
7. In Vercel, set the two environment variables, then deploy the repository using the Vite framework preset. The build command is `npm run build` and the output directory is `dist`.

## Account numbers
New self-registered users receive an account row through the `auth.users` trigger. Account numbers come from a PostgreSQL sequence, so concurrent signups cannot receive the same number. Staff-created walk-in accounts are also assigned from that sequence.

## Financial safety / limitations
- This is an operational application starter, not a certified core-banking platform.
- Staff cash/bank entries are completed ledger records; only enter amounts after independently confirming receipt.
- No customer-initiated withdrawals, interest, fees, loan servicing, bank account opening, KYC workflow, or Hubtel checkout/webhook is enabled in this release.
- Hubtel cannot be activated without an approved merchant account, API credentials, a deployed HTTPS server-side endpoint, callback signature/verification and reconciliation.
- Before accepting real public deposits or offering credit, obtain Ghana legal/regulatory advice and any required licences/approvals, implement KYC/AML, privacy, dispute handling, audit, backups, monitoring, penetration testing and operational controls.
- Do not manually expose secret/service-role keys. If a secret was shared in a chat or repository, rotate it.


## Not production-ready
The demo mode is browser-local only and must never be used to collect or record real customer funds. Supabase mode requires the SQL setup and secure administrator provisioning. Hubtel is not activated. Real withdrawals, customer verification, loan management, interest, fees, payment callbacks, regulatory compliance and security hardening remain future implementation work.


## Institution contact
Customer contact phone: 0501214114 (displayed as a tap-to-call link in the interface).
