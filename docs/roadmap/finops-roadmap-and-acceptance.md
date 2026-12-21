# SkyCast FinOps Roadmap and Acceptance Criteria

## 1. Delivery principles

- Deliver visibility before optimization.
- Instrument tenant usage before promising tenant chargeback.
- Use measured allocation where available; retain shared/unallocated costs honestly.
- Keep billing data and tenant reporting access-controlled.
- Validate targets against observed workloads and provider capabilities.

## 2. Phased roadmap

### Phase 0 — Discovery and baseline

Deliverables:
- Inventory provider accounts, plans, billing exports and commercial terms.
- Confirm which Vercel and Supabase billing dimensions are available.
- Identify Open-Meteo usage terms and limits applicable to SkyCast's use.
- Establish environments, service catalog and cost categories.
- Capture a reconciled baseline invoice/export.

Exit criteria:
- Every material provider charge has a source and owner.
- Unknown/unmapped charges are explicitly listed.
- No fabricated historical spend or assumed per-tenant billing granularity.

### Phase 1 — Cost visibility

Deliverables:
- Canonical provider and service catalog.
- Restricted billing import process.
- Normalized cost records and import reconciliation.
- Initial dashboard by provider, service, category and environment.
- Budget baseline and notification policy.

Exit criteria:
- Imports are idempotent and replayable.
- Imported totals reconcile to source totals within a documented tolerance.
- Data freshness and import failures are visible.
- Provider credentials remain server-side.

### Phase 2 — Usage instrumentation and tenant allocation

Deliverables:
- Server-side API, weather, cache, job and database usage instrumentation.
- Daily usage aggregates with verified organization context.
- Versioned allocation rules.
- Direct/shared/unallocated cost classification.
- Tenant1/Tenant2 allocation demonstration using synthetic or validated data.

Exit criteria:
- Tenant context comes from verified authentication and membership, not client assertion.
- Cross-tenant access tests pass for cost and usage reports.
- Allocation totals reconcile to source cost pools.
- Missing attribution remains unallocated.
- No sensitive data appears in usage events.

### Phase 3 — Optimization and governance

Deliverables:
- Budget thresholds and alerts.
- Forecasting and spend anomaly detection.
- Optimization backlog with owner, expected benefit, risk and realized result.
- Cache, query, egress and serverless efficiency reviews.
- Tenant quotas only after usage and plan semantics are defined.

Exit criteria:
- Alerts are tested with controlled scenarios.
- Recommendations include evidence and trade-offs.
- Changes are measured before/after.
- No automated destructive optimization without approval and rollback.

### Phase 4 — Unit economics and SaaS commercial reporting

Deliverables:
- Subscription/usage revenue integration.
- Cost per tenant, active user, request and weather lookup.
- Gross margin and contribution margin reporting.
- Pricing and plan simulations.
- Finance-approved cost-of-goods policy.

Exit criteria:
- Revenue and cost periods, currencies and recognition policies align.
- Margin calculations reconcile to approved finance data.
- Tenant reports disclose only authorized tenant information.

## 3. Proposed initial SLO/NFR targets

These are proposed acceptance targets, not current measurements or guarantees. Validate them against actual workload and provider plan limits.

| Measure | Initial target |
|---|---|
| Billing import freshness | Within 24 hours after source data becomes available |
| Import idempotency | Replaying the same source file creates no duplicate cost lines |
| Reconciliation | 100% of imported source amount accounted for as mapped, adjustment, or explicitly rejected/unmapped |
| Allocation reconciliation | Allocated + unallocated = eligible shared pool within currency rounding tolerance |
| Tenant report isolation | Zero unauthorized cross-tenant disclosures in automated tests |
| Usage event quality | At least 99% of eligible metered requests represented in daily aggregates |
| Budget alert latency | Within 1 hour after processed usage crosses a threshold |
| Dashboard freshness | Display source period and last successful refresh |
| Forecast | Show assumptions, horizon and confidence/uncertainty; do not present as actual spend |
| Cost optimization | Every claimed saving backed by before/after measurement |

## 4. Security acceptance criteria

- Billing source credentials are held in a server-side secret store.
- Raw billing records are restricted to authorized finance/platform roles.
- Tenant-facing cost queries require validated membership and role.
- RLS is tested for read and write operations on tenant-scoped FinOps entities.
- Privileged service-role workflows enforce tenant scope explicitly.
- Allocation-rule changes and manual adjustments are auditable.
- Usage events exclude tokens, credentials, personal data and raw location payloads.
- Logs do not expose billing account secrets or sensitive provider payloads.

## 5. Testing strategy

- Unit tests: normalization, currency handling, allocation formulas, rounding, zero usage.
- Contract tests: provider export schema changes and service/SKU mapping.
- Integration tests: import, replay, backfill and reconciliation.
- Security tests: role checks, IDOR, tenant header manipulation, RLS and privileged API paths.
- Data tests: duplicate records, missing dimensions, late arrivals and adjustment handling.
- Operational tests: failed import, delayed billing source, alert delivery and recovery.
- Reporting tests: tenant report isolation and finance reconciliation.

## 6. Key risks and mitigations

| Risk | Mitigation |
|---|---|
| Billing data delayed | Show source freshness; avoid claiming real-time spend |
| Insufficient tenant granularity | Use usage-based allocation or retain shared pool |
| Incorrect allocation assumptions | Version rules and publish methodology |
| Missing background usage | Instrument scheduled jobs and provider refreshes |
| High-cardinality telemetry cost | Aggregate and use bounded metric labels |
| Billing import duplicates | Stable source keys, checksums and idempotent upserts |
| Currency mismatch | Preserve source currency and use governed FX rates for consolidated reporting |
| Tenant cost leakage | Server-side authorization, RLS and negative tests |
| Optimization harms reliability | Measure trade-offs and require approval/rollback |

## 7. Delivery status

At the time this roadmap is authored, this is a documentation baseline. FinOps billing ingestion, usage metering, allocation, budgets, dashboards, and automated optimization are not asserted to be implemented or deployed. Track each phase separately in the project backlog.
