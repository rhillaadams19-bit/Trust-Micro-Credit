# Trust Micro-Credit

Responsive orange-and-white owner portal prototype, connected to Supabase Authentication.

## Current features
- Supabase email/password sign-in for the invited owner account
- Owner-role and active-profile check before the workspace is shown
- Session persistence and sign-out
- Responsive dashboard shell and navigation
- Customer registration, customer list, savings, expenses, reports, activity and settings screens (currently demonstration layouts only)

## Supabase configuration
The static page uses the project's Supabase URL and publishable key in the browser. The publishable key is designed for public clients; never place a Supabase service-role or secret key in this repository or browser code.

The owner must first be invited through Supabase Authentication and complete the password setup. A matching row in `public.profiles` must exist with the same Auth user ID, `role = 'owner'`, and `is_active = true`.

Current sign-in uses the invited email address and password. The profile username is stored separately; username-based sign-in needs a secure server-side lookup and is not enabled yet.

## Important limitations
Authentication is connected, but the dashboard's business forms and figures remain demo-only. They do not save customers or expenses, create account numbers, or process deposits, withdrawals, or payments. Do not enter real customer identity information or use this as a live financial system.

Before production use, implement server-side role-checked write operations, audit logging, private file storage, encrypted sensitive identifiers, verified payment workflows, and confirm applicable Ghanaian regulatory authorisation.
