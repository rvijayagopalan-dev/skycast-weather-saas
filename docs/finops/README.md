# SkyCast Enterprise 2.0 FinOps

This documentation defines the FinOps operating model for SkyCast's shared-application, shared-database multi-tenant SaaS architecture.

## Documents

- [FinOps reference architecture](../architecture/finops-reference-architecture.md)
- [Cost instrumentation and data model](../implementation/finops-instrumentation-and-data-model.md)
- [Tenant allocation and unit economics](../implementation/finops-allocation-and-unit-economics.md)
- [FinOps roadmap and acceptance criteria](../roadmap/finops-roadmap-and-acceptance.md)

## Principles

1. Measure provider spend and application consumption separately.
2. Attribute direct costs to the tenant when reliable identifiers exist.
3. Allocate shared costs using documented, explainable drivers.
4. Preserve an unallocated/shared pool rather than inventing precision.
5. Never expose one tenant's usage or cost details to another tenant.
6. Keep billing ingestion idempotent, auditable, and server-side.
7. Treat all targets in these documents as proposals until validated with production measurements.

## Current-state caveat

The documents describe a target capability. Billing ingestion, tenant-level cost allocation, budgets, and the FinOps dashboard are not asserted to be implemented. Provider billing exports and commercial terms must be verified before actual spend reporting.
