# SkyCast Enterprise 2.0 — Phased Delivery Plan

## Phase 0 — Baseline and foundation schema (current)

- Record architecture decisions and trust boundaries.
- Create shared organization and membership model.
- Backfill existing user-owned records into personal organizations.
- Enable tenant-aware RLS for saved locations and weather cache.
- Add invitations and audit schema foundations.
- Verify schema and RLS behavior.

Exit: database has organization primitives, and tested RLS isolates members from non-members.

## Phase 1 — API tenant enforcement

- Add organization listing and creation endpoints.
- Add tenant context dependency based on X-Organization-ID.
- Verify active membership on every tenant-scoped request.
- Add role dependencies for administrative routes.
- Add audit event service and structured request IDs.
- Add negative authorization tests.

Exit: all tenant-scoped API operations reject missing, inactive or unauthorized tenant context.

## Phase 2 — Frontend organization workspace

- Load organizations after Supabase session initialization.
- Add organization switcher and workspace context.
- Add organization creation flow.
- Send X-Organization-ID for protected API calls.
- Show role-aware navigation and authorization errors.

Exit: user can switch workspaces and the frontend never treats a selected tenant as proof of access.

## Phase 3 — Tenant collaboration and SaaS operations

- Implement invitation creation, token hashing, expiration and acceptance.
- Add member management with owner/admin guardrails.
- Add organization suspension and lifecycle workflows.
- Add usage metering and API quotas.
- Add billing integration only after product/pricing decisions.

Exit: customer admin can onboard and manage users safely.

## Phase 4 — Reliability and security hardening

- Add provider timeout/retry/circuit breaker and caching.
- Add structured logs, metrics, tracing and alerting.
- Add dependency and container scanning, SAST and DAST.
- Add load tests and tenant isolation regression suite.
- Test database backup restoration and DR.

Exit: operational objectives are measured and supported by runbooks.

## Phase 5 — Enterprise expansion

- Enterprise OIDC/SAML and MFA policy enforcement.
- SCIM provisioning and deprovisioning.
- Dedicated tenant data plane for premium customers, if justified.
- Formal security program and SOC 2 readiness evidence.
- Cloud Run and Terraform productionization when workload requires it.

Exit: enterprise onboarding and security reviews can be completed with repeatable evidence.

## Indicative sequencing

Foundation schema: completed in this implementation session.
API enforcement and frontend tenant context: next.
Collaboration, metering and billing: after core authorization is proven.
Enterprise federation and formal compliance: later phases.

Do not market the current foundation as SOC 2 compliant or fully enterprise-ready. It is an enterprise-oriented foundation that still needs API enforcement, tests, operations and independent security review.
