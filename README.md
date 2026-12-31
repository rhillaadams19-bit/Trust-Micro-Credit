# Trust Micro-Credit — Owner Workspace

The main website is the owner/staff workspace for managing Trust Micro-Credit.

## Run locally
1. Install Node.js 20 or newer.
2. Run `npm install`.
3. Run `npm run dev`.
4. Build for deployment with `npm run build`.

## Access and security
- Owner sign-in uses Supabase Authentication.
- The signed-in user's `profiles` record must be active and have the `owner` role.
- Never place a Supabase service-role key in browser code.
- Keep database row-level security enabled and route sensitive writes through trusted server-side workflows.

## Current status
This is an owner-workspace prototype. Dashboard figures are illustrative. Customer registration and expense forms are previews and do not yet save records. Savings, deposits, withdrawals and live money movement remain disabled until secure backend workflows and applicable Ghanaian authorisation are in place.

The former customer portal source is retained under `src/archive/customer-portal/` for reference only; it is not part of the active website.
