#!/usr/bin/env bash
# ck-stamp.sh — the facts a skill injects with !`…` before its first line is read.
#
# Usage:
#   ck-stamp           the layout stamp: _ck-code/tasks/VERSION.md, else a pre-v8 tasks/VERSION.md,
#                      else "LITE — <plan>" for a ck-code-lite project, else "ABSENT — …"
#   ck-stamp markers   which of the ck-code stamp and the ck-code-lite plan exist, or "none"
#   ck-stamp trunk     trunk_branch: of SETTINGS.md, else the remote default, else main
#
# A script and not inline shell: Claude Code refuses a load-time command holding a quoted
# "$(…)", which it cannot check before running, and the skill then never loads.
# Resolves from the git root, or the cwd outside a repo. Read-only. Bash 3.2, BWK awk.

set -uo pipefail

cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" || exit 1

case "${1:-}" in
  "")
    for f in _ck-code/tasks/VERSION.md tasks/VERSION.md; do
      [ -f "$f" ] && { cat "$f"; exit 0; }
    done
    for f in _ck-code-lite/tasks/PLAN.md tasks/PLAN.md; do
      [ -f "$f" ] && { echo "LITE — $f"; exit 0; }
    done
    echo "ABSENT — no _ck-code/tasks/VERSION.md"
    ;;
  markers)
    n=0
    for f in _ck-code/tasks/VERSION.md _ck-code-lite/tasks/PLAN.md; do
      [ -e "$f" ] && { echo "$f"; n=1; }
    done
    [ "$n" = 1 ] || echo none
    ;;
  trunk)
    t=$(awk -F': *' '/^trunk_branch:/{print $2; exit}' _ck-code/tasks/SETTINGS.md 2>/dev/null)
    [ -n "$t" ] || t=$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||')
    echo "${t:-main}"
    ;;
  *) echo "usage: ck-stamp [markers|trunk]" >&2; exit 2 ;;
esac
