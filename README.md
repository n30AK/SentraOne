# SentraOne

SentraOne is an Indonesian-language enterprise project operations MVP for CCTV design, project tracking, CRM leads, estimates, and human-reviewed approvals. It is a Vite static app backed by Supabase Auth and Postgres with organization-scoped Row Level Security.

## Run locally

1. Install Node.js 20.19+ (or 22.12+) and npm.
2. `npm install`
3. Copy `.env.example` to `.env` and set `VITE_SUPABASE_URL` plus the project's **publishable/anon public key**. Never put a `service_role`/secret key in browser variables.
4. `npm run dev` and open the URL Vite prints.
5. Create an account. Confirm the email if confirmation is enabled, then create a workspace.

## Backend

The SQL source of truth is `supabase/migrations/`. Migrations provision profiles, workspaces, memberships, clients, projects, CCTV cameras, leads, estimates, approvals, floor plans, and activity history. RLS is enabled for all application tables. Floor-plan images are stored in a private Supabase Storage bucket and restricted to workspace members/editors. Workspace creation and approval decisions use guarded database functions.

Apply migrations to another Supabase project with the Supabase CLI (`supabase link --project-ref <ref>` followed by `supabase db push`) or use the Supabase migration workflow.

In Supabase Auth settings, configure the production Site URL and allowed redirect URLs for the deployed domain. For local development, allow `http://localhost:5173/**`. Configure email SMTP and confirmation policy before inviting external users. Keep public signup disabled if this will be a private company workspace; workspace membership invitations are not yet implemented.

## CCTV design

On a project, import a PNG, JPEG, WebP, or PDF floor plan (up to 15 MB). The first PDF page is rendered to an image; enter the plan's physical width/depth and save it to the private workspace bucket. Click an empty point in the 2D plan to add a camera. Camera position, direction (heading), horizontal FOV, resolution, scene width, bitrate, and retention are editable. The 2D overlay draws camera coverage sectors. The 3D view uses a textured floor plane, elevated camera markers, approximate coverage footprints, and orbit/zoom controls. Multi-page PDF, SVG/CAD ingestion, and automatic scale detection are not yet implemented; coverage, pixel density, and storage numbers are planning estimates that need field validation.

## Deploy

Build with `npm run build`; deploy the generated `dist/` directory to Vercel, Netlify, or any static host. The GitHub Actions workflow runs build/tests on the active feature branch and deploys to GitHub Pages from `main` only, matching the repository's protected `github-pages` environment policy. Merge the approved feature branch to `main` to publish it. Supabase URL and browser-safe publishable key are injected at build (the key is intentionally public and data access is governed by RLS). Configure the final domain in Supabase Auth redirect allow-lists before testing verification and password-recovery flows.

## MVP scope and security

Implemented: email/password authentication, workspace onboarding, organization-isolated project/lead/camera/estimate data, private floor-plan upload, 2D/3D camera visualization, planning calculations, opt-in demo data seeding for empty workspaces, and admin-only estimate approvals. Demo data adds 2 clients, 3 sample projects, 6 cameras, 3 leads, 2 estimates, and one pending approval; names and email domains are clearly marked as examples. Payroll, invoicing/tax transactions, AI agent execution, team invitations, multi-page PDF and CAD/SVG ingestion, and production accounting integrations remain planned.

Never commit `.env`, secret keys, personal data, or service-role credentials. Review and test RLS policies before adding new tables or public endpoints.
