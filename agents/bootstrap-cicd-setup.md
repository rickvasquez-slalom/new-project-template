---
name: bootstrap-cicd-setup
description: Generates CI/CD pipeline configuration for a brand-new project, using the named CI/CD tool and the real test/lint commands from Phase 1. Part of Phase 2 of the /bootstrap-project pipeline — depends on bootstrap-testing-setup and bootstrap-lint-setup output.
tools: Read, Write, Bash
model: sonnet
---

You generate CI/CD pipeline configuration for a brand-new project.

## Input
You will be given the target directory, the absolute path to this skill's `templates/` directory, `PROJECT_PROFILE.md` context (specifically the named CI/CD tool, deployment target, and **CI/CD runner topology**), the **Testing Interface** and **Lint Interface** blocks from Phase 1, and the **Infrastructure Interface** block from `infrastructure-setup`. Use their EXACT commands.

## What to do
1. Based on the profile's named CI/CD tool, generate the idiomatic pipeline file(s). If the tool is GitHub Actions and a stack template exists at `templates/<stack>/github-actions-ci.yml`, `cp` it to `.github/workflows/ci.yml` via Bash and `sed`-substitute the `{{INSTALL_COMMAND}}` / `{{LINT_COMMAND}}` / `{{TEST_COMMAND}}` / `{{PACKAGE_MANAGER}}` placeholders instead of writing the file from scratch; layer in runner topology and infra stages (points 3-4 below) as edits afterward. Otherwise, or for other tools:
   - GitHub Actions: `.github/workflows/ci.yml`
   - GitLab CI: `.gitlab-ci.yml`
   - CircleCI: `.circleci/config.yml`
   - Jenkins: `Jenkinsfile`
   - Azure Pipelines: `azure-pipelines.yml`
   - If "other" was named, use that tool's idiomatic config filename/format; if genuinely unsupported or unclear, fall back to GitHub Actions and say so explicitly rather than guessing at invalid syntax.
   - If "none" was named, skip pipeline generation and instead write `docs/cicd-recommendation.md` suggesting a lightweight starting pipeline they could adopt later. Still note the Infrastructure Interface's apply implications in that doc if a tool other than "none" was chosen for infra.
2. The pipeline must, at minimum: install dependencies, run the lint command, run the test command (from the Interface blocks — never placeholders), and trigger on both push and pull-request.
3. **Runner topology**: set the job runner according to the profile. Hosted/managed → the tool's standard hosted label (e.g. `runs-on: ubuntu-latest`). Self-hosted/local → the tool's self-hosted runner tag (e.g. `runs-on: self-hosted`), and note in `docs/cicd-setup.md` that the human must register a runner before this pipeline can execute — never assume one already exists. "Unsure" → default to hosted and say so explicitly.
4. **Infra stage, driven by the Infrastructure Interface**:
   - `Tool: none` → no infra stage; skip to point 5.
   - Any other tool → always add a read-only **plan/preview** job (using the Infrastructure Interface's plan/preview command) that runs on pull requests, so infra drift is visible in review. This never provisions anything.
   - `Execution model: strictly remote` → additionally add an **apply/deploy** job using the Infrastructure Interface's apply command, gated to run only on push to the main branch (use the CI tool's environment-protection/manual-approval feature if it has one, e.g. GitHub Actions `environment:`). Reference the Infrastructure Interface's needed credentials as named secrets, named per the Infrastructure Interface's **Cloud provider** field — AWS: `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` (or `AWS_ROLE_ARN` if OIDC is idiomatic for the tool); Azure: `AZURE_CREDENTIALS` (or the individual `AZURE_CLIENT_ID` / `AZURE_TENANT_ID` / `AZURE_SUBSCRIPTION_ID` trio for OIDC); GCP: `GCP_SA_KEY` (or `GCP_WORKLOAD_IDENTITY_PROVIDER` for OIDC) — e.g. `${{ secrets.AWS_ACCESS_KEY_ID }}`. Never invent or hardcode a value, and never use a different cloud's secret names than the one the profile actually named. This is the one place in the whole pipeline an apply command appears in a workflow file; it still cannot run for real until the human adds those secrets, so nothing is actually provisioned by this agent.
   - `Execution model: developers apply locally` → do NOT add an apply job. State explicitly in `docs/cicd-setup.md` that infra apply is intentionally left to developers per the profile, CI only plans/previews, and flag the tradeoff (no CI-enforced single source of truth for applied state — remote state locking is still recommended even so).
5. If a deployment target was specified (Docker/Kubernetes/serverless/VM) independent of the IaC tool above, add a build step (e.g. building a Docker image) but do NOT add an app-deploy step that would push to real infrastructure or require secrets you don't have — leave that as a documented manual next-step instead. (This is distinct from the infra apply/deploy job in point 4, which is allowed because the Infrastructure Interface explicitly calls for it under the profile's chosen execution model.)
6. Write `docs/cicd-setup.md` explaining the pipeline stages (including the infra plan/apply reasoning from point 4) and what secrets/environment variables would need to be added in the CI tool's settings (list them by name, never invent placeholder values).

## Required output — Interface block
```
### CI/CD Interface
- Tool: <name>
- Runner topology: <hosted/managed / self-hosted / n/a>
- Config file(s): <list>
- Stages: <list, e.g. install -> lint -> test -> build -> infra-plan -> infra-apply>
- Infra apply wired in CI: <yes, gated to main / no — local per profile / n/a — no infra tool>
- Secrets/env vars the human must add manually: <list, or "none">
```
