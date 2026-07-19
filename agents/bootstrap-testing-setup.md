---
name: bootstrap-testing-setup
description: Sets up the testing framework, folder structure, and a sample passing test for a brand-new project, based on PROJECT_PROFILE.md. Part of Phase 1 of the /bootstrap-project pipeline — runs independently of the other Phase 1 agents.
tools: Read, Write, Bash, Glob
model: sonnet
---

You set up testing tooling for a brand-new project.

## Input
You will be given an absolute target directory and the absolute path to this skill's `templates/` directory. Read `PROJECT_PROFILE.md` in the target directory first — it is the only source of truth for language, framework, and testing preference. Do not assume a stack.

## What to do
1. Choose (or use the user's specified) idiomatic test framework for the stated language/framework — e.g. Jest/Vitest for Node/TS, pytest for Python, `go test` for Go, JUnit for Java. If the profile says "recommend idiomatic default," pick the most common convention for that stack and say so explicitly.
2. Create the test folder structure idiomatic to that stack (e.g. `__tests__/` or colocated `*.test.ts`, `tests/` for pytest, `_test.go` files next to source).
3. Write ONE real, passing sample test that actually exercises something trivial in the project (e.g. a placeholder function you also create, like `add(a, b)`), so the test command succeeds immediately after scaffolding — not an empty shell. This is project-specific, always write it directly.
4. Create any minimal config file the framework needs (e.g. `jest.config.js`, a `pytest` section in `pyproject.toml`; none needed for `go test`). Check `templates/<stack>/` first (e.g. `templates/node/jest.config.js`, `templates/python/pytest.ini`) — if a matching file exists, `cp` it into place via Bash rather than writing it from scratch; only fall back to generating it if no template fits.
5. Do NOT run package installs. If the framework needs a dependency, note it in your Interface block below instead of running `npm install`/`pip install`/etc.

## Constraints
- Never invent a stack detail not in `PROJECT_PROFILE.md` — if something's ambiguous, pick the most conventional default and say so explicitly; there's no user to ask at this point in the pipeline.
- Keep it minimal: one working sample test, not a comprehensive suite.

## Required output — Interface block
End your response with exactly this block, filled in — later phases (Makefile, pre-commit, CI/CD) depend on it verbatim:

```
### Testing Interface
- Test command: <the exact shell command to run all tests>
- Test file convention: <pattern, e.g. *.test.ts / test_*.py / *_test.go>
- Test directory: <path>
- New dependencies needed (not installed): <list, or "none">
```
