---
name: bootstrap-project
description: Scaffolds a brand-new software project end-to-end using a multi-agent pipeline — interviews you for stack/CI/CD/infrastructure/preferences, then generates testing, linting, pre-commit, Makefile, MCP config, infrastructure-as-code, CI/CD workflows (wired to how infra changes get applied), observability, architecture docs, debugging config, and starter Claude agents, all wired together consistently. Use when starting a new project from scratch, invoked as /bootstrap-project from inside the target directory (the current working directory is always the target).
---

# Bootstrap Project — multi-phase multi-agent project scaffolder

## When to use
Invoke when the user wants to start a brand-new project and set up its full tooling baseline in one pass: testing, linting, pre-commit hooks, Makefile, MCP config, infrastructure-as-code, CI/CD pipeline, observability, architecture docs, debugging config, and starter Claude Code agents/skills for that new project.

## Input
The target directory is always the current working directory — never ask for it, never ask for a project name either. Resolve `<real-target-dir>` as the current working directory and derive the project name from its basename automatically. (`args`, if given, is treated the same way as any other hard constraint the user states up front, not as a directory to resolve.)

## Staging: build in the scratchpad, promote once at the end

Phases 0-4 never write to the real target directory directly. Instead, resolve a **staging directory** inside the current session's scratchpad (the path given in your system prompt's "Scratchpad Directory" section) — e.g. `<scratchpad>/bootstrap-project/<project-name>` — and `mkdir -p` that instead. Every subagent prompt in Phases 0-4 gets the **staging directory** as "the target project directory" to read/write against, never the real target path. The scratchpad is already pre-authorized for the session, so none of those 12 subagent writes prompt for confirmation, regardless of where the real target lives.

Only one step touches the real target directory: after Phase 4's aggregator finishes, run a single Bash command —

```
mkdir -p <real-target-dir> && cp -a <staging-dir>/. <real-target-dir>/
```

— then `rm -rf <staging-dir>`. This is the pipeline's only permission surface for the target directory: one prompt (if it's outside the pre-authorized tree) instead of one per file across every agent. If the copy is denied or fails, leave the staging directory in place (don't delete it) and tell the user exactly where it is so nothing is lost.

Since the target directory is always the current working directory (see "Input" below), it's already inside the session's trusted tree, so the Phase 4.5 promotion copy normally doesn't prompt for permission at all.

## Phase 0 — Interview (you do this directly, no subagents, before any of Phases 1-4 start)

Gather a **Project Profile** by asking the user directly. Use the AskUserQuestion tool for the multiple-choice items, split into groups (max 4 questions per call — that's a hard tool limit, not a pacing choice). Always include a "recommend for me" style option where the user might not have a preference — this must stay stack-agnostic, so never hardcode language options as the *only* possibilities; give a few common examples plus a "not sure" option, and the rest is covered below.

**Every question must be answerable in that one call — never a listed option whose entire job is "let me type something."** AskUserQuestion already gives every question a built-in "Other" choice that opens a free-text box; that's the only free-text mechanism there is. Do not add a redundant listed option like "I'll specify one" or "ask them to name it" — clicking a plain listed option does *not* open a text field, so an option like that is a dead end, and a follow-up question asked outside the tool renders with no options window at all (this is what got stuck on "which framework"). So: every listed option should be a real, meaningful, directly-selectable answer (or a "not sure — recommend" catch-all); if the user wants something not listed, they use the tool's own "Other" — never write a second question or a bare-text prompt to capture what "Other" already captures.

**Dispatch Groups 1-4 as separate, sequential AskUserQuestion calls — never more than one pending at a time.** AskUserQuestion is an interactive UI tool: firing multiple calls in parallel in one message leaves more than one question-window pending at once, and in practice the harness fails to close/resume properly once the user answers past the first — the window for a later group can stay open with no further response even though the answer was captured (observed getting stuck on Group 2's last question, "deployment target"). So send Group 1, wait for its result, send Group 2, wait, and so on through Group 4, then ask the Group 5 open-ended questions as plain conversational text (no tool call needed — free text has no window to get stuck). This costs a few extra turns versus true parallel dispatch, but a stuck UI costs the whole interview. The one thing to watch regardless of ordering: if the user's answer to an earlier group makes a later question moot (e.g. "no CI/CD" makes runner topology irrelevant), still ask it — reconciling contradictions after the fact is easier than trying to make the questionnaire dynamically branch, and the "recommend"/"not sure" options exist for exactly this case.

**Group 1 — stack basics**
- Primary language / stack: a few common examples (e.g. "Python", "Node / TypeScript", "Go") plus "Not sure — recommend one for me"; the user reaches anything else via the tool's own "Other".
- Language/runtime version: this is always asked, never inferred — "Latest LTS / stable release (recommended)" / "Latest release, even bleeding-edge" / "Not sure — recommend one for me"; a specific pinned version (e.g. "Python 3.11", "Node 20") is named via "Other". Options stay generic here since the concrete version depends on whichever language was picked above — resolve the actual number (e.g. "Node 20 LTS") once you know both answers, when writing the profile.
- Package manager: e.g. "Use the stack's default" / "Not sure — recommend one"; a specific manager (poetry, pnpm, etc.) is named via "Other", not a separate question.
- Framework, if any: e.g. "None / plain" / "Not sure — recommend one"; a specific framework (FastAPI, Express, etc.) is named via "Other".

**Group 2 — testing & quality tooling**
- Testing framework: "Recommend the idiomatic default" / "None — skip testing setup for now"; a specific framework is named via "Other".
- Linting/formatting: "Recommend the idiomatic default" / "None — skip for now"; a specific tool is named via "Other".
- CI/CD tool: GitHub Actions / GitLab CI / CircleCI / Jenkins / none (ask explicitly — this is the one requirement the user called out by name, never skip it or assume it; a tool not listed is named via "Other")
- MCP integrations needed in this project: GitHub / none for now / not sure-recommend

**Group 3 — deployment & cloud**
- Deployment target: Docker container / Kubernetes / serverless / plain VM / not sure
- Cloud provider, if any: AWS / Azure / GCP / none — local/on-prem only (ask explicitly, every run — never assume "none" just because the deployment target sounds local; a provider not listed, e.g. a smaller host, is named via "Other")
- Infrastructure management tool: Terraform / Pulumi / AWS CDK / Bicep / CloudFormation / none for now / not sure-recommend
- Infrastructure execution model: developers apply locally / strictly remote — only CI/CD ever applies changes / not sure-recommend (this is independent of the tool choice: it governs where `apply`/`deploy` is allowed to run, not which tool is used)

**Group 4 — CI execution, observability & architecture**
- CI/CD runner topology: hosted/managed runners (e.g. GitHub-hosted) / self-hosted or local runners / not sure-recommend
- Observability needs: basic structured logging only / logging + tracing + metrics (OpenTelemetry) / none for now / not sure-recommend; a specific vendor (Datadog, etc.) is named via "Other".
- Architecture expectations: start as a monolith / modular monolith with clear boundaries / microservices from day one / not sure-recommend
- Debugging environment: standard local VSCode debugging / needs remote or in-container debugging / not sure

### Architecture suggestion (plain conversational text, after Group 4 resolves, before Group 5)

Before asking the hard-constraints question, synthesize a short (3-6 sentence) architecture recommendation grounded in what's actually been answered so far — language + version, cloud provider, deployment target, and the architecture-expectations answer — and present it to the user as plain text. Be concrete: name the actual structural style, how it maps to the chosen cloud provider (e.g. "modular monolith on AWS ECS Fargate behind an ALB" rather than just "modular monolith"), and one thing to watch as it grows. This always happens, not only when the user answered "not sure":
- If they answered "not sure — recommend," this suggestion IS the decision — record it as both the "Architecture expectations" and "Architecture suggestion given during interview" fields.
- If they picked a style explicitly, present the suggestion as a grounding/sanity-check on top of their choice (e.g. confirming it fits their stated cloud provider and scale) and give them a chance to redirect before you write the profile — but don't relitigate a clear choice into a multi-turn debate; one paragraph and move on unless they push back.

**Group 5 — hard constraints (plain conversational text after the architecture suggestion, not AskUserQuestion — open-ended, so a multiple-choice tool doesn't fit)**
The only question in this group, asked in the same message as the architecture suggestion above. Project name and target directory are never asked — target is always the current working directory, and the project name is its basename, both filled into the profile automatically:
- Any other hard constraints (compliance, monorepo vs standalone, existing internal conventions to follow)

Once all responses are back (the 4 sequential tool results, the architecture suggestion's reaction if any, and the user's reply to the hard-constraints question), write everything collected into `<staging-dir>/PROJECT_PROFILE.md`, following the structure in this skill's sibling `PROJECT_PROFILE.template.md`. This file is the single shared source of truth every subagent reads — do not let any subagent guess at profile answers itself. The profile's "Project name" field is the current directory's basename; its "Target directory" field is the current working directory (informational, for the record); "Staging directory" records where generation actually happens. Every subagent is still told the staging path directly in its prompt as "the target project directory" — it doesn't need to reconcile the two fields itself. Resolve "Language/runtime version" to a concrete, real version number before writing it (e.g. "Node 20 LTS", "Python 3.12") — never leave a vague "latest" in the profile for downstream agents to guess at.

### Self-target guard (run before writing the profile)

Since this skill itself ships as a forkable repo, guard against the resolved target directory being the bootstrap-project tool's own repo (this fork, or any other bootstrap-project checkout) — accepting that target risks Phase 4.5 later `cp -a`-ing a freshly generated project on top of the tool's own `README.md`, `install.sh`, `skills/`, and `agents/`. Run a single check via Bash:

```bash
test -f "<resolved-target-dir>/skills/bootstrap-project/SKILL.md" && echo BLOCK || echo OK
```

If it prints `OK` (including when the target doesn't exist yet, the normal case), proceed as usual.

If it prints `BLOCK`, do not silently refuse and do not silently proceed either — this is usually a mistake (e.g. running with no `args` from inside the fork) but is occasionally deliberate (the fork itself is the project being worked on — e.g. a bootcamp/capstone deliverable that wants its own tests/lint/CI added on top of the skill source). Stop and ask the user directly via AskUserQuestion, naming the concrete files at risk (this repo's `README.md`, `install.sh`, `skills/`, `agents/`, plus anything Phase 1/2 would generate that collides by name, e.g. `Makefile`), with these options:

1. **Add missing tooling to this repo without overwriting existing files** — treat the fork itself as the project. Build normally in staging, but at Phase 4.5 only copy files that don't already exist in the target; same-named collisions (`Makefile`, `README.md`, `install.sh`, etc.) are skipped, not overwritten, and listed as a conflict in `SETUP-SUMMARY.md`'s Manual Next Steps for the user to merge by hand.
2. **Fully overwrite in place** — proceed exactly like a normal run, using the current repo as the real target; Phase 4.5's `cp -a` will overwrite any colliding filenames, discarding the tool's own source except what survives in git history. Before the user commits to this option, check `git remote -v` and whether HEAD is pushed (`git log origin/<branch>..HEAD`) and tell them what's recoverable and what isn't, so the confirmation is actually informed.
3. **Use a different directory** — ask the user directly (plain text, not a Group 5 question — target directory is otherwise never asked) which directory to use instead, then re-run this guard against that new target.

Proceed only once the user has picked one of these — never assume based on how a previous run in this session went, since the answer is specific to this target directory and this moment.

## Phase 1 — Independent parallel setup (fan-out, single message, run_in_background: false)

Dispatch these 7 subagents in ONE message so they run concurrently. Each only needs `PROJECT_PROFILE.md` — they don't depend on each other's output:

- `bootstrap-testing-setup`
- `bootstrap-lint-setup`
- `bootstrap-mcp-setup`
- `bootstrap-observability-setup`
- `bootstrap-architecture-setup`
- `bootstrap-debugging-setup`
- `bootstrap-infrastructure-setup`

Prompt each with the absolute **staging** directory path (not the real target — see "Staging" above) and an instruction to read `PROJECT_PROFILE.md` there first. **Every agent ends its response with an "Interface" block** stating the exact commands/files later phases need (e.g. `testing-setup` reports the real test command; `lint-setup` reports the real lint/format commands). Capture these — paste them into the Phase 2 prompts.

`architecture-setup` and `infrastructure-setup` must read the profile's **Cloud provider**, **Language/runtime version**, and **Architecture suggestion given during interview** fields — the architecture doc and IaC scaffold should be grounded in what was actually discussed with the user in Phase 0, not re-derived from scratch.

Also pass `testing-setup`, `lint-setup`, `debugging-setup`, `architecture-setup`, and `infrastructure-setup` the absolute path to this skill's sibling `templates/` directory (i.e. `<dirname of this SKILL.md>/templates`) and tell them to check it for a matching stack template before generating a config file from scratch — see "Token efficiency" below.

## Phase 2 — Dependent parallel setup (fan-out, single message, run_in_background: false)

Dispatch these 3 subagents in ONE message. Each needs the Phase 1 Interface blocks (especially testing-setup's and lint-setup's real commands) pasted directly into its prompt, plus the staging directory and the CI/CD tool named in the profile:

- `bootstrap-precommit-setup`
- `bootstrap-cicd-setup`
- `bootstrap-makefile-setup`

These must wire to the ACTUAL commands from Phase 1, never placeholder commands like `npm test` in a non-Node project — that's exactly the kind of drift the aggregator later checks for.

`bootstrap-cicd-setup` additionally needs: the **Infrastructure Interface** block from `infrastructure-setup` (its plan/apply commands, or "none"), and the profile's **Infrastructure execution model** and **CI/CD runner topology** answers — these decide whether the pipeline gets an infra-apply stage at all and what `runs-on`/runner tag it uses.

Pass all three the same absolute `templates/` path from Phase 1 — this is where their Makefile/CI/pre-commit boilerplate should come from when a matching stack template exists.

## Phase 3 — Meta agent setup (sequential, single agent)

Dispatch `bootstrap-agents-setup` with the staging directory, the absolute `templates/` path, the profile, and a summary of everything Phase 1 and 2 created (file list + Interface blocks). It scaffolds the new project's own `.claude/` folder (project instructions + starter subagents) so the project has agentic tooling from day one — this needs the full picture, so it runs after Phases 1-2, not alongside them. It also scaffolds the project for **spec-driven development** — a `specs/` directory, a spec template, and a `CLAUDE.md` workflow section requiring a written, user-approved spec before any non-trivial feature gets implemented — so the agent handed the finished project already works spec-first instead of that being a later retrofit.

## Phase 4 — Reconciliation (sequential, single agent)

Dispatch `bootstrap-aggregator` with the staging directory and the absolute path to this skill's sibling `scripts/check-drift.sh`. It runs that script first (a fast, deterministic pass checking Makefile ↔ pre-commit ↔ CI command parity, runner topology, infra-apply staging, and `.gitignore` coverage), then re-reads whatever the script can't check (`.claude/CLAUDE.md` accuracy, architecture doc vs. stated scale), fixes any drift it finds, and writes `SETUP-SUMMARY.md` at the (staging) project root with:
- What was created, by category
- **How to Run This Project** — the real install/dev/test/lint/build commands (Makefile targets if one was generated, otherwise the raw commands from the Interface blocks), so the user can go from a finished scaffold to a running project without hunting through every generated doc
- **Next Steps to Continue With the Agent** — concretely how to keep going with Claude Code from here: installing dependencies, opening the project so `CLAUDE.md` loads, and writing the first spec under `specs/` (per `specs/TEMPLATE.md`) before asking the agent to implement it, since the project is set up for spec-driven development
- A "Manual Next Steps" checklist (installing dependencies, adding CI secrets, running `pre-commit install`, etc. — nothing here should have been silently run for the user)
- Any inconsistency it found and how it resolved it

## Phase 4.5 — Promote staging to the real target (you do this directly, no subagent)

Run the single promotion copy described in "Staging" above: `mkdir -p <real-target-dir> && cp -a <staging-dir>/. <real-target-dir>/`, then `rm -rf <staging-dir>`. This is the first and only time anything in the pipeline touches the real target directory. If this is the one place a permission prompt appears, that's expected and correct — it's now one prompt for the whole pipeline instead of dozens.

**Exception:** if the self-target guard fired earlier and the user picked "add missing tooling without overwriting," don't run the blind `cp -a`. Instead, for each file under `<staging-dir>`, copy it only if no file of that same relative path already exists under `<real-target-dir>`; skip and record (path + which agent generated it) anything that would collide. Still `rm -rf <staging-dir>` afterward, and fold the skipped-file list into `SETUP-SUMMARY.md`'s Manual Next Steps so the user knows what to merge by hand.

## Phase 5 — Report back
Show the user the real target directory and the path to `SETUP-SUMMARY.md` there, then inline (don't make them open the file to find these):
- The **How to Run This Project** commands
- The **Next Steps to Continue With the Agent** list, ending on how to start the first spec (`specs/TEMPLATE.md` → `specs/<feature>.md`) and have the agent implement against it
- The Manual Next Steps checklist
- Anything the aggregator flagged

## Design notes (why this shape)
- The interview is sequential and gates everything else — no specialist agent should be guessing at stack/CI/CD/preferences itself.
- Phase 1 is safe to parallelize because none of those 7 concerns need to know about each other's output. `infrastructure-setup` only needs the profile (tool + execution model), not any other Phase 1 agent's output.
- Phase 2 must be dependent (not folded into Phase 1) because Makefile/pre-commit/CI/CD are integration surfaces — they only make sense once real test/lint commands exist, otherwise you get placeholder drift. `cicd-setup` specifically needs `infrastructure-setup`'s Interface block for the same reason: it can't wire a plan/apply stage to commands it doesn't know yet.
- Phase 3 (`agents-setup`) and Phase 4 (`aggregator`) are deliberately sequential and last: they need the full, finished picture (accurate project instructions; drift-checking) — parallelizing them would mean reconciling against half-finished state.
- No subagent ever runs installs (`npm install`, `pip install`, etc.), runs `terraform apply`/`pulumi up`/any real provisioning command, or touches real CI/CD secrets — they generate config and documentation only; anything that touches the outside world is left as an explicit manual step in `SETUP-SUMMARY.md`. This holds even when the profile says infra execution is "strictly remote": the CI/CD workflow file is generated with an apply *stage*, but it still only runs for real once the human adds real cloud credentials as CI secrets — the pipeline itself never provisions anything during setup.
- The self-target guard in Phase 0 exists because this skill is distributed as a fork-per-user repo (see the project README's "Fork this project" section), not a single shared install — so "the target directory happens to be the tool's own repo" is a real, easy-to-hit mistake given the target is now always the current working directory (e.g. running the skill from inside the fork itself), not just a hypothetical. A single `test -f` before staging even begins is cheap enough to run unconditionally on every invocation. It asks rather than hard-blocks, because the same trigger also covers a legitimate case: someone deliberately turning the fork itself into their project (e.g. a bootcamp capstone that ships as this repo) and wanting tooling added on top of it without losing the skill source.
- Language/runtime version and cloud provider are always asked, every run, rather than folded into the "Other" free-text on the language/deployment-target questions — both silently drive downstream generation (the exact base image or version pin in CI/Docker configs; which Terraform provider block, CDK/Bicep/CloudFormation target, and which secret names `cicd-setup` names) and a wrong guess here is expensive to unwind later, so it's worth one more explicit question each rather than inferring.
- The architecture suggestion is synthesized and shown to the user as plain text (not a further AskUserQuestion round) specifically because it needs to reference answers from *all four* groups (stack, cloud, deployment, scale) at once — no single multiple-choice question could gather that combination, and it's exactly the same "open-ended, so a multiple-choice tool doesn't fit" reasoning that makes Group 5 plain text too. Piggybacking it onto the same message as the Group 5 question avoids adding a whole extra turn to the interview.
- Spec-driven development is wired in at Phase 3 (`agents-setup`), not as its own phase, because it's fundamentally the same kind of deliverable as the rest of that agent's output — project-level agentic workflow scaffolding — and needs the same full picture (real stack, real commands) to write a `CLAUDE.md` workflow section that isn't generic boilerplate.
- The infra execution model (local vs. strictly remote) is deliberately a separate interview question from the infra tool choice and from CI/CD runner topology — a team can use Terraform applied locally on hosted runners, or Pulumi applied only via CI on self-hosted runners, and so on. Conflating these would force `cicd-setup` to guess.
- Generation happens in a scratchpad staging directory, not the real target, even though the real target is now always the current (already-trusted) working directory — a first real run, back when the target could be any arbitrary directory, needed 12 separate subagents to each write outside the trusted tree and produced a permission prompt on essentially every file. The scratchpad staging approach was kept because it's still what makes Phases 0-4 fully prompt-free and keeps the pipeline's only write to the real target collapsed to one `cp -a` at the end (Phase 4.5), which stays reconciled and atomic even though a permission prompt there is no longer the common case.

## Token efficiency
- `templates/` (sibling of this file) holds ready-made boilerplate for common stacks (Node, Python, Go) and for Terraform — a Makefile skeleton, lint configs, CI workflow files, pre-commit configs, base `.tf` files, `.vscode/launch.json` debug configs, `.gitignore`, and a stack-agnostic ADR template — plus `templates/claude-agents/` for the starter `code-reviewer`/`tdd-developer` subagents `agents-setup` writes into every new project. `testing-setup`, `lint-setup`, `precommit-setup`, `cicd-setup`, `makefile-setup`, `infrastructure-setup`, `debugging-setup`, `architecture-setup`, and `agents-setup` are instructed to `cp` + `sed`-substitute a matching template via Bash instead of generating the file's contents as output tokens, when one exists for the detected stack/tool. This is a fast path only — an unmatched stack or unusual requirement always falls back to normal generation.
- `mcp-setup`, `debugging-setup`, `precommit-setup`, and `makefile-setup` run on `model: haiku` — their output is boilerplate assembly from the Interface blocks and profile, not judgment-heavy design work. Every other agent, including `infrastructure-setup` (choosing module structure, state backend, and honoring the execution model is a real judgment call), stays on `sonnet`.
- `scripts/check-drift.sh` (sibling of this file) turns most of `aggregator`'s reconciliation pass from LLM re-reading into a deterministic grep-based check. In practice this was the single most expensive step in the pipeline (roughly a quarter of total tokens across all 12 agents in one real run) precisely because "re-read every file and cross-reference every command by hand" is expensive when done as pure reasoning. The script now does that triage; the aggregator spends its tokens on the fixes and on the handful of checks that genuinely need judgment (CLAUDE.md accuracy, architecture-vs-scale fit) instead of on discovery.
