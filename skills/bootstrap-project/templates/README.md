# Templates

Boilerplate config files for common stacks, used by the Phase 1/2/3 setup agents
(`testing-setup`, `lint-setup`, `precommit-setup`, `cicd-setup`, `makefile-setup`,
`infrastructure-setup`, `debugging-setup`, `architecture-setup`, `agents-setup`)
instead of generating these files token-by-token via the Write tool. See also
`../scripts/check-drift.sh`, which applies the same "script it instead of
reasoning about it" idea to `bootstrap-aggregator`'s reconciliation pass.

## Layout

```
templates/
  common/         stack-agnostic files (Makefile skeleton, .editorconfig, ADR template, spec template)
  node/           Node/TypeScript (lint/test config, CI, .vscode/launch.json, .gitignore)
  python/         Python (lint/test config, CI, .vscode/launch.json, .gitignore)
  go/             Go (lint config, CI, pre-commit hook, .vscode/launch.json, .gitignore)
  terraform/      infrastructure-as-code skeleton (main.tf, variables.tf, outputs.tf, backend.tf, .gitignore)
  claude-agents/  starter .claude/agents/ subagents for the NEW project (code-reviewer.md, tdd-developer.md)
```

`common/spec-template.md` is the starting point for the new project's spec-driven
development workflow — `agents-setup` copies it to the new project's own
`specs/TEMPLATE.md` (same copy-don't-regenerate rule as everything else here),
where it stays as the pattern every feature spec under `specs/` is created from.

`claude-agents/` is a different layer than the rest: those templates are the
*output* of `agents-setup` (files it writes into the target project's own
`.claude/agents/`), not config for a build tool. Same copy+substitute
mechanism, different destination.

Each stack's `gitignore` is the *project-level* one (`__pycache__/`, `node_modules/`,
etc.) — `lint-setup` owns copying it to the target's root `.gitignore`. This is
distinct from `terraform/gitignore`, which is Terraform-state-specific and lands
at `infra/.gitignore` (owned by `infrastructure-setup`), since a project can have
both a root `.gitignore` and an `infra/`-scoped one for state files.

Files meant to land as dotfiles are stored without the leading dot (`editorconfig`,
`gitignore`) because some tooling around this repo dislikes literal dotfiles in
source control. Agents copying them must rename on the way out, e.g.:
`cp templates/common/editorconfig <target>/.editorconfig`.

## How agents use these

1. Detect the stack (or infra tool) from `PROJECT_PROFILE.md`.
2. If `templates/<stack>/<file>` (or `templates/common/<file>`) exists, copy it into
   the target directory with `cp` and substitute placeholders with `sed` — do not
   re-generate the content by hand.
3. If no template matches (unlisted stack/tool, or the file needs something templates
   don't cover — e.g. Pulumi, CDK, Bicep, CloudFormation have no templates yet),
   fall back to writing it directly as before. Templates are a fast path, not a
   hard requirement — never contort a config to fit a template that doesn't
   actually suit the project's real needs.

## Placeholder convention

Templates use `{{UPPER_SNAKE_CASE}}` tokens. Substitute with `sed`, e.g.:

```bash
cp templates/node/github-actions-ci.yml <target>/.github/workflows/ci.yml
sed -i '' \
  -e "s|{{INSTALL_COMMAND}}|npm install|g" \
  -e "s|{{LINT_COMMAND}}|npm run lint|g" \
  -e "s|{{TEST_COMMAND}}|npm test|g" \
  <target>/.github/workflows/ci.yml
```

(Drop the `''` after `-i` on Linux; it's a macOS/BSD `sed` requirement.)

Common placeholders across templates: `{{INSTALL_COMMAND}}`, `{{DEV_COMMAND}}`,
`{{TEST_COMMAND}}`, `{{LINT_COMMAND}}`, `{{FORMAT_COMMAND}}`, `{{BUILD_COMMAND}}`,
`{{RUN_COMMAND}}`, `{{CLEAN_COMMAND}}`, `{{PACKAGE_MANAGER}}`. Not every template
uses every token — check the file before substituting.
