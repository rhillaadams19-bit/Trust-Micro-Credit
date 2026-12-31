# Trust Micro-Credit

This repository is organised as a two-portal workspace.

## Applications

- `apps/owner-portal/` — owner/staff workspace (static prototype).
- `apps/customer-portal/` — customer-facing Vite + React application.

Each application has its own entry point and should be deployed as a separate Vercel project with its respective **Root Directory** selected.

## Important

The customer portal currently expects its own Supabase environment variables. Do not copy credentials from one Supabase project into the other without confirming which project and database schema are intended. The current customer portal is an integration prototype; its expected tables and workflows must be reconciled with the Trust Micro-Credit database before production use.

Never commit real secrets or service-role keys. Keep sensitive writes behind trusted server-side functions and enforce role-based access and audit logging.
