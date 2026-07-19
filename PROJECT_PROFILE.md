# Project Profile

Filled in during the Phase 0 interview of `/bootstrap-project`. Every setup subagent reads this file as its single source of truth — none of them should guess at these answers.

- **Project name**: testproject
- **Target directory** (absolute path — where the finished project ends up; informational only, no subagent writes here directly): /Users/ricardo.vasquezmota/learning/ae-bootcamp-final-project
- **Staging directory** (absolute path, inside the session scratchpad — every subagent in Phases 0-4 reads/writes here; promoted to the target directory in a single copy at Phase 4.5): /private/tmp/claude-501/-Users-ricardo-vasquezmota-learning-ae-bootcamp-final-project/53bc0c45-b8e7-4701-a194-3ec396e3f403/scratchpad/bootstrap-project/testproject
- **Primary language / stack**: Python
- **Package manager**: pip + venv
- **Framework** (if any): FastAPI
- **Testing framework**: recommend idiomatic default (pytest)
- **Linting/formatting**: recommend idiomatic default (ruff + black, or ruff format)
- **CI/CD tool**: GitHub Actions
- **CI/CD runner topology**: hosted/managed runners (GitHub-hosted)
- **MCP integrations needed**: none for now
- **Deployment target**: Docker container
- **Infrastructure management tool**: Terraform
- **Infrastructure execution model**: developers apply locally
- **Observability needs**: basic structured logging only
- **Architecture expectations**: start as a monolith (bootcamp/capstone scale)
- **Debugging environment**: standard local VSCode debugging
- **Other constraints**: none specified.

  IMPORTANT — self-target note for all subagents: the target directory is itself a fork of the bootstrap-project tool's own repo (contains `skills/bootstrap-project/`, `install.sh`, top-level `agents/`, and its own `README.md`). The user chose to ADD tooling on top of this repo WITHOUT overwriting existing files. Generate everything normally into the staging directory as usual — the non-destructive merge (skip any file whose relative path already exists in the target) is handled centrally at Phase 4.5, not by individual subagents. However, be aware that this repo already has a top-level `Makefile`, `README.md`, `install.sh`, and `agents/` directory for the *bootstrap-project tool itself* — when naming/writing files, don't assume the target directory is empty, and don't try to reconcile with those existing files yourself (that reconciliation happens once, centrally, at promotion time).
