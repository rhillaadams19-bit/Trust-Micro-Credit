# Trust Micro-Credit — Customer Portal

Standalone customer-facing Vite + React application.

## Setup
1. Install Node.js 20 or newer.
2. Run `npm install`.
3. Copy `.env.example` to `.env.local`.
4. Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`.
5. Run `npm run dev`; build with `npm run build`.

## Supabase configuration required
- Enable Phone authentication.
- Configure an SMS provider and test delivery to Ghanaian numbers.
- Configure allowed redirect URLs for the local and production website.
- Keep the publishable/anon key in the browser only. Never put a service-role key in this app.
- The database must retain RLS. Balances and transactions are read-only customer views.
- Staff/admin services must approve account-link and withdrawal requests using a trusted server-side workflow.

## Important
This is a customer portal starter, not a live banking core. It does not post deposits, approve withdrawals, alter balances, or verify account ownership by itself. Those functions require secure integration to the institution's authoritative financial system and operational controls.
