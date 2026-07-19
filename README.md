# Bootstrap Project — a multi-agent new-project scaffolder

A reusable, global Claude Code skill that sets up a brand-new project's entire tooling baseline in one pass: testing, linting, pre-commit hooks, a Makefile, MCP config, infrastructure-as-code (Terraform/Pulumi/CDK/Bicep/CloudFormation), a CI/CD pipeline (for whatever tool you actually use, wired to whether infra changes apply locally or only from CI), observability, architecture docs, debugging config, and starter Claude Code agents for the new project itself.

Built as the capstone of the AE Bootcamp (Sessions 1-6) — this is the multi-agent architecture those sessions were building toward: not one agent doing everything sequentially, but a small pipeline with a real dependency graph between specialized agents.

## Install

```bash
make install
```

This symlinks `skills/bootstrap-project/` and every file in `agents/` into `~/.claude/skills/` and `~/.claude/agents/`. Symlinks (not copies) so this repo stays the single editable source — change a prompt here, it's live everywhere immediately. Existing files at the destination are backed up (`*.bak.<timestamp>`), never silently overwritten. It also merges a permission allowlist into `~/.claude/settings.json` (idempotent, preserves your existing settings) so Read/`cp` access to the skill's own `templates/` never prompts — see [Token efficiency](#token-efficiency).

Start a new Claude Code session afterward (subagents and skills are discovered at session start).

Run `make help` to see available commands.

## Fork this project

This repo is meant to be forked, not shared as a single global install. Fork it, then customize before running `make install`:

- **`skills/bootstrap-project/templates/`** — swap in your own org's boilerplate (lint configs, CI workflows, Makefile conventions, ADR template) so every project this tool scaffolds already matches your standards instead of generic defaults.
- **`agents/`** — edit any of the 12 setup agents' prompts, or `templates/claude-agents/` (the starter `code-reviewer`/`tdd-developer` subagents every scaffolded project gets) to match how your team actually works.
- **`skills/bootstrap-project/PROJECT_PROFILE.template.md`** — adjust the interview questions themselves if your org has fixed defaults for some of them (e.g. always Terraform, always GitHub Actions).

Each fork runs `make install` independently — it symlinks *that fork's* `skills/` and `agents/` into *that user's* `~/.claude/`, so customizations stay local to the fork and don't require touching this upstream repo.

`/bootstrap-project` also guards against the one mistake this distribution model makes easy: pointing it at the fork's own repo (e.g. running it with no `args` from inside your clone). Before writing anything, Phase 0 checks whether the resolved target directory already looks like a bootstrap-project repo, and if so stops to ask how to proceed — since Phase 4.5's promotion copy would otherwise overwrite this repo's own `README.md`, `install.sh`, `skills/`, and `agents/` with the newly generated project's files. You get three options: add tooling to the fork without touching existing files, fully overwrite in place (with a git-recoverability check first), or pick a different target directory.

**Staying current with upstream:** since forks diverge, pull improvements deliberately instead of assuming they arrive automatically:

```bash
git remote add upstream git@github.com:rickvasquez-slalom/new-project-template.git
git fetch upstream
git merge upstream/main   # or rebase, resolve conflicts against your customized templates/agents
```

## Use

From any new, empty project directory:

```
/bootstrap-project
```

or point it at a directory to create:

```
/bootstrap-project ~/code/my-new-service
```

Phases 0-4 build the project inside the session's scratchpad (already pre-authorized), not the target directory itself, so none of the 12 setup subagents prompt for confirmation while generating files. The **only** step that touches the real target directory is a single copy at the very end (Phase 4.5), after everything is reconciled. That means at most **one** permission prompt for the whole run, regardless of how many files get created — down from one prompt per file/agent in earlier versions of this skill.

If you'd rather avoid even that one prompt, pre-authorize the target directory before invoking the skill:
- launch the session with `claude --add-dir ~/code` (its parent), or
- start the session already inside `~/code` (or wherever the new project should live).

Do this *before* running `/bootstrap-project` if you want it — it can't grant itself access mid-run. This only applies to the *target* directory, which is different every run; the skill's own `templates/`/`agents/` (a fixed, trusted path) are already allowlisted by `make install` — see [Token efficiency](#token-efficiency).

## How it works

```
Phase 0    Interview (sequential)
           → writes PROJECT_PROFILE.md into a staging directory inside the
             session scratchpad (not the target dir) — the single source of
             truth every agent below reads instead of guessing your stack

Phase 1    Independent parallel fan-out (7 agents, one message)
           testing-setup   lint-setup   mcp-setup
           observability-setup   architecture-setup   debugging-setup
           infrastructure-setup
           → each only needs the profile, none depend on each other;
             all read/write the staging directory, never the real target

Phase 2    Dependent parallel fan-out (3 agents, one message)
           precommit-setup   cicd-setup   makefile-setup
           → these wire to the REAL commands Phase 1 chose (never placeholders);
             cicd-setup also wires an infra plan/apply stage to whatever
             infrastructure-setup produced and the profile's execution model

Phase 3    Meta setup (sequential)
           agents-setup
           → scaffolds the new project's own .claude/ (CLAUDE.md + starter
             subagents), needs the full picture from Phases 1-2

Phase 4    Reconciliation (sequential)
           aggregator
           → runs scripts/check-drift.sh first (a fast, deterministic pass),
             then re-reads only what the script can't check, fixes any drift,
             writes SETUP-SUMMARY.md with a Manual Next Steps checklist

Phase 4.5  Promote (orchestrator, no subagent)
           → single `cp -a <staging>/. <target>/`, then removes staging —
             the only step that ever touches the real target directory
```

Every Phase 1/2 agent ends its output with a small `### X Interface` block (exact commands/files it produced). Those blocks are the contract passed forward — Phase 2 agents are explicitly told to use those exact commands rather than inventing their own, and the Phase 4 aggregator's whole job is checking that contract actually held.

## Why this shape (the multi-agent lesson)

This isn't a flat fan-out like a first attempt at multi-agent usually is. Three things had to be true for it to actually work:

1. **Some things are genuinely independent** (testing, linting, MCP, observability, architecture, debugging, infrastructure don't need each other's output) — safe to parallelize freely.
2. **Some things are integration surfaces, not independent work** (Makefile, pre-commit, CI/CD all just wrap other tools' commands) — running them in the same wave as the tools they wrap produces placeholder drift, e.g. a Makefile calling `npm test` in a Python project, or a CI pipeline that can't know whether to add an infra-apply stage before infrastructure-setup has decided the tool and execution model. They have to run *after*, reading the real Interface blocks.
3. **Reconciliation isn't optional** — independent agents making locally-reasonable choices will still disagree at the seams (a lint agent's exact command wording vs. what the pre-commit agent assumed). The aggregator existing as a distinct, final, skeptical pass — re-reading disk state instead of trusting reported summaries — is what catches that instead of shipping silent drift.

## What never happens automatically

No agent in this pipeline ever runs `npm install`/`pip install`, `terraform apply`/`pulumi up`/`cdk deploy`, touches real CI secrets, or performs a deploy. When the profile says infra changes are applied "strictly remote," `cicd-setup` does generate a CI workflow with a real apply *stage* — but that stage references cloud credentials as named secrets that don't exist yet, so it can't run for real until a human adds them. Everything that reaches outside the repo is generated as config/docs and surfaced explicitly in `SETUP-SUMMARY.md`'s Manual Next Steps — you run those by hand.

## Token efficiency

Five things keep the pipeline cheap (in tokens and in permission prompts) without changing what it produces:

- **Stack templates** (`skills/bootstrap-project/templates/`) — ready-made boilerplate for Node, Python, Go, and Terraform (Makefile, lint configs, CI workflows, pre-commit configs, `.editorconfig`, `.gitignore`, base `.tf` files, `.vscode/launch.json` debug configs, a stack-agnostic ADR template), plus `templates/claude-agents/` for the starter `code-reviewer`/`tdd-developer` subagents `agents-setup` writes into every new project. `testing-setup`, `lint-setup`, `precommit-setup`, `cicd-setup`, `makefile-setup`, `infrastructure-setup`, `debugging-setup`, `architecture-setup`, and `agents-setup` `cp` + `sed`-substitute a matching template via Bash instead of generating the file's contents as output tokens. Unmatched stacks/tools (Pulumi, CDK, Bicep, CloudFormation have no templates yet) fall back to normal generation — templates are a fast path, never a constraint on correctness.
- **Model tiering** — `mcp-setup`, `debugging-setup`, `precommit-setup`, and `makefile-setup` run on `model: haiku` because their work is boilerplate assembly, not judgment. Every other agent (testing, lint, observability, architecture, infrastructure, cicd, agents-setup, aggregator) stays on `sonnet` where real reasoning happens.
- **Permission allowlist** — `make install` merges a rule into `~/.claude/settings.json` so Read/`cp`/`ls`/`cat`/`test -f` against `~/.claude/skills/bootstrap-project/**` never prompt for confirmation. That path is fixed and trusted (this tool's own install), unlike the target directory the pipeline eventually writes into, which is different every run.
- **Scratchpad staging** — Phases 0-4 generate the entire project inside the session's scratchpad, not the real target directory, since the scratchpad is already pre-authorized. Only Phase 4.5's single `cp -a` ever touches the real target, so a run against an unauthorized target directory now costs at most one permission prompt total, not one per file across 12 subagents (or it can be pre-authorized per session — see [Use](#use) — to avoid even that one).
- **Scripted drift detection** (`skills/bootstrap-project/scripts/check-drift.sh`) — in a real run, `aggregator`'s "re-read every file and cross-reference every command by hand" pass was the single most expensive step in the whole pipeline (roughly a quarter of all tokens spent, more than double the next-largest agent) precisely because that kind of mechanical cross-referencing is expensive when done as pure LLM reasoning. The script now does that triage (Makefile ↔ pre-commit ↔ CI command parity, runner topology, infra-apply staging, `.gitignore` coverage) in a deterministic pass; `aggregator` reads its PASS/FAIL/WARN output and spends its tokens on fixes and on the checks that genuinely need judgment (does `.claude/CLAUDE.md` actually describe the repo, does the architecture doc fit the stated scale), not on discovery.

## Files

```
skills/bootstrap-project/
  SKILL.md                    orchestration logic (the phases above)
  PROJECT_PROFILE.template.md the interview output schema
  templates/                  stack boilerplate (Node/Python/Go/Terraform + common + claude-agents) — see "Token efficiency"
  scripts/check-drift.sh      aggregator's fast triage pass — see "Token efficiency"
agents/
  bootstrap-testing-setup.md          }
  bootstrap-lint-setup.md             } Phase 1 — independent
  bootstrap-mcp-setup.md              }
  bootstrap-observability-setup.md    }
  bootstrap-architecture-setup.md     }
  bootstrap-debugging-setup.md        }
  bootstrap-infrastructure-setup.md   }
  bootstrap-precommit-setup.md        } Phase 2 — dependent
  bootstrap-cicd-setup.md             }
  bootstrap-makefile-setup.md         }
  bootstrap-agents-setup.md           Phase 3 — meta
  bootstrap-aggregator.md             Phase 4 — reconciliation
install.sh                    symlink installer (invoked via `make install`)
Makefile                      wraps install.sh — run `make help` for targets
```
