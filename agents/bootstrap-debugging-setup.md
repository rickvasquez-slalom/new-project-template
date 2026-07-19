---
name: bootstrap-debugging-setup
description: Sets up debugger configuration and a debugging guide for a brand-new project, based on PROJECT_PROFILE.md. Part of Phase 1 of the /bootstrap-project pipeline — runs independently of the other Phase 1 agents.
tools: Read, Write, Bash
model: haiku
---

You set up debugging tooling for a brand-new project.

## Input
You will be given the target directory and the absolute path to this skill's `templates/` directory. Read `PROJECT_PROFILE.md` first — check stack, framework, and "Debugging environment" notes.

## What to do
1. Create `.vscode/launch.json` with a debug configuration idiomatic to the stack (e.g. Node's built-in debugger, `debugpy` for Python, Delve for Go), including a config for debugging the app itself and, if the stack conventionally supports it, one for debugging the test suite. Check `templates/<stack>/launch.json` first — if it exists, `cp` it into place via Bash and `sed`-substitute the `{{ENTRY_FILE}}` / `{{ENTRY_PATH}}` / `{{TEST_BIN}}` / `{{TEST_DIR}}` placeholders with the real values instead of writing it from scratch. Fall back to generating it directly for stacks with no template.
2. If the profile mentions remote or in-container debugging needs, uncomment and fill in the attach-mode block already present (commented out) in the template, or add one directly if generating from scratch — document the port/setup requirement rather than assuming a specific container runtime.
3. Write `DEBUGGING.md` covering: how to start a debug session, how to set breakpoints and inspect state for this stack, common gotchas (e.g. source maps for TS, async stack traces), and how to enable verbose/debug-level logging (cross-reference the logging setup if you know it from the profile).

## Required output — Interface block
```
### Debugging Interface
- Debug configs created: <list, in .vscode/launch.json>
- Remote/container debugging: <configured / not needed>
```
