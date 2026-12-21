# SkyCast Enterprise 2.0 — Foundation Implementation Specification

## Scope

This delivery implements shared tenancy, membership and role primitives, database-enforced tenant isolation for existing tenant-owned tables, an audit foundation, and implementation contracts for the API. It does not claim full SSO/SCIM, billing, SOC 2 certification, or production DR readiness.

## Database objects

Schema: `weather_saas`.

- `organizations`: customer workspace and lifecycle status.
- `organization_memberships`: user membership, role and status.
- `organization_invitations`: invitation metadata; token hashes only, never raw invitation tokens.
- `audit_logs`: append-oriented security/business audit events.
- `saved_locations.organization_id`: organization ownership.
- `weather_cache.organization_id`: organization ownership.

Schema: `private` (not exposed through the Data API).

- `is_org_member(uuid)`: membership predicate used by RLS.
- `has_org_role(uuid,text[])`: role predicate used by RLS.
- `create_organization(text)`: authenticated organization creation with owner membership.
- `bootstrap_personal_organization()`: Auth user creation trigger.

## Roles

- owner: full organization administration.
- admin: organization administration, excluding owner assignment.
- member: shared workspace operations allowed by each table policy.
- viewer: read-only access.

Membership insert/delete and invitation acceptance must be mediated by a trusted API workflow in the next implementation increment. The current migration intentionally does not grant clients unrestricted membership mutation.

## Security controls

- RLS enabled on all tenant and audit tables.
- Organization predicates check active membership and active organization.
- Existing user-owned rows are backfilled to each user's personal organization before organization_id becomes NOT NULL.
- User-editable metadata is not used for authorization.
- SECURITY DEFINER functions use fixed search_path, live in private schema, check auth.uid() where applicable, and have execute privileges revoked from PUBLIC/anon.
- Data API table grants are explicit; RLS controls row access after grants.
- Audit log read policy is restricted to owner/admin. Writes are reserved for trusted server-side workflows.

## API implementation contract

FastAPI dependencies:
1. Validate bearer JWT signature using Supabase JWKS.
2. Validate issuer, audience, expiration and subject.
3. Require `X-Organization-ID` for tenant-scoped endpoints.
4. Resolve active membership for the authenticated subject and requested organization.
5. Enforce role requirements at endpoint/service layer.
6. Add organization_id and actor_user_id to audit events for privileged actions.

Never accept a browser-provided organization_id as authorization evidence. Do not expose service-role credentials to the frontend. The current weather endpoint remains a provider integration and must be tenant-authorized before any organization-scoped cache or saved data is accessed.

## Migration

`supabase/migrations/20261221173432_skycast_enterprise_foundation.sql`

The migration has been applied to the VR Research Labs Supabase project. Repository migration source is retained for reproducibility. Verify migration history and schema state before replaying in another environment.

## Required automated tests

- User A can list only organizations where A has active membership.
- User B cannot read User A's organization or tenant-owned rows.
- Suspended membership cannot read tenant data.
- Suspended organization cannot be accessed by active members.
- Viewer cannot mutate shared locations.
- Member cannot read audit logs.
- Admin can read audit logs but cannot assign owner role.
- Unauthenticated caller cannot create organizations.
- New Auth user receives exactly one personal organization and owner membership.
- Existing user-owned records are backfilled to the correct personal organization.

## Operational acceptance

- Database migration is version-controlled and applied to staging before production.
- Supabase security and performance advisors are reviewed.
- API and frontend tests pass.
- CORS allowlist is exact and environment-specific.
- Secrets are managed by deployment environment, not committed.
- Backup restore procedure is documented and exercised.
