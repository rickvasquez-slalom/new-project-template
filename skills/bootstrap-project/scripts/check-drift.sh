#!/usr/bin/env bash
# Deterministic drift checks for a /bootstrap-project output. Run by
# bootstrap-aggregator BEFORE it starts re-reading files by hand — this
# script catches the mechanical cross-file command/config mismatches so
# the aggregator's LLM reasoning is spent on fixes, not on discovery.
#
# This is a fast path, not a replacement for the aggregator's judgment:
# it can't check whether .claude/CLAUDE.md accurately describes the repo,
# whether the architecture doc's style matches the stated scale, or catch
# anything not expressible as a grep. The aggregator still does those.
#
# Usage: check-drift.sh <target-directory>
set -uo pipefail

TARGET="${1:?Usage: check-drift.sh <target-directory>}"
cd "$TARGET" || { echo "FAIL: cannot cd into $TARGET"; exit 1; }

PASS=0
FAIL=0
WARN=0

pass() { echo "PASS: $1"; PASS=$((PASS + 1)); }
fail() { echo "FAIL: $1"; FAIL=$((FAIL + 1)); }
warn() { echo "WARN: $1"; WARN=$((WARN + 1)); }

MAKEFILE="Makefile"
PROFILE="PROJECT_PROFILE.md"

CI_FILE=""
for f in .github/workflows/*.yml .github/workflows/*.yaml .gitlab-ci.yml .circleci/config.yml Jenkinsfile azure-pipelines.yml; do
  if [ -f "$f" ]; then CI_FILE="$f"; break; fi
done

PRECOMMIT_FILE=""
for f in .pre-commit-config.yaml lint-staged.config.js .lintstagedrc.js .husky/pre-commit; do
  if [ -f "$f" ]; then PRECOMMIT_FILE="$f"; break; fi
done

if [ ! -f "$MAKEFILE" ]; then
  warn "No Makefile found at root — skipping Makefile-anchored checks"
else
  TEST_CMD=$(awk '/^test:/{getline; gsub(/^\t/, ""); print; exit}' "$MAKEFILE")
  LINT_CMD=$(awk '/^lint:/{getline; gsub(/^\t/, ""); print; exit}' "$MAKEFILE")
  CLEAN_LINE=$(awk '/^clean:/{getline; gsub(/^\t/, ""); print; exit}' "$MAKEFILE")

  # Some tools (pre-commit's ruff-pre-commit hook, husky+lint-staged, etc.)
  # legitimately reference a tool via a framework hook id/args rather than
  # the raw shell command Makefile uses. An exact substring match is the
  # strong signal; failing that, fall back to a loose check for the tool's
  # base binary name before calling it drift — a FAIL here should mean
  # "nothing related found at all," not "not byte-for-byte identical."
  base_token() {
    # Strip common runner prefixes, return the first remaining word.
    echo "$1" | sed -E 's/^(python -m |npm run |npx |yarn |pnpm |go )//' | awk '{print $1}'
  }

  check_command_parity() {
    local cmd="$1" file="$2" file_label="$3" kind="$4"
    local tool
    tool=$(base_token "$cmd")
    if grep -qF "$cmd" "$file"; then
      pass "$file_label $kind command matches Makefile ('$cmd')"
    elif [ -n "$tool" ] && grep -qi "$tool" "$file"; then
      warn "$file_label references '$tool' but not the exact command '$cmd' — likely a framework hook (e.g. pre-commit's official ruff hook), verify manually"
    else
      fail "$file_label $kind command does NOT match Makefile's '$cmd' (no trace of it or its base tool found)"
    fi
  }

  if [ -n "$TEST_CMD" ]; then
    if [ -n "$PRECOMMIT_FILE" ]; then
      check_command_parity "$TEST_CMD" "$PRECOMMIT_FILE" "pre-commit ($PRECOMMIT_FILE)" "test"
    else
      warn "No pre-commit config found — cannot check test command parity"
    fi
    if [ -n "$CI_FILE" ]; then
      check_command_parity "$TEST_CMD" "$CI_FILE" "CI ($CI_FILE)" "test"
    else
      warn "No CI config found — cannot check test command parity"
    fi
  else
    warn "Could not extract a 'test:' target from Makefile"
  fi

  if [ -n "$LINT_CMD" ]; then
    if [ -n "$PRECOMMIT_FILE" ]; then
      check_command_parity "$LINT_CMD" "$PRECOMMIT_FILE" "pre-commit ($PRECOMMIT_FILE)" "lint"
    fi
    if [ -n "$CI_FILE" ]; then
      check_command_parity "$LINT_CMD" "$CI_FILE" "CI ($CI_FILE)" "lint"
    fi
  else
    warn "Could not extract a 'lint:' target from Makefile"
  fi

  if [ -f ".gitignore" ] && [ -n "$CLEAN_LINE" ]; then
    MISSING=""
    for token in $CLEAN_LINE; do
      case "$token" in
        rm | -rf | -r | -f) continue ;;
      esac
      base="${token%/}"
      if ! grep -qF "$base" .gitignore; then
        MISSING="$MISSING $token"
      fi
    done
    if [ -z "$MISSING" ]; then
      pass ".gitignore covers every artifact in Makefile's clean target"
    else
      fail ".gitignore is missing entries for clean-target artifacts:$MISSING"
    fi
  elif [ ! -f ".gitignore" ]; then
    fail "No root .gitignore found"
  fi
fi

if [ -f "$PROFILE" ] && [ -n "$CI_FILE" ]; then
  TOPOLOGY=$(grep -i "CI/CD runner topology" "$PROFILE" | head -1)
  # Scope to actual runs-on lines (or equivalent), not comments/prose that
  # happen to mention "self-hosted" while explaining the opposite choice.
  RUNS_ON_LINES=$(grep -iE "runs-on:|runs on:|agent:|executor:" "$CI_FILE")
  if echo "$TOPOLOGY" | grep -qi "self-hosted"; then
    if echo "$RUNS_ON_LINES" | grep -qi "self-hosted"; then
      pass "CI runner topology matches profile (self-hosted)"
    else
      fail "Profile says self-hosted runners but no runner-assignment line in CI mentions 'self-hosted'"
    fi
  elif echo "$TOPOLOGY" | grep -qi "hosted"; then
    if echo "$RUNS_ON_LINES" | grep -qi "self-hosted"; then
      fail "Profile says hosted/managed runners but a runner-assignment line in CI uses 'self-hosted'"
    else
      pass "CI runner topology matches profile (hosted/managed)"
    fi
  else
    warn "Could not determine runner topology from profile"
  fi
fi

if [ -f "$PROFILE" ] && [ -n "$CI_FILE" ]; then
  EXEC_MODEL=$(grep -i "Infrastructure execution model" "$PROFILE" | head -1)
  if grep -qiE "terraform[^\"]*apply|pulumi up|cdk deploy" "$CI_FILE"; then
    HAS_APPLY="yes"
  else
    HAS_APPLY="no"
  fi
  if echo "$EXEC_MODEL" | grep -qiE "strictly remote|not sure|unsure"; then
    if [ "$HAS_APPLY" = "yes" ]; then
      pass "CI has an infra-apply stage, matching 'strictly remote' execution model"
    else
      fail "Profile says strictly-remote infra execution but CI has no apply/deploy stage"
    fi
  elif echo "$EXEC_MODEL" | grep -qi "locally"; then
    if [ "$HAS_APPLY" = "no" ]; then
      pass "CI has no infra-apply stage, matching 'developers apply locally'"
    else
      fail "Profile says developers apply locally but CI has an apply/deploy stage — should be plan-only"
    fi
  else
    warn "Could not determine infra execution model from profile (or no infra tool chosen)"
  fi
fi

echo ""
echo "== Summary: $PASS passed, $FAIL failed, $WARN warnings =="
[ "$FAIL" -eq 0 ]
