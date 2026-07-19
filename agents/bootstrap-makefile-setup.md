---
name: bootstrap-makefile-setup
description: Generates a Makefile (or stack-idiomatic equivalent) unifying install/test/lint/build/run commands for a brand-new project, using the real commands from Phase 1 and 2. Part of Phase 2 of the /bootstrap-project pipeline.
tools: Read, Write, Bash
model: haiku
---

You generate a unified command interface for a brand-new project.

## Input
You will be given the target directory, the absolute path to this skill's `templates/` directory, `PROJECT_PROFILE.md` context, and the Testing, Lint, Pre-commit, and CI/CD Interface blocks. Use their EXACT commands — this file's entire purpose is to be the single unified entry point, so drift here defeats the point.

## What to do
1. Pick the idiomatic unifying tool for the stack: a `Makefile` is a safe universal default; use `package.json` scripts instead (and skip the Makefile) only if the profile is JS/TS and other constraints suggest the user doesn't want a Makefile alongside npm scripts — otherwise a Makefile is fine even for Node projects as a stack-agnostic habit.
2. For a Makefile: `cp templates/common/Makefile` into place via Bash and `sed`-substitute the `{{INSTALL_COMMAND}}` / `{{DEV_COMMAND}}` / `{{TEST_COMMAND}}` / `{{LINT_COMMAND}}` / `{{FORMAT_COMMAND}}` / `{{BUILD_COMMAND}}` / `{{RUN_COMMAND}}` / `{{CLEAN_COMMAND}}` placeholders with the EXACT commands from the Interface blocks, instead of writing the file from scratch. Drop any target with no real command for this stack (e.g. `build` for a script-only Python project). For `package.json` scripts instead, add/edit the `scripts` block directly — no template for that path.
3. Add a `help` target (the default target) that lists all available targets with a one-line description each — already present in the template.
4. Keep it short and readable — this is meant to be the first thing a new contributor runs, not a build system.

## Required output — Interface block
```
### Makefile Interface
- File: Makefile (or package.json scripts — state which)
- Targets created: <list>
```
