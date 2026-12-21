# SkyCast Enterprise 2.0 — FinOps Reference Architecture

## 1. Purpose

Establish a measurable FinOps capability for SkyCast, a shared-application, shared-database multi-tenant SaaS platform. The capability must support cost visibility, allocation, optimization, forecasting, governance, and tenant unit economics without weakening tenant isolation.

## 2. Architecture context

Current platform components:

- Next.js frontend hosted on Vercel.
- FastAPI backend hosted initially on Vercel Functions.
- Supabase PostgreSQL and Supabase Auth.
- Open-Meteo weather integration.
- GitHub-based source control and CI/CD.
- Potential future container runtime such as Cloud Run, subject to scale and operational needs.

The FinOps design is provider-aware but not dependent on any one billing-export format.

## 3. Logical architecture

```mermaid
flowchart TB
  subgraph PLATFORM["SkyCast platform and providers"]
    V["Vercel: frontend and API"]
    S["Supabase: database, auth, storage"]
    W["Weather provider"]
    G["GitHub: CI/CD"]
  end
  subgraph TELEMETRY["Cost and usage evidence"]
    BILL["Provider billing exports / invoices"]
    APP["Application usage events"]
    DB["Database and storage metrics"]
    OBS["Logs, metrics, traces"]
    META["Service, environment, tenant metadata"]
  end
  subgraph FINOPS["FinOps data and intelligence"]
    ING["Ingestion and normalization"]
    MAP["Service and SKU mapping"]
    ALLOC["Allocation engine"]
    BUD["Budgets and policies"]
    FC["Forecasts and anomaly detection"]
    OPT["Optimization backlog"]
  end
  subgraph CONSUMERS["FinOps consumers"]
    EXEC["Executive cost dashboard"]
    TEAM["Engineering service scorecards"]
    TEN["Tenant cost and usage reports"]
    ALERT["Budget and anomaly alerts"]
  end
  V --> APP
  S --> DB
  W --> APP
  G --> BILL
  V --> BILL
  S --> BILL
  BILL --> ING
  APP --> ING
  DB --> ING
  OBS --> ING
  META --> MAP
  ING --> MAP --> ALLOC
  BUD --> ALLOC
  ALLOC --> FC
  ALLOC --> OPT
  ALLOC --> EXEC
  ALLOC --> TEAM
  ALLOC --> TEN
  FC --> ALERT
  OPT --> TEAM
```

## 4. FinOps data flow

1. Collect provider billing data from supported exports, invoices, or APIs.
2. Collect application usage events with service, environment, operation, and organization context where authorized.
3. Collect database and platform metrics at the granularity actually available.
4. Normalize provider-specific records into a canonical cost record.
5. Map costs to SkyCast services and environments.
6. Attribute direct tenant costs where evidence supports attribution.
7. Allocate shared costs using approved allocation drivers.
8. Publish aggregated dashboards, forecasts, alerts, and optimization recommendations.
9. Review realized savings and update allocation assumptions.

## 5. Cost dimensions

Required dimensions where available:

- Provider and billing account
- Service and SKU
- Environment: development, staging, production
- Application component
- Organization / tenant ID (nullable)
- Region and billing period
- Cost category: compute, database, storage, bandwidth, observability, CI/CD, external API
- Cost type: direct, shared, unallocated, credit, tax, adjustment
- Currency and source-record identifier

Do not force tenant attribution onto provider charges that cannot be reliably mapped to a tenant.

## 6. Allocation model

Use a three-part model:

- **Direct:** demonstrably tenant-specific usage or charges.
- **Shared allocated:** common platform cost distributed using documented drivers.
- **Unallocated shared:** baseline or indivisible costs retained centrally until a defensible driver exists.

Candidate drivers include API request count, compute duration, database workload, storage bytes, egress bytes, and active-user count. Use the driver that best reflects the cost causality; do not apply one universal percentage to every service.

## 7. Security and governance boundaries

- Billing credentials and provider exports are server-side only.
- Tenant cost reports must be scoped to the authenticated organization and enforced by authorization and RLS.
- Raw provider billing records are restricted to finance/platform roles.
- Tenant-facing reports expose only that tenant's allocated costs and permitted usage aggregates.
- Do not include access tokens, secrets, or sensitive payloads in usage events.
- Allocation rules and manual adjustments require actor, timestamp, rationale, and version history.
- Treat client-supplied organization IDs as selectors, never proof of authorization.

## 8. Operating roles

| Role | Accountability |
|---|---|
| Product / FinOps owner | Cost outcomes, pricing and unit economics |
| Finance | Invoice reconciliation, budgets, forecast review |
| Platform engineering | Provider usage, optimization and reliability trade-offs |
| Application engineering | Usage instrumentation and efficient implementation |
| Tenant administrator | Visibility into permitted tenant usage and plan limits |

## 9. Architecture decisions

- Start with a dedicated `finops` schema in the existing Supabase project, subject to migration review.
- Keep canonical cost records separate from high-volume raw telemetry.
- Use scheduled, idempotent ingestion jobs; avoid synchronous billing ingestion in user request paths.
- Preserve source identifiers and currency precision.
- Store allocation-rule versions so historical reports can be reproduced.
- Prefer measured usage for variable costs and explicit shared-pool treatment for fixed costs.

## 10. Non-goals for the initial foundation

- Real-time cloud billing (provider billing data is often delayed).
- Automated rightsizing or resource deletion.
- Tenant chargeback or invoicing.
- Guaranteed per-tenant attribution for shared infrastructure.
- A claim of current savings or profitability without reconciled billing and revenue data.

## 11. Key risks

- Provider billing granularity may not support tenant attribution.
- Application telemetry may omit background jobs or cache hits.
- Shared database metrics may not isolate per-tenant resource consumption.
- Incorrect allocation drivers can distort pricing decisions.
- Cost dashboards can leak sensitive business information if tenant scope is missing.
- Billing credits, taxes, refunds, and currency conversion can cause reconciliation differences.
