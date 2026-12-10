#!/usr/bin/env bash
# ck-migrate.sh — bring an older ck-code project to the v8 layout, deterministically.
#
# Everything v7 → v8 changes is mechanical, so it is a script, not prose a model
# re-derives: it runs the same way every time and tests/smoke.sh proves it.
#
# Usage:
#   ck-migrate.sh v8 [--dry-run] [--commit]      (v7 is accepted as the old name)
#   ck-migrate.sh lite [--dry-run]               gather a lite project's files into _ck-code-lite/
#                                                (step L0 of skills/migrate/references/lite-migration.md)
#
#   --dry-run  print every change; change nothing
#   --commit   stage and commit the result as one revertable commit
#
# What it does:
#   0. Moves ck-code's files into _ck-code/ with git mv (history follows): tasks/,
#      docs/architecture/, docs/specs/, docs/replica/, docs/design-brief.md. Every path
#      written inside the moved Markdown and JSON is rewritten to its new home.
#   1. _ck-code/tasks/VERSION.md is rewritten: layout: v8, requires: ck-code >= 7.36.0.
#
# Refuses: a dirty tree, a project that is already v8 (a no-op, exit 0), a newer layout,
# a target that already exists, a v6-or-older project (install ck-code 7.36.x, run
# /ck-code:migrate there, then update), and a ck-code-lite project (the migrate skill converts it).
#
# Idempotent: every step checks before it writes, so a second run finds nothing to do.

set -uo pipefail

CK_HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
# shellcheck source=scripts/lib/ck-common.sh
. "$CK_HERE/lib/ck-common.sh"

TARGET="${1:-}"
case "$TARGET" in v8|v7|lite) ;; *) awk 'NR>=3 { if ($0 !~ /^#/) exit; sub(/^# ?/, ""); print }' "$0"; exit 1 ;; esac
shift
DRY=0; COMMIT=0
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    --commit)  COMMIT=1 ;;
    *) echo "ck-migrate: unknown option $a" >&2; exit 1 ;;
  esac
done

die() { echo "ck-migrate: ERROR — $*" >&2; exit 1; }
say() { echo "  $*"; }
do_() { if [ "$DRY" -eq 1 ]; then return 0; fi; "$@"; }

TOP="$(git rev-parse --show-toplevel 2>/dev/null)" || die "not a git repository"
cd "$TOP" || die "cannot enter $TOP"

# ---- lite: one place for the sources ---------------------------------------------------
# A lite plan sits in _ck-code-lite/ (ck-code-lite 1.28.0+), at the root (older lite), or in a
# one-shot run that never reached its hand-over (.ck-oneshot/, never an issue run's). The lite
# map reads _ck-code-lite/ only, so the other two move there first, with git mv where tracked.
if [ "$TARGET" = lite ]; then
  L=_ck-code-lite; pairs=""
  add() { [ -e "$1" ] && pairs="$pairs$1	$2
"; }
  add tasks/PLAN.md $L/tasks/PLAN.md; add docs/ARCHITECTURE.md $L/docs/ARCHITECTURE.md
  add docs/areas $L/docs/areas; add docs/design-system $L/docs/design-system
  add docs/replica $L/docs/replica; add docs/design-brief.md $L/docs/design-brief.md
  shot=""
  if [ -f .ck-oneshot/PLAN.md ] && [ "$(cat .ck-oneshot/mode 2>/dev/null || echo shot)" = shot ]; then
    [ -f .ck-oneshot/ARCHITECTURE.md ] || die ".ck-oneshot/ has no ARCHITECTURE.md yet — resume the run with /ck-oneshot:shot first"
    shot=yes
    add .ck-oneshot/PLAN.md $L/tasks/PLAN.md; add .ck-oneshot/ARCHITECTURE.md $L/docs/ARCHITECTURE.md
    add .ck-oneshot/areas $L/docs/areas
  fi
  [ -n "$pairs" ] || { [ -f $L/tasks/PLAN.md ] && { echo "ck-migrate: lite sources already in $L/"; exit 0; }; die "no lite plan here"; }
  seen=" "
  while IFS='	' read -r src dst; do
    [ -n "$src" ] || continue
    [ ! -e "$dst" ] || die "both $src and $dst exist — merge them by hand, then run again"
    case "$seen" in *" $dst "*) die "two sources for $dst — merge them by hand, then run again" ;; esac
    seen="$seen$dst "
  done <<PAIRS
$pairs
PAIRS
  while IFS='	' read -r src dst; do
    [ -n "$src" ] || continue
    say "move     $src → $dst"
    [ "$DRY" -eq 1 ] && continue
    mkdir -p "$(dirname "$dst")" || die "cannot create $(dirname "$dst")"
    if [ -n "$(git ls-files -- "$src" | head -n 1)" ]; then git mv -k -- "$src" "$dst"; fi
    [ ! -e "$src" ] || [ -e "$dst" ] || mv -- "$src" "$dst" || die "cannot move $src"
  done <<PAIRS
$pairs
PAIRS
  if [ "$DRY" -eq 0 ]; then
    [ -z "$shot" ] || { rm -rf .ck-oneshot; say "removed  .ck-oneshot/ (the one-shot run ends here)"; }
    rmdir tasks docs 2>/dev/null
    git add -A $L
  fi
  echo "ck-migrate: lite sources in $L/$([ "$DRY" -eq 1 ] && echo ' · DRY RUN')"
  exit 0
fi
[ -d tasks ] || [ -d _ck-code/tasks ] || die "no tasks/ or _ck-code/tasks/ — nothing to migrate"
[ -f tasks/PLAN.md ] && [ ! -f tasks/VERSION.md ] && die "tasks/PLAN.md is a ck-code-lite plan — /ck-code:migrate converts it"
[ -f _ck-code-lite/tasks/PLAN.md ] && [ ! -f tasks/VERSION.md ] && [ ! -f _ck-code/tasks/VERSION.md ] \
  && die "_ck-code-lite/tasks/PLAN.md is a ck-code-lite plan — /ck-code:migrate converts it"

# The stamp, wherever it still is: _ck-code/ once moved, tasks/ before.
stamp_file=_ck-code/tasks/VERSION.md; [ -f "$stamp_file" ] || stamp_file=tasks/VERSION.md
layout="$(awk -F: '$1=="layout" { v=$2; gsub(/^[ \t]+|[ \t]+$/,"",v); print v; exit }' "$stamp_file" 2>/dev/null)"
V6MSG="this is a v6-or-older ck-code layout. Install ck-code 7.36.x, run /ck-code:migrate there, then update to ck-code 8"
# An ordinary tasks/ folder is not ck-code's: only a stamp, a plan with epics, or a story with
# frontmatter makes it one. Without any of them there is nothing to migrate.
is_ck_tasks() {
  [ -f tasks/VERSION.md ] && return 0
  [ -n "$(find tasks -mindepth 2 -maxdepth 2 -name epics -type d 2>/dev/null | head -n 1)" ] && return 0
  [ -n "$(find tasks -type f -path '*/epics/*/stories/*.md' -exec grep -l '^id: ' {} + 2>/dev/null)" ]
}
case "$layout" in
  v8|v7) ;;
  "") if [ ! -d _ck-code/tasks ] && ! is_ck_tasks; then
        die "no ck-code project here (no tasks/VERSION.md, no tasks/<plan>/epics, no story with frontmatter) — nothing to migrate"
      fi
      die "no readable layout stamp — $V6MSG" ;;
  v[0-9]*) n=${layout#v}; [ "$n" -gt 8 ] 2>/dev/null && die "layout $layout is newer than this ck-code — update the plugin, never migrate down"
           die "layout $layout: $V6MSG" ;;
  *) die "unreadable layout stamp '$layout' in $stamp_file" ;;
esac
[ -n "$(find tasks _ck-code/tasks -type f \( -name PROJECT_OVERVIEW.md -o -name FEATURE_OVERVIEW.md \) 2>/dev/null)" ] \
  && die "a v6 plan record (PROJECT_OVERVIEW.md / FEATURE_OVERVIEW.md) is here — $V6MSG"

# What moves into _ck-code/: every source still outside it.
MOVES=""
for p in tasks docs/architecture docs/specs docs/replica docs/design-brief.md; do
  [ -e "$p" ] || continue
  [ ! -e "_ck-code/$p" ] || die "both $p and _ck-code/$p exist — merge them by hand, then run again"
  MOVES="$MOVES $p"
done
if [ "$layout" = v8 ] && [ -z "$MOVES" ]; then echo "ck-migrate: already v8 — nothing to do"; exit 0; fi

# Views a v7 reader regenerated before the migration ran are not user changes.
dirty=$(git status --porcelain | grep -vE '^\?\? (_ck-code/)?(tasks/EPICS_INDEX\.md|tasks/\.gitignore|tasks/.*STORIES_INDEX\.md)$' || true)
if [ "$DRY" -eq 0 ] && [ -n "$dirty" ]; then
  die "the working tree is not clean — commit or stash first, so the migration is one revertable commit"
fi

echo "ck-migrate: $layout → v8$([ "$DRY" -eq 1 ] && echo ' · DRY RUN')"

# ---- 0: into _ck-code/ ----------------------------------------------------------------
for p in $MOVES; do
  say "move     $p → _ck-code/$p"
  [ "$DRY" -eq 1 ] && continue
  mkdir -p "$(dirname "_ck-code/$p")" || die "cannot create $(dirname "_ck-code/$p")"
  if [ -n "$(git ls-files -- "$p" | head -n 1)" ]; then git mv -k -- "$p" "_ck-code/$p"; fi
  [ ! -e "$p" ] || [ -e "_ck-code/$p" ] || mv -- "$p" "_ck-code/$p" || die "cannot move $p"
done
if [ -n "$MOVES" ]; then
  say "paths    rewrite tasks/ and docs/… paths inside the moved .md and .json files"
  if [ "$DRY" -eq 0 ]; then
    rmdir docs 2>/dev/null
    # Only paths ck-code itself writes: its own top-level tasks/ entries (the stamp, SETTINGS,
    # the views, a plan folder) and its docs/ folders. A project's own tasks/… prose stays.
    TASK_NAMES="$(ls -A _ck-code/tasks 2>/dev/null; printf '%s\n' VERSION.md SETTINGS.md EPICS_INDEX.md .gitignore)"
    export TASK_NAMES
    find _ck-code -type f \( -name '*.md' -o -name '*.json' \) -print0 2>/dev/null \
      | xargs -0 perl -pi -e 'BEGIN { $t = join "|", map { quotemeta } grep { length } split /\n/, $ENV{TASK_NAMES}; }
          s{(?<![A-Za-z0-9_./-])(tasks/(?=(?:$t)(?![A-Za-z0-9_.-]))|docs/(?:architecture|specs|replica|design-brief\.md))}{_ck-code/$1}g'
  fi
fi
ck_root || [ "$DRY" -eq 1 ] || die "no _ck-code/tasks/ after the move"

# ---- 1: stamp ------------------------------------------------------------------------
say "stamp    _ck-code/tasks/VERSION.md → layout: v8, requires: ck-code >= 7.36.0"
if [ "$DRY" -eq 0 ]; then
  printf '%s\n' '<!-- AUTO-GENERATED by ck-code. DO NOT EDIT BY HAND. -->' '' 'layout: v8' \
    'requires: ck-code >= 7.36.0' > _ck-code/tasks/VERSION.md
  ck_run ck-index >/dev/null || echo "ck-migrate: WARN — ck-index failed; the views regenerate at the next session start" >&2
fi

[ "$DRY" -eq 1 ] && { echo "ck-migrate: dry run — nothing changed"; exit 0; }

for p in _ck-code tasks docs; do git add -A -- "$p" 2>/dev/null; done   # one missing path fails a joint add
if [ "$COMMIT" -eq 1 ]; then
  git commit -q -m "chore(ck-code): migrate the project to layout v8" \
    -m "ck-code's files now live under _ck-code/; plan records in OVERVIEW.md, views out of git, a stable version stamp." \
    || die "the commit failed — the conversion is staged; commit it by hand"
  echo "ck-migrate: done — committed as $(git rev-parse --short HEAD)"
else
  echo "ck-migrate: done — changes staged, not committed"
fi
