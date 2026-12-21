# FinOps Instrumentation and Data Model

## 1. Scope

Define the data foundation for cost and usage reporting across Vercel, Supabase, GitHub, and the weather-provider integration. This is a proposed schema and instrumentation contract, not a claim that billing connectors or tables are deployed.

## 2. Canonical data entities

Recommended logical tables in a dedicated `finops` schema:

| Entity | Purpose |
|---|---|
| `providers` | Provider identity and billing source metadata |
| `services` | Normalized SkyCast service/component catalog |
| `billing_imports` | Import run status, source, period, checksum and reconciliation metadata |
| `cost_records` | Normalized provider charge line items |
| `usage_events` | Application-level metering events or aggregates |
| `usage_daily` | Daily usage rollups by service, operation, environment and tenant |
| `allocation_rules` | Versioned allocation methods and drivers |
| `cost_allocations` | Allocated cost outputs and source lineage |
| `budgets` | Budget limits by period, service, environment or tenant |
| `budget_alerts` | Threshold and anomaly notifications |
| `forecast_snapshots` | Forecast inputs, outputs and model version |
| `optimization_recommendations` | Candidate savings, owner, status and realized result |

## 3. Canonical cost record

Suggested fields:

- `id` UUID primary key
- `provider_id`, `service_id`
- `source_record_id` stable provider line-item identifier
- `billing_period_start`, `billing_period_end`, `usage_date`
- `environment`, `region`, `sku`, `cost_category`
- `cost_type`: direct, shared, unallocated, credit, tax, adjustment
- `organization_id` nullable; populated only when source evidence supports direct attribution
- `quantity`, `unit`, `unit_price`
- `amount`, `currency`
- `source_payload_hash`, `import_id`, `created_at`

Use a unique constraint on provider + billing account + source record ID (or a documented deterministic natural key) to make ingestion idempotent.

## 4. Usage instrumentation contract

Instrument server-side events for:

- API request count, route template, status class, latency and response size
- Weather provider request count, operation, outcome, latency and cache outcome
- Cache hit/miss and cache namespace
- Database operation class, duration and row-count bucket where safe
- Storage bytes and operations where available
- Background job execution count, duration, retries and outcome
- Active users and tenant activity aggregates

Required event dimensions:

- Event timestamp and schema version
- Service and environment
- Operation name (avoid raw URL paths containing identifiers)
- Organization ID resolved from verified server-side membership context, nullable for genuinely global activity
- Correlation ID
- Quantity and unit
- Outcome and relevant bounded dimensions

Do not emit JWTs, API keys, user email addresses, precise location data, weather request payloads, or arbitrary user-controlled strings into cost telemetry. Use low-cardinality labels; avoid organization IDs as metric labels in systems where cardinality is expensive. Store tenant attribution in secured event/aggregate tables instead.

## 5. Proposed schema sketch

The following is conceptual SQL to guide a reviewed migration; it is not yet applied.

```sql
create schema if not exists finops;

create table finops.providers (
  id uuid primary key default gen_random_uuid(),
  provider_key text not null unique,
  display_name text not null,
  created_at timestamptz not null default now()
);

create table finops.services (
  id uuid primary key default gen_random_uuid(),
  service_key text not null unique,
  display_name text not null,
  environment text not null,
  created_at timestamptz not null default now()
);

create table finops.billing_imports (
  id uuid primary key default gen_random_uuid(),
  provider_id uuid not null references finops.providers(id),
  source_name text not null,
  period_start date not null,
  period_end date not null,
  source_checksum text not null,
  status text not null,
  imported_at timestamptz,
  created_at timestamptz not null default now(),
  unique(provider_id, source_checksum)
);

create table finops.cost_records (
  id uuid primary key default gen_random_uuid(),
  provider_id uuid not null references finops.providers(id),
  service_id uuid references finops.services(id),
  import_id uuid references finops.billing_imports(id),
  source_record_id text not null,
  organization_id uuid references weather_saas.organizations(id),
  usage_date date,
  period_start date not null,
  period_end date not null,
  environment text,
  sku text,
  cost_category text not null,
  cost_type text not null,
  quantity numeric(24,8),
  unit text,
  amount numeric(20,8) not null,
  currency char(3) not null,
  created_at timestamptz not null default now(),
  unique(provider_id, source_record_id)
);

create table finops.usage_daily (
  id uuid primary key default gen_random_uuid(),
  service_id uuid not null references finops.services(id),
  organization_id uuid references weather_saas.organizations(id),
  usage_date date not null,
  operation text not null,
  environment text not null,
  metric_name text not null,
  metric_value numeric(24,8) not null,
  unit text not null,
  created_at timestamptz not null default now(),
  unique(service_id, organization_id, usage_date, operation, environment, metric_name)
);

create table finops.allocation_rules (
  id uuid primary key default gen_random_uuid(),
  rule_key text not null,
  version integer not null,
  service_id uuid references finops.services(id),
  driver_metric text not null,
  effective_from date not null,
  effective_to date,
  configuration jsonb not null default '{}'::jsonb,
  approved_by uuid,
  created_at timestamptz not null default now(),
  unique(rule_key, version)
);

create table finops.cost_allocations (
  id uuid primary key default gen_random_uuid(),
  cost_record_id uuid not null references finops.cost_records(id),
  allocation_rule_id uuid references finops.allocation_rules(id),
  organization_id uuid references weather_saas.organizations(id),
  allocation_type text not null,
  allocated_amount numeric(20,8) not null,
  currency char(3) not null,
  allocation_period date not null,
  created_at timestamptz not null default now()
);

create table finops.budgets (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid references weather_saas.organizations(id),
  service_id uuid references finops.services(id),
  period_start date not null,
  period_end date not null,
  amount numeric(20,8) not null check (amount >= 0),
  currency char(3) not null,
  warning_percent numeric(5,2) not null default 80,
  critical_percent numeric(5,2) not null default 100,
  created_at timestamptz not null default now()
);
```

Before applying: validate existing schema names and key types, define allowed values/check constraints, add indexes for actual query patterns, establish RLS and grants, and decide whether tenant-facing tables should use a secured view rather than direct access. Add alert, forecast, recommendation, and audit tables in subsequent migrations.

## 6. Security and access model

- Raw imports and provider billing records: finance/platform privileged roles only.
- Usage aggregates: platform roles; tenant-scoped access only through organization authorization.
- Tenant budget and allocation views: organization membership and role checked; RLS as defense in depth.
- Ingestion writes: trusted backend or scheduled worker only.
- No browser-side provider billing credentials or service-role key.
- Allocation-rule changes and manual adjustments: audited and approval-controlled.

Do not assume RLS automatically protects privileged service-role operations. Backend code using privileged credentials must enforce organization scope explicitly.

## 7. Ingestion and processing workflow

1. Discover available provider export/API and billing period.
2. Download or receive export into a restricted server-side location.
3. Validate schema, currency, date ranges and source identifiers.
4. Compute checksum and register import.
5. Normalize provider line items.
6. Upsert idempotently using source identity.
7. Reconcile imported totals against invoice/export totals.
8. Generate daily usage aggregates.
9. Run versioned allocation rules.
10. Publish dashboard aggregates and alerts.
11. Record job outcome, row counts, rejected records and reconciliation variance.

## 8. Data quality controls

- Duplicate source record detection.
- Missing service/SKU mapping detection.
- Unknown currency and invalid date rejection.
- Allocation sum reconciliation to source costs, credits and adjustments.
- Explicit unallocated remainder.
- Late-arriving billing record handling and restatement.
- Import replay and backfill support.
- Retention and deletion policy for raw source files.

## 9. Operational metrics

Track import freshness, import success rate, unmapped spend percentage, unallocated spend percentage, reconciliation variance, allocation completion time, usage-event drop rate, and dashboard data freshness.
