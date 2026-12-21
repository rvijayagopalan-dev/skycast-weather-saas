# SkyCast Weather SaaS

Next.js + FastAPI + Supabase weather dashboard, evolving into a shared multi-tenant enterprise SaaS platform.

## Enterprise 2.0 foundation

Architecture decisions:
- Shared PostgreSQL tenancy with tenant discriminator columns and Row Level Security (RLS).
- Vercel frontend with managed-cloud backend evolution.
- Supabase Google OAuth/JWT plus application RBAC as the initial identity baseline.
- Foundation scope: tenant isolation, organization membership, audit and operational design.
- Commercial enterprise SaaS target.

Implemented database foundation:
- Organizations and organization memberships with owner/admin/member/viewer roles.
- Personal organization bootstrap for new Auth users.
- Existing saved locations and weather cache migrated to organization ownership.
- Tenant-aware RLS policies for organizations, memberships, invitations, saved locations and weather cache.
- Audit log table with owner/admin read policy.
- Private authorization helper functions and organization creation primitive.
- Supporting indexes for new foreign keys.

The database migrations are in `supabase/migrations`. They have been applied to the VR Research Labs Supabase project (`msugkgncqshadstrqwko`). Verify migration history and target environment before replaying.

Read the implementation documents:
- [Enterprise 2.0 Architecture Blueprint](docs/architecture/skycast-enterprise-2.0-blueprint.md)
- [Foundation Implementation Specification](docs/implementation/enterprise-foundation-spec.md)
- [Phased Delivery Plan](docs/roadmap/enterprise-foundation-delivery-plan.md)

**Important:** the database foundation is implemented; API tenant enforcement, organization workspace UI, invitation acceptance, and audit event ingestion remain subsequent phases. Do not treat this foundation alone as a completed enterprise-ready or SOC 2-compliant product.

## Vercel monorepo deployment

Connect this Git repository to Vercel twice as two separate projects:

- **SkyCast Web** — Root Directory: `frontend`; Framework Preset: Next.js.
- **SkyCast API** — Root Directory: `backend`; Framework Preset: Other; Python entry point: `api/index.py`.

Each Vercel project deploys independently from the same repository and automatically builds when its configured branch changes. Use path-based ignored build steps if you want to skip deployments when unrelated directories change.

## Local development

Frontend: `cd frontend && npm install && cp .env.example .env.local && npm run dev`

Backend: `cd backend && python -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt && cp .env.example .env && uvicorn app.main:app --reload --port 8000`

## Environment

Frontend: `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, `NEXT_PUBLIC_API_URL`.

Backend: `SUPABASE_URL`, `SUPABASE_JWT_AUDIENCE=authenticated`, `FRONTEND_ORIGINS`.

Never commit secrets. Set them in Vercel project settings.

## Supabase

Configure `weather_saas` in Supabase API exposed schemas only if direct Data API access is needed. Keep the `private` schema unexposed. Configure Google OAuth callback and frontend redirect URLs. Intended Supabase project: `msugkgncqshadstrqwko` (VR Research Labs).

## Runtime note

Vercel runs FastAPI as Python Functions, not a persistent Uvicorn process. Use a managed container host for background workers, WebSockets, or long-running processes when required.
