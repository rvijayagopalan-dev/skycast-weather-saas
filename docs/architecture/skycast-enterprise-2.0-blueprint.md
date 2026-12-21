# SkyCast Enterprise 2.0 — Architecture Blueprint

## Decisions

- Tenancy: shared PostgreSQL database, tenant discriminator columns, PostgreSQL Row Level Security (RLS).
- Hosting: Vercel for Next.js web; managed cloud runtime for FastAPI when service needs outgrow Vercel Functions. Current FastAPI deployment remains operational during foundation rollout.
- Identity: existing Supabase Google OAuth and JWT validation, plus application-level RBAC. SAML, SCIM and enterprise IdP federation are deferred.
- Scope: enterprise foundation, not full enterprise feature parity.
- Product: commercial multi-tenant SaaS.

## Current baseline

- Next.js App Router frontend at `frontend/`.
- FastAPI API at `backend/`.
- Supabase project `msugkgncqshadstrqwko`, schema `weather_saas`.
- Open-Meteo current weather provider.
- Vercel web and API projects.
- Existing JWT verification uses Supabase JWKS and audience validation.

## Logical architecture

1. Experience: customer web app, organization workspace, platform administration.
2. Identity: Supabase Auth, Google OAuth, JWT verification, user profile, organization membership and RBAC.
3. Application: FastAPI API, weather service, organization service, audit service.
4. Data: Supabase PostgreSQL; tenant-owned records carry `organization_id`; RLS is the database enforcement boundary.
5. Integration: weather-provider adapter, geocoding and notification adapters (future).
6. Platform: Vercel web; managed cloud container runtime for API/workers as needed.
7. Operations: CI/CD, structured logs, tracing, metrics, backups, incident response and FinOps (phased).

## Trust boundaries

- Browser holds only the Supabase publishable key and user session.
- Backend validates access tokens and resolves active organization membership for every tenant-scoped operation.
- The browser-supplied organization ID is an untrusted selector, never proof of membership.
- PostgreSQL RLS protects direct Data API access.
- Service-role credentials are server-side only and must never be used as a substitute for tenant authorization.
- Internal helper functions live in the non-exposed `private` schema and are executable only by authenticated users where required.

## Tenant model

`organizations` → `organization_memberships` → users. Roles: owner, admin, member, viewer. New Auth users receive a personal organization and owner membership. Existing user-owned saved locations and weather cache records are migrated into their personal organization. Additional organizations are created through `private.create_organization(text)`.

Tenant-owned records must carry `organization_id`. New tenant tables must include:
- `organization_id NOT NULL REFERENCES weather_saas.organizations(id)`
- RLS enabled
- explicit least-privilege grants
- tenant-scoped policies
- indexes beginning with organization_id where query patterns require them
- migration and cross-tenant tests

## Authorization rules

- Owner/admin: manage organization metadata; view membership and audit records.
- Member: read organization locations and weather cache; create/update/delete shared workspace content according to table policy.
- Viewer: read-only access.
- Membership changes and invitation acceptance must be implemented through a trusted service workflow; do not allow arbitrary client role assignment.
- Organization membership status and organization status must both be active.

## API contract

All tenant-scoped API routes accept an `X-Organization-ID` selector. The API must validate the caller's JWT and then independently verify active membership and role before executing tenant operations. Missing or unauthorized tenant context returns 403. Do not trust a tenant ID from query/body without authorization.

Initial endpoints:
- `GET /organizations/me` — list organizations for current user.
- `POST /organizations` — create organization and owner membership.
- `GET /organizations/{id}/members` — owner/admin membership view.
- `GET /weather/current` — requires authorized organization context.
- `GET /health` — liveness only; no sensitive configuration.

## Data and provider strategy

Keep the current Open-Meteo adapter behind a provider-neutral contract. Add caching, bounded retries, timeout budgets, circuit breaker, provider attribution and commercial licensing review before introducing paid tiers. Store tenant-scoped saved locations and cached observations. Historical weather retention and forecast snapshots are future increments.

## Hosting

- Keep Next.js on Vercel.
- Keep current FastAPI deployment while it meets workload needs.
- Move API and background workers to Cloud Run or equivalent managed container runtime when scheduled jobs, sustained workloads, private networking, or independent scaling are required.
- Use managed secrets, separate environments, and Terraform for cloud resources before production scale.

## Non-functional targets (initial proposals)

- API availability objective: 99.9%, excluding explicitly documented upstream provider dependencies.
- Cached read p95: <500 ms under agreed load profile.
- RPO: 15 minutes; RTO: 4 hours, subject to hosting and backup tier validation.
- Tenant isolation: zero cross-tenant reads/writes in automated security tests.
- Every privileged action is attributable to an actor and organization.

These are design targets, not measured or certified results.
