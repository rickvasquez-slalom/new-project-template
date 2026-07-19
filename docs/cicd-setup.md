# CI/CD

This project uses **GitHub Actions**, per `PROJECT_PROFILE.md`.

## Workflow file

`.github/workflows/testproject-ci.yml` — named `testproject-ci.yml` (workflow
name `testproject CI`) rather than the generic `ci.yml`. This is deliberate:
per the profile's self-target note, the real target repo this project is
being merged into is itself a fork of the bootstrap-project tool and may
already have its own `.github/workflows/` directory for that tool. Using a
project-specific filename avoids any risk of colliding with (or being
confused for) that tooling's own CI.

## Runner topology

`PROJECT_PROFILE.md` names **hosted/managed runners (GitHub-hosted)**, so
every job uses `runs-on: ubuntu-latest`. No self-hosted runner registration
is required before this pipeline can execute.

## Triggers

Every job (except `infra-plan`, see below) runs on:
- `push` to `main`
- every `pull_request`

## Stages / jobs

1. **`lint-and-test`** — installs deps, then runs, in order:
   - `pip install -r requirements.txt`
   - `ruff check .` (lint)
   - `ruff format --check .` (format check)
   - `pytest` (tests)

   These are the exact commands from Phase 1's Testing/Lint Interface —
   nothing here is a placeholder.

2. **`docker-build`** (depends on `lint-and-test` passing) — runs
   `docker build -t testproject:ci .` to validate the app still builds into a
   container image, matching the profile's "Docker container" deployment
   target. It intentionally does **not** push the image to any registry or
   deploy it anywhere — that would need registry credentials this pipeline
   does not have. Pushing/deploying is left as a manual next step (see
   below).

3. **`infra-plan`** (runs only on `pull_request`) — runs
   `terraform -chdir=infra init` then `terraform -chdir=infra plan` as a
   read-only preview of infrastructure drift, visible in PR review. This
   comes straight from the Infrastructure Interface's plan command.

### Why there is no `terraform apply` job

Per the Infrastructure Interface from `infrastructure-setup` (Phase 1):

- **Tool**: Terraform
- **Execution model**: **developers apply locally** (not "strictly remote")
- **State backend**: local, gitignored — no remote backend configured

Because the execution model is "developers apply locally," this pipeline
intentionally does **not** add a `terraform apply` job anywhere, on any
branch. Infra changes are reviewed via the `infra-plan` job's read-only
output on PRs, but the actual `terraform apply` stays a command a developer
runs on their own machine after reviewing that plan — matching
`docs/infrastructure.md`.

**Tradeoff to be aware of:** with no CI-enforced apply step, there is no
single, auditable source of truth for what has actually been applied to real
infrastructure — two developers could apply conflicting changes from their
own machines, and local Terraform state is also a single point of loss
(it's gitignored, not backed up anywhere). This is an accepted tradeoff at
the current bootcamp/capstone scale, but if this project grows, moving to a
remote state backend (S3+DynamoDB, Terraform Cloud, etc.) is recommended
even before/independent of switching to a "strictly remote" CI-driven apply
model — see `docs/infrastructure.md` for details.

## Prerequisite gaps (resolved during Phase 4 reconciliation)

CI/CD setup (`cicd-setup`) only wires up pipeline *configuration* — it does
not create application source files. Two things this workflow depends on
were missing when this doc was first written, and have since been added by
the Phase 4 reconciliation step:

- **`requirements.txt`** at the repo root — referenced by both this workflow
  and the `Makefile`'s `install` target. Now present, listing `fastapi`,
  `uvicorn`, `pytest`, `httpx`, `ruff`, `pre-commit`, and `debugpy` (the
  concrete set actually referenced by `app/main.py`'s imports,
  `tests/test_health.py`'s `TestClient` usage, `.pre-commit-config.yaml`,
  and `DEBUGGING.md`).
- **`Dockerfile`** at the repo root — referenced by the `docker-build` job.
  Now present: a minimal single-stage `python:3.11-slim` image that installs
  `requirements.txt` and runs `uvicorn app.main:app`, matching the
  `Makefile`'s `run`/`dev` targets.

## Secrets / environment variables the human must add manually

**None are required for this pipeline to run as written**, because:

- The `lint-and-test` and `docker-build` jobs only touch this repo's own
  checkout and a locally-built image — no external service credentials.
- The `infra-plan` job runs Terraform against `infra/main.tf`, which has no
  `provider` block configured yet (see `docs/infrastructure.md`) — so no
  cloud credentials are needed for `terraform init`/`plan` to succeed as-is.

If a cloud provider is later wired into `infra/main.tf`, whichever
credentials that provider's Terraform provider needs would have to be added
as GitHub Actions repository secrets (Settings -> Secrets and variables ->
Actions) before `infra-plan` could run against real infrastructure — for
example (illustrative only, not required today):

- AWS: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_REGION`
- GCP: `GOOGLE_APPLICATION_CREDENTIALS`
- Azure: `ARM_CLIENT_ID`, `ARM_CLIENT_SECRET`, `ARM_SUBSCRIPTION_ID`, `ARM_TENANT_ID`

And if the `docker-build` job is later extended to push to a registry, that
would need registry credentials as secrets too (e.g. `DOCKERHUB_USERNAME`/
`DOCKERHUB_TOKEN`, or a cloud registry's equivalent) — not configured here.
