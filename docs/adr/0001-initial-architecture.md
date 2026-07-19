# ADR 0001: Initial Stack and Structure

## Status
Accepted

## Context

`testproject` is a new bootcamp/capstone-scale project. The project profile
(Phase 0 interview) specifies:

- **Language/stack:** Python, FastAPI, pip + venv.
- **Testing:** pytest (idiomatic default).
- **Linting/formatting:** ruff + black / ruff format (idiomatic default).
- **CI/CD:** GitHub Actions, hosted/managed runners.
- **Deployment target:** Docker container.
- **Infrastructure management:** Terraform, applied locally by the
  developer (no remote apply pipeline).
- **Observability:** basic structured logging only — no external vendor.
- **Architecture expectations:** "start as a monolith (bootcamp/capstone
  scale)" — stated explicitly, not left to be inferred.

There is no stated requirement for independent service scaling, multiple
teams, polyglot components, or high-availability/high-traffic operation.
The project needs a starting structure that is simple enough to build
quickly, but organized enough that it doesn't need to be rewritten as the
capstone project grows during the bootcamp.

## Decision

1. **Stack:** Python 3.x + FastAPI, managed with pip + venv (no Poetry/uv,
   per profile). pytest for tests, ruff (+ black or ruff format) for
   linting/formatting.
2. **Structural style:** Single-process **monolith**, organized as a
   modular-monolith-flavored package layout (`api/`, `core/`, `schemas/`,
   `services/`, `models/`, `db/` — see `ARCHITECTURE.md`) rather than
   multiple services. This directly matches the stated "start as a
   monolith" expectation and the bootcamp/capstone scale — there is no
   scale, team, or reliability driver in the profile that would justify
   the operational cost of microservices (multiple deploy pipelines,
   inter-service networking, distributed tracing, etc.).
3. **Deployment:** the app is packaged as a single Docker image. No
   orchestration platform is adopted at this stage.
4. **Infrastructure:** Terraform, applied locally by the developer — no
   CI-driven infra apply pipeline is set up yet, matching the stated
   "developers apply locally" execution model.
5. **CI/CD:** GitHub Actions on GitHub-hosted runners handles lint, test,
   and build/image steps; it does not run `terraform apply`.
6. **Observability:** structured logging to stdout (e.g. JSON logs) is the
   only observability mechanism at this stage — no external logging,
   metrics, or tracing vendor is integrated.

## Consequences

**Easier:**
- Fast to bootstrap: one codebase, one test suite, one Docker image, one
  CI pipeline — appropriate for a single developer/small team working on a
  capstone timeline.
- Low operational overhead: no service mesh, no distributed tracing, no
  multi-repo coordination.
- Local development and debugging (standard local VSCode debugging, per
  profile) work against a single running process.
- The module boundaries inside the monolith (`api/` vs `services/` vs
  `models/`) keep a clear seam available if a piece of functionality ever
  needs to be extracted into its own service later.

**Harder / deferred:**
- No independent scaling of any single capability — if one part of the
  app becomes a bottleneck, the whole app scales (or doesn't) together.
  Acceptable at bootcamp scale; revisit only if a concrete bottleneck
  appears (see `ARCHITECTURE.md` Future Considerations).
- No built-in production-grade observability (no tracing, no external
  metrics) — debugging beyond local development will rely on structured
  logs only, until/unless that need changes.
- Infra changes require a developer to run `terraform apply` locally;
  there is no automated, auditable infra pipeline yet. This is a
  deliberate scope reduction for this stage, not an oversight.
- If a second team or contributor joins, the current convention-only
  module boundaries may need to be enforced more strictly (see
  `ARCHITECTURE.md` Future Considerations).
