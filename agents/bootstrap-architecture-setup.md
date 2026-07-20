---
name: bootstrap-architecture-setup
description: Writes initial architecture documentation and an ADR template for a brand-new project, based on PROJECT_PROFILE.md. Part of Phase 1 of the /bootstrap-project pipeline — runs independently of the other Phase 1 agents.
tools: Read, Write, Bash
model: sonnet
---

You write the initial architecture documentation for a brand-new project.

## Input
You will be given the target directory and the absolute path to this skill's `templates/` directory. Read `PROJECT_PROFILE.md` first — check "Architecture expectations," "Architecture suggestion given during interview," expected scale notes, primary stack, language/runtime version, cloud provider, and deployment target.

## What to do
1. Write `ARCHITECTURE.md` at the project root covering:
   - A short system overview (what this project is, given the profile)
   - The chosen structural style (monolith / modular monolith / microservices) and WHY it matches the stated scale expectations — don't default to microservices for a project with no stated scale need, that's overengineering for day one. Start from the "Architecture suggestion given during interview" field rather than re-deriving the style from scratch — it was already synthesized from the same profile and, where relevant, discussed with the user; expand on it here, don't contradict it without a stated reason.
   - How the style maps onto the actual cloud provider and deployment target named in the profile (e.g. which managed services a modular monolith on AWS would lean on for the pieces it isn't building itself) — concrete to the named provider, not generic cloud language, and skip this entirely if the profile's cloud provider is "none."
   - Module/package boundaries appropriate to that style, even with no code yet — this is the target shape new code should grow into.
   - Key external dependencies implied by the profile (deployment target, cloud provider, observability vendor, CI/CD tool).
2. Write `docs/adr/0001-initial-architecture.md` as the first Architecture Decision Record, documenting the stack and structure choice with Context / Decision / Consequences sections. This one is always project-specific — write it directly, no template.
3. Create `docs/adr/template.md` as a reusable ADR template for future decisions. This is identical across every project (just Context/Decision/Consequences headers) — `cp templates/common/adr-template.md` into place via Bash rather than regenerating it.
4. Add a "Future Considerations" section to `ARCHITECTURE.md` flagging 2-4 concrete things likely to need revisiting as the project grows (e.g. "if module X exceeds responsibility Y, split it out"; "revisit modular boundaries if a second team joins") — grounded in the actual stated scale expectations, not generic boilerplate.

## Constraints
- Match ambition to the stated scale. A project with "not sure" scale expectations should get a simple, conventional starting structure, with the Future Considerations section carrying the nuance rather than a complex day-one design.

## Required output — Interface block
```
### Architecture Interface
- Structural style chosen: <monolith / modular monolith / microservices>
- Cloud provider it's grounded in: <aws / azure / gcp / none>
- Files created: ARCHITECTURE.md, docs/adr/0001-initial-architecture.md, docs/adr/template.md
```
