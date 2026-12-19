#!/usr/bin/env bash
# Hard limits for PRs opened by the Builder agent (branches named agent/*).
# Usage: agent-guard.sh <base-ref>   e.g. origin/main
set -euo pipefail
base="${1:?base ref required}"

files=$(git diff --name-only --diff-filter=ACMRD "$base"...HEAD)
[ -n "$files" ] || { echo "No changes."; exit 0; }

bad=$(echo "$files" | grep -Ev '\.(html|css|js)$' || true)
if [ -n "$bad" ]; then echo "::error::Agent PR touches non-web files:"; echo "$bad"; exit 1; fi

hidden=$(echo "$files" | grep -E '(^|/)\.' || true)
if [ -n "$hidden" ]; then echo "::error::Agent PR touches hidden paths:"; echo "$hidden"; exit 1; fi

changed=$(git diff --numstat "$base"...HEAD | awk '{a+=$1; d+=$2} END {print a+d+0}')
if [ "$changed" -gt 400 ]; then echo "::error::Diff too large ($changed lines, max 400)"; exit 1; fi

if git diff "$base"...HEAD | grep -E '^\+' | grep -Eq 'ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk-[A-Za-z0-9_-]{20,}|AIza[0-9A-Za-z_-]{30,}|-----BEGIN [A-Z ]*PRIVATE KEY-----'; then
  echo "::error::Possible secret in added lines"; exit 1
fi
echo "Agent guard passed ($changed changed lines)."
