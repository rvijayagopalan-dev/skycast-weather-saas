# Tenant Cost Allocation and Unit Economics

## 1. Objectives

Provide defensible cost visibility for a shared SaaS platform while avoiding false precision. Distinguish provider-billed costs from application usage and allocated costs.

## 2. Cost classification

| Class | Definition | Treatment |
|---|---|---|
| Direct tenant | Charge or consumption reliably attributable to one organization | Assign to that tenant |
| Shared variable | Common service cost driven by measurable tenant usage | Allocate by causality-aligned driver |
| Shared fixed | Platform baseline not meaningfully tenant-variable | Retain in shared pool or allocate transparently |
| Unallocated | Insufficient evidence or incomplete mapping | Keep visible; do not silently distribute |
| Credits / taxes / adjustments | Provider billing corrections | Preserve separately and apply documented policy |

## 3. Allocation methodology

For each service and billing period:

1. Reconcile the provider's net charge for the service.
2. Identify direct tenant costs.
3. Determine the remaining shared cost pool.
4. Select an approved driver that represents cost causality.
5. Calculate each tenant's share from measured usage.
6. retain a shared/unallocated amount when usage evidence is incomplete.
7. Reconcile allocated + unallocated amounts to the source pool.

Formula for tenant i:

`AllocatedCost_i = SharedPool × (DriverUsage_i / TotalEligibleDriverUsage)`

Tenant total:

`TenantCost_i = DirectCost_i + AllocatedCost_i`

If total eligible driver usage is zero, leave the pool unallocated rather than dividing by zero or assigning arbitrary shares.

## 4. Candidate drivers by cost category

| Cost category | Preferred driver | Fallback / caveat |
|---|---|---|
| API compute | Measured execution duration or compute units by tenant operation | Request count if execution metering is unavailable |
| API requests | Successful and billable request count, weighted by route class if appropriate | Plain request count |
| Database compute | Query/workload telemetry or measured workload units | Weighted transaction count; shared pool if unavailable |
| Database storage | Tenant-attributed bytes | Row/record estimates with documented limitations |
| Egress | Tenant-attributed response bytes | Request count only as a rough proxy |
| Weather API | Provider request count by tenant and operation | Keep provider baseline/shared usage separate |
| Observability | Ingested bytes or event volume by service/tenant | Shared platform pool |
| CI/CD | Workflow minutes by repository/environment | Shared engineering overhead |
| Fixed platform fee | No direct tenant driver | Shared pool or transparent active-tenant allocation |

Do not claim exact tenant database compute attribution if the provider exposes only project-level usage.

## 5. Example

Illustrative only:

- Shared monthly platform pool: $400
- Tenant1 measured allocation share: 60%
- Tenant2 measured allocation share: 40%
- Tenant1 direct costs: $20
- Tenant2 direct costs: $10

| Item | Tenant1 | Tenant2 |
|---|---:|---:|
| Shared allocation | $240 | $160 |
| Direct cost | $20 | $10 |
| Tenant cost | $260 | $170 |

The $400 shared pool reconciles to $240 + $160. The $30 direct cost is additional and separately attributed. These values are examples, not SkyCast's actual costs.

## 6. Unit economics

| Metric | Definition |
|---|---|
| Cost per active tenant | Allocated platform COGS / active tenants |
| Cost per active user | Tenant-attributable cost / active users |
| Cost per API request | Relevant API cost / eligible API requests |
| Cost per weather lookup | Weather provider and related processing cost / successful lookups |
| Cost per 1,000 requests | Cost per request × 1,000 |
| Cost per saved location | Attributable storage and processing / saved locations |
| Gross margin | (Recognized revenue − COGS) / recognized revenue |
| Tenant contribution margin | Tenant revenue − direct and allocated tenant costs |

Define active tenant and active user consistently (for example, a tenant with at least one qualifying active user during the billing month). Exclude internal/test tenants from commercial reporting or label them distinctly.

## 7. Revenue and margin requirements

Cost data alone cannot establish profitability. To calculate gross margin or tenant contribution margin, integrate subscription and usage revenue with:

- Contract or subscription plan
- Billing period and currency
- Discounts, credits, refunds and taxes treatment
- Recognized revenue policy
- Tenant identity and effective dates
- COGS inclusion/exclusion policy

Keep revenue records and provider cost records separately governed; join only through controlled reporting models.

## 8. Pricing and plan design

Potential pricing dimensions to test, not predetermined commercial terms:

- Base subscription per organization
- Included users or seats
- Included weather lookups
- Overage tiers for requests or locations
- Premium forecast or data features
- Enterprise support and retention options

Before introducing quotas or overages, measure tenant usage distributions, provider terms, and cost-to-serve. Include fair-use controls and clear customer-facing usage definitions.

## 9. Allocation governance

Every rule must record:

- Rule key and version
- Service and cost category scope
- Driver metric and unit
- Effective dates
- Included/excluded tenants
- Treatment of credits, taxes and zero-usage periods
- Approval identity and timestamp
- Rationale and known limitations

Recalculate historical periods only through an explicit restatement process; preserve prior outputs and the reason for change.

## 10. Reporting views

- Executive: total spend, trend, forecast, budget variance, gross margin when revenue is integrated.
- Engineering: service cost, unit cost, utilization, reliability/cost trade-offs, optimization backlog.
- Finance: invoice reconciliation, provider/SKU detail, credits, taxes, forecast and budget.
- Tenant administrator: only their organization's plan usage, permitted usage aggregates, and applicable budget/quota status.
