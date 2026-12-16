# SentraOne

SentraOne is an Indonesian-language enterprise project operations MVP for CCTV design, project tracking, CRM leads, estimates, and human-reviewed approvals. It is a Vite static app backed by Supabase Auth and Postgres with organization-scoped Row Level Security.

## Run locally

1. Install Node.js 20.19+ (or 22.12+) and npm.
2. `npm install`
3. Copy `.env.example` to `.env` and set `VITE_SUPABASE_URL` plus the project's **publishable/anon public key**. Never put a `service_role`/secret key in browser variables.
4. `npm run dev` and open the URL Vite prints.
5. Create an account. Confirm the email if confirmation is enabled, then create a workspace.

## Backend

The SQL source of truth is `supabase/migrations/`. The two migrations provision profiles, workspaces, memberships, clients, projects, CCTV cameras, leads, estimates, approvals, and activity history, then enforce viewer-vs-contributor access. RLS is enabled for all application tables. Workspace creation and approval decisions use guarded database functions. These filenames are aligned to the migrations already applied to the connected Supabase project.

Apply the migration to a Supabase project with the Supabase CLI (`supabase link --project-ref <ref>` followed by `supabase db push`) or run the SQL migration through the Supabase migration workflow. The app does not need or accept a service-role key.

In Supabase Auth settings, configure the production Site URL and allowed redirect URLs for the deployed domain. For local development, allow `http://localhost:5173/**`. Configure email SMTP and confirmation policy before inviting external users. Keep public signup disabled if this will be a private company workspace; workspace membership invitations are not yet implemented.

## Deploy

Build with `npm run build`; deploy the generated `dist/` directory to Vercel, Netlify, or any static host. A GitHub Actions workflow is prepared to publish this project branch to `https://n30ak.github.io/SentraOne/`. The repository owner must enable **Settings → Pages → Build and deployment → GitHub Actions** once; the current Arena GitHub integration cannot change that repository setting. The workflow injects the Supabase URL and browser-safe publishable key as build-step environment values (the key is intentionally public and protected by RLS). Update those values in `.github/workflows/deploy.yml` if the Supabase project/key changes. `vercel.json` and `netlify.toml` also include security headers. Supabase Auth Site URL and redirect allow-list must match the actual host before sign-up and password-recovery email links are tested.

## MVP scope

Implemented: email/password sign-in/sign-up, workspace onboarding, organization-isolated project/lead/camera/estimate data, camera bandwidth/storage estimates, and admin-only estimate approval RPC. Payroll, invoicing/tax transactions, AI agent execution, team invitations, floor-plan file upload, and production accounting integrations remain planned; the dashboard labels these as not yet connected rather than treating sample figures as live data.

## Security note

The Supabase publishable/anon key is designed to be public; RLS is the data boundary. Never commit `.env`, secret keys, personal data, or service-role credentials. Review and test policies before adding new tables or public endpoints.
