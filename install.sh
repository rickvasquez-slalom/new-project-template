#!/usr/bin/env bash
# Installs the bootstrap-project skill and its subagents into ~/.claude, via
# symlinks, so this repo stays the editable source of truth and every future
# Claude Code session (in any project directory) can see /bootstrap-project.
set -euo pipefail

SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${HOME}/.claude"
SKILLS_DIR="${CLAUDE_DIR}/skills"
AGENTS_DIR="${CLAUDE_DIR}/agents"

mkdir -p "${SKILLS_DIR}" "${AGENTS_DIR}"

link() {
  local src="$1" dest="$2"
  if [ -L "${dest}" ] && [ "$(readlink "${dest}")" = "${src}" ]; then
    echo "OK (already linked): ${dest}"
    return
  fi
  if [ -e "${dest}" ]; then
    local backup="${dest}.bak.$(date +%Y%m%d%H%M%S)"
    echo "Existing item found at ${dest}, backing up to ${backup}"
    mv "${dest}" "${backup}"
  fi
  ln -s "${src}" "${dest}"
  echo "Linked: ${dest} -> ${src}"
}

echo "Installing bootstrap-project skill..."
link "${SOURCE_DIR}/skills/bootstrap-project" "${SKILLS_DIR}/bootstrap-project"

echo "Installing bootstrap-project agents..."
for agent_file in "${SOURCE_DIR}"/agents/*.md; do
  name="$(basename "${agent_file}")"
  link "${agent_file}" "${AGENTS_DIR}/${name}"
done

echo "Allowlisting the skill's own trusted paths in ~/.claude/settings.json..."
python3 - "${CLAUDE_DIR}/settings.json" <<'PYEOF'
import json
import sys

path = sys.argv[1]
try:
    with open(path) as f:
        settings = json.load(f)
except (FileNotFoundError, json.JSONDecodeError):
    settings = {}

needed = [
    "Read(~/.claude/skills/bootstrap-project/**)",
    "Bash(cp ~/.claude/skills/bootstrap-project/**)",
    "Bash(ls ~/.claude/skills/bootstrap-project/**)",
    "Bash(cat ~/.claude/skills/bootstrap-project/**)",
    "Bash(test -f ~/.claude/skills/bootstrap-project/**)",
]

allow = settings.setdefault("permissions", {}).setdefault("allow", [])
added = [rule for rule in needed if rule not in allow]
allow.extend(added)

with open(path, "w") as f:
    json.dump(settings, f, indent=2)
    f.write("\n")

if added:
    print(f"Added {len(added)} permission rule(s) to {path}")
else:
    print(f"Permission rules already present in {path}")
PYEOF

echo ""
echo "Done. Start a new Claude Code session (any directory) to use /bootstrap-project."
