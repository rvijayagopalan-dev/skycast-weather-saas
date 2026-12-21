# SkyCast Weather SaaS

Next.js + FastAPI + Supabase weather dashboard.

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

The migration is under `supabase/migrations`. Enable `weather_saas` in Supabase API exposed schemas and configure Google OAuth callback and frontend redirect URLs. Intended Supabase project: `msugkgncqshadstrqwko` (VR Research Labs).

## Runtime note

Vercel runs FastAPI as Python Functions, not a persistent Uvicorn process. Use a container host for background workers, WebSockets, or long-running processes.