# Architecture

## Overview

`testproject` is a Python/FastAPI application built for a bootcamp/capstone
project. Its purpose is to demonstrate a well-structured, working backend
service — not to serve production traffic at scale. The system exposes an
HTTP API via FastAPI, is packaged as a Docker container, deployed with
Terraform-managed infrastructure applied locally by the developer, and
built/tested through GitHub Actions on hosted runners. Observability is
intentionally minimal: basic structured logging, no external APM/tracing
vendor.

## Structural style: Monolith

**Chosen style: single-process monolith** (one FastAPI application, one
deployable artifact).

**Why:** The stated architecture expectation is explicit — "start as a
monolith (bootcamp/capstone scale)." There is no stated need for independent
scaling of components, no multiple teams working in parallel, no polyglot
service requirements, and no traffic profile that would justify the
operational overhead of microservices (service discovery, inter-service
network calls, distributed tracing, multiple CI/CD pipelines, multiple
Docker images). For a capstone-scale project, a monolith:

- Ships faster (one codebase, one test suite, one deploy).
- Is easier for a single developer (or small team) to reason about.
- Keeps the Docker/Terraform/CI footprint small and matched to actual need.
- Can still be internally well-organized (see module boundaries below) so
  that extraction into services later is possible *if* it's ever justified —
  without paying that cost now.

Choosing microservices here would be overengineering: it adds distributed-
systems complexity with no corresponding scale, team, or reliability
requirement to justify it.

## Module / package boundaries

Even with no code written yet, new code should grow into this shape. All
application code lives under a single top-level Python package so the
monolith remains one deployable unit while still enforcing internal
separation of concerns:

```
testproject/
├── app/
│   ├── main.py            # FastAPI app instance, startup/shutdown, router registration
│   ├── api/                # HTTP layer: routers/endpoints only, grouped by resource
│   │   └── v1/
│   ├── core/                # Cross-cutting concerns: settings, logging config, security
│   ├── schemas/            # Pydantic request/response models (I/O contracts)
│   ├── services/            # Business logic, orchestration — framework-agnostic
│   ├── models/              # Domain/ORM models (persistence representation)
│   └── db/                  # DB session/engine setup, migrations
├── tests/                    # Mirrors app/ structure (unit + integration)
├── docs/
│   └── adr/                  # Architecture Decision Records
├── infra/                    # Terraform (deployment target: Docker container)
└── .github/workflows/        # GitHub Actions CI/CD
```

Boundary rules for this monolith:

- **`api/`** depends on `schemas/` and `services/`, never directly on
  `models/` or `db/` — routers stay thin.
- **`services/`** contains business logic and depends on `models/`; it must
  not import anything from `api/`.
- **`schemas/`** (Pydantic) and **`models/`** (persistence) stay distinct
  even though the project is small — this is what keeps the API contract
  decoupled from the storage representation, and is the single most useful
  seam if the project ever needs to split a piece out later.
- **`core/`** (config/logging/security) has no dependents *within* the app
  other than being imported by everything — it must not import from any
  other `app/` subpackage.

This is a modular-monolith-flavored layout even though the project is
simple enough to be described as a plain monolith: the module boundaries
exist so the codebase stays navigable as it grows, not because the project
needs independent deployability today.

## Key external dependencies (from profile)

- **Deployment target:** Docker container — the app ships as a single image;
  no orchestration platform (Kubernetes, ECS, etc.) implied by the profile.
- **Infrastructure management:** Terraform, applied locally by the
  developer (no remote CI-driven apply, no infra pipeline yet).
- **CI/CD:** GitHub Actions, hosted/managed (GitHub-hosted) runners — used
  for lint/test/build, not for infra apply.
- **Observability:** basic structured logging only — no external
  logging/metrics/tracing vendor (e.g. no Datadog/Sentry/OpenTelemetry
  collector) is implied; keep logging to stdout in a structured (e.g. JSON)
  format so it's forward-compatible if a vendor is added later.
- **Package management:** pip + venv — no dependency beyond the Python
  standard tooling; no Poetry/uv assumed.

## Future Considerations

These are grounded in the stated bootcamp/capstone scale, not generic
scaling boilerplate — revisit if and when the actual situation changes:

- **If `services/` grows large or gains multiple unrelated responsibilities**
  (e.g. it starts handling both user-facing business logic and unrelated
  background/batch processing), split it into sub-packages by domain before
  it becomes a dumping ground — this is cheaper to do early than after the
  module is large.
- **If a second developer/team joins**, revisit whether the single-package
  monolith boundaries need to become enforced (e.g. via import-linter or
  separate packages) rather than convention-only — conventions alone tend
  to erode with more contributors.
- **If the app needs independent scaling of a specific capability** (e.g. a
  CPU-heavy endpoint bottlenecking the rest of the API), that specific
  capability — not the whole app — is the first candidate for extraction
  into its own service. Don't split preemptively; split when a concrete
  bottleneck is observed.
- **If observability needs grow beyond basic structured logs** (e.g. the
  project needs to debug production incidents, not just local dev), revisit
  adding a lightweight metrics/tracing vendor rather than continuing to rely
  on log-reading alone — but this is explicitly out of scope for day one per
  the stated observability needs.
