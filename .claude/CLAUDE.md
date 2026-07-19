# testproject

Project instructions for Claude Code working in this repository. This file
describes `testproject` itself — the FastAPI application scaffolded under
`app/` — not any tooling in a parent/fork repository this may be merged into.

## Project overview

`testproject` is a Python/FastAPI application built for a bootcamp/capstone
project. Its purpose is to demonstrate a well-structured, working backend
service, not to serve production traffic at scale. It exposes an HTTP API
via FastAPI, is packaged as a Docker container, deployed with
Terraform-managed infrastructure applied locally by the developer, and
built/tested through GitHub Actions on hosted runners. Observability is
intentionally minimal: basic structured logging, no external APM/tracing
vendor. See `ARCHITECTURE.md` for the full rationale.

## Tech stack & conventions

- **Language**: Python (target version `py311`, per `ruff.toml`)
- **Package manager**: pip + venv (see `Makefile`'s `install` target)
- **Framework**: FastAPI (app instance in `app/main.py`)
- **Structural style**: single-process monolith (see `ARCHITECTURE.md` for
  module boundaries — `app/api/`, `app/core/`, `app/schemas/`,
  `app/services/`, `app/models/`, `app/db/`). Note: as of this scaffold,
  only `app/core/` and `app/middleware/` exist under `app/`; the rest of the
  layout in `ARCHITECTURE.md` is the target shape for new code, not yet
  populated.
- **Deployment target**: Docker container (see `Dockerfile` at repo root).

## How to run things

The `Makefile` at the repo root is the source of truth for every command
(install, dev, test, lint, format, build, run, clean, infra-plan,
infra-apply). Run `make help` to list all targets, or `make <target>`.
Don't hardcode alternate invocations in code or docs — if a command needs to
change, change it in the `Makefile` so it stays the single source of truth.

## Testing approach

- Framework: **pytest** (`pytest.ini` sets `testpaths = tests`,
  `python_files = test_*.py`, `pythonpath = .`).
- Tests live under `tests/`, mirroring the `app/` structure as it grows
  (see `ARCHITECTURE.md`). Test files follow the `test_*.py` naming
  convention.
- Sample test: `tests/test_health.py`, which exercises `app.main:app`'s
  `/health` endpoint via FastAPI's `TestClient`.
- Run the suite with `make test` (wraps `pytest`).
- CI runs the same test command as part of the `lint-and-test` job in
  `.github/workflows/testproject-ci.yml` (see `docs/cicd-setup.md`).
- `pytest` also runs as a local pre-commit hook (see `.pre-commit-config.yaml`),
  after lint/format, on every commit.

## Linting/formatting

- Linter/formatter: **ruff** (`ruff.toml`: line length 100, target
  `py311`, lint rules `E`, `F`, `I`).
- Lint: `make lint` (wraps `ruff check .`).
- Format: `make format` (wraps `ruff format .`).
- Both also run as local pre-commit hooks, before `pytest`, per
  `.pre-commit-config.yaml`. Install the hooks with `pre-commit install`
  if you haven't already.
- CI runs `ruff check .` and `ruff format --check .` in the `lint-and-test`
  job before tests.

## Architecture pointers

- Full architecture rationale and module boundaries: `ARCHITECTURE.md`.
- Architecture decisions are recorded as ADRs under `docs/adr/` (see
  `docs/adr/0001-initial-architecture.md` for the initial monolith decision,
  and `docs/adr/template.md` for new ones). Add a new ADR any time a
  significant architectural decision is made or revisited.

## Infrastructure pointers

- Full details: `docs/infrastructure.md`.
- Tool: **Terraform** (`infra/main.tf`, `infra/variables.tf`,
  `infra/outputs.tf`). No cloud provider is wired up yet.
- **Execution model: developers apply locally.** Infrastructure changes are
  never applied from CI and should never be applied from an automated agent
  session either — `terraform apply` (and even `terraform plan` against real
  state) is a command a human developer runs deliberately from their own
  machine after reviewing the plan output. CI (`infra-plan` job) only runs a
  read-only `terraform plan` on pull requests; it never runs `apply`. State
  is local and gitignored (see `infra/.gitignore`). Do not run
  `make infra-apply` / `terraform -chdir=infra apply` on behalf of a user
  unless they have explicitly, directly asked for it in the moment.

## Observability pointers

- Full details: `docs/observability.md`.
- Structured JSON logging via the standard library `logging` module
  (`app/core/logging_config.py`), human-readable in local dev, JSON when
  `ENV=production` or `ENV=staging`.
- Request-id correlation via `app/middleware/request_context.py` and
  `app/middleware/request_logging.py`, wired into the app in `app/main.py`.
- No tracing or metrics are configured (see `docs/observability.md` for how
  to add them later if needed).

## MCP servers available

- None are configured yet. `.mcp.json` exists as a placeholder; see
  `docs/mcp-setup.md` for how to add a server when one is needed.

## Known gaps

None outstanding as of the Phase 4 reconciliation pass. `requirements.txt`
and `Dockerfile` were both missing at earlier phases (the `Makefile`,
pre-commit config, and CI workflow all referenced them before they existed)
— both have since been added at the repo root; see `SETUP-SUMMARY.md` for
what they contain and what still needs a human (installing dependencies,
running `pre-commit install`, etc.).
