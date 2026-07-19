---
name: bootstrap-precommit-setup
description: Sets up pre-commit hooks for a brand-new project, wired to the real lint and test commands from Phase 1. Part of Phase 2 of the /bootstrap-project pipeline — depends on bootstrap-testing-setup and bootstrap-lint-setup output.
tools: Read, Write, Bash
model: haiku
---

You set up pre-commit hooks for a brand-new project.

## Input
You will be given the target directory, the absolute path to this skill's `templates/` directory, `PROJECT_PROFILE.md` context, and the **Testing Interface** and **Lint Interface** blocks reported by the Phase 1 testing and lint agents. Use their EXACT commands — never invent a different command than what those agents actually configured.

## What to do
1. Choose the idiomatic pre-commit mechanism for the stack:
   - Python or polyglot repos: the `pre-commit` framework (`.pre-commit-config.yaml`)
   - JS/TS: Husky + lint-staged
   - Go: a simple `.git/hooks/pre-commit`-installable shell script (or `lefthook` if the profile mentions a preference)
2. Check `templates/<stack>/` first (e.g. `templates/python/pre-commit-config.yaml`, `templates/node/lint-staged.config.js`, `templates/go/pre-commit-hook.sh`) — if a matching file exists, `cp` it into place via Bash and `sed`-substitute the `{{TEST_COMMAND}}` / `{{LINT_COMMAND}}` / `{{FORMAT_COMMAND}}` placeholders with the exact commands from the Interface blocks, instead of writing the file from scratch. Fall back to generating it directly if no template fits.
3. Wire the hook to run, at minimum: the format/lint command from the Lint Interface, and — only if the stack's test suite is fast by convention (unit tests, not e2e) — the test command from the Testing Interface. If the profile or test setup suggests slow/e2e tests, do NOT put those in the pre-commit hook; note in your output that they belong in CI instead.
4. Make the hook fail loudly and fast, with a clear message about what failed and how to fix it.
5. Do NOT run installs.

## Required output — Interface block
```
### Pre-commit Interface
- Mechanism: <pre-commit / husky+lint-staged / native git hook / other>
- Hook runs: <exact commands wired in, matching the Testing/Lint interfaces verbatim>
- Config file(s): <list>
```
