#!/usr/bin/env bash
# ck-project.sh — keep a GitHub Projects v2 board in step with a ck-code plan.
#
# The board is a GENERATED VIEW of story frontmatter, exactly like STORIES_INDEX.md
# (see references/data-model.md). Nothing about a card is authoritative: `sync` reads
# every story's `status:`, `delivery:` and `issue:`, computes the column each card
# belongs in, and pushes only the differences. That is why there is no "migrate"
# subcommand — a board that was never synced and a board that is half-synced take the
# identical code path.
#
# Two axes decide a column: `status` (is the work finished?) and `delivery` (how far has
# it travelled toward the trunk branch?). `delivery` is a cache over an immutable anchor
# — the `pr:` number — so `sync` re-answers it from GitHub on every run and it cannot
# drift. Work merged straight to the trunk has no such anchor and answers `direct`
# instead, from git alone. See references/github-projects.md.
#
# Usage:
#   ck-project.sh discover [--repo O/R]              # projects + current settings, as JSON
#   ck-project.sh init --project N [--extend]        # adopt an existing project
#   ck-project.sh init --project N --reorder         # rewrite the column order to the preset
#   ck-project.sh init --create "<title>"            # create one, provision the 7 columns
#   ck-project.sh reconcile [_ck-code/tasks/<slug>] [--dry-run] # sync, then issues: the one full pass
#   ck-project.sh sync [_ck-code/tasks/<slug>] [--dry-run]    # refresh delivery, then every card
#   ck-project.sh landed [_ck-code/tasks/<slug>]              # find work merged to trunk with no PR
#   ck-project.sh backfill [_ck-code/tasks/<slug>]            # recover pr: for pre-6.4 work
#   ck-project.sh closes <story|epic-dir|plan-dir>   # print the PR body's Closes footer
#   ck-project.sh issues [_ck-code/tasks/<slug>] [--dry-run]  # close delivered issues, tick checklists
#   ck-project.sh show                               # print resolved settings
#
# `sync` needs no board. Without one (no _ck-code/tasks/SETTINGS.md, github_issues off, or no
# project configured) it still reconciles delivery from the recorded PRs and from git,
# regenerates the views, and skips only the card moves. It asks GitHub nothing when no
# story, epic or plan carries a PR whose answer could still change.
#
# Options:
#   --owner LOGIN    project owner (default: the repo owner; "@me" for yourself)
#   --repo O/R       target repository (default: the current repo)
#   --pace N         seconds between mutating gh calls (default 1; env CK_PROJECT_PACE)
#   --dry-run        print every change that would be made; change nothing
#   --include-likely (landed) also write the candidates git cannot prove — see below
#
# Config lives in _ck-code/tasks/SETTINGS.md as flat frontmatter, read by the same awk helpers
# ck-issues.sh uses. Column NAMES are authoritative; the *_id values beside them are a
# cache — on any miss the ids are re-resolved from the live board and rewritten, so
# renaming a column in the GitHub UI self-heals instead of failing.
#
# An empty board_<role> means "this board has no such column": that transition is
# skipped, never failed. A board is never mutated by `init` unless --extend says so.
#
# Portable to bash 3.2 (no associative arrays — maps are files under a temp dir).
# JSON is parsed by `gh --jq`, which embeds its own jq engine: no jq on PATH required.

set -uo pipefail

SETTINGS_REL="_ck-code/tasks/SETTINGS.md"
CMD=""
PLAN=""
DRY=0
OWNER_ARG=""
REPO_ARG=""
PROJECT_ARG=""
CREATE_TITLE=""
EXTEND=0
REORDER=0
PACE="${CK_PROJECT_PACE:-1}"
INCLUDE_LIKELY=0

# Roles, in board order. The order is the column order a provisioned board gets, and
# also the order map_columns claims live columns in — so a role that must win an
# ambiguous name (bug over blocked) has to be listed before its rival.
ROLES="blocked todo in_progress ready_to_ship in_review bug done"

usage() { sed -n '2,40p;47,48p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-1}"; }

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------

[ $# -gt 0 ] || usage 1
CMD="$1"; shift

while [ $# -gt 0 ]; do
  case "$1" in
    --project)  [ $# -ge 2 ] || { echo "ck-project: $1 needs a value" >&2; exit 1; }; PROJECT_ARG="$2"; shift 2 ;;
    --create)   [ $# -ge 2 ] || { echo "ck-project: $1 needs a value" >&2; exit 1; }; CREATE_TITLE="$2"; shift 2 ;;
    --owner)    [ $# -ge 2 ] || { echo "ck-project: $1 needs a value" >&2; exit 1; }; OWNER_ARG="$2"; shift 2 ;;
    --repo)     [ $# -ge 2 ] || { echo "ck-project: $1 needs a value" >&2; exit 1; }; REPO_ARG="$2"; shift 2 ;;
    --pace)     [ $# -ge 2 ] || { echo "ck-project: $1 needs a value" >&2; exit 1; }; PACE="$2"; shift 2 ;;
    --extend)   EXTEND=1; shift ;;
    # Deliberately does NOT imply --extend: ensure_options matches preset NAMES, so on
    # a board spelling them "Backlog"/"On hold" it would add duplicate columns. Reorder
    # rearranges what is already there; pass both flags to do both.
    --reorder)  REORDER=1; shift ;;
    --dry-run)  DRY=1; shift ;;
    --include-likely) INCLUDE_LIKELY=1; shift ;;
    -h|--help)  usage 0 ;;
    -*)         echo "ck-project: unknown option $1" >&2; usage 1 ;;
    *)          PLAN="${1%/}"; shift ;;
  esac
done

CK_HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
# shellcheck source=scripts/lib/ck-common.sh
. "$CK_HERE/lib/ck-common.sh"

# Run from the repo root so _ck-code/tasks/ and _ck-code/tasks/SETTINGS.md resolve identically no
# matter which subdirectory the caller sat in.
ck_root || true
SETTINGS="$SETTINGS_REL"

# Every gh call reads /dev/null for stdin: most of them run inside `while read` loops,
# and a gh that touched stdin would swallow the rest of the loop's input.
gh() { command gh "$@" </dev/null; }

# `closes` answers from frontmatter alone and `landed` from frontmatter plus git, so both
# must work with no gh and no network — ship pastes a footer into a PR body on a machine
# that may never have authenticated, and a direct merge is a purely local event.
case "$CMD" in
  closes|landed|sync|reconcile|show|-h|--help|help) ;;
  *) command -v gh >/dev/null 2>&1 || { echo "ck-project: gh not found on PATH" >&2; exit 1; } ;;
esac

WORK="$(mktemp -d)" || { echo "ck-project: ERROR — cannot create a temp folder in ${TMPDIR:-/tmp}" >&2; exit 1; }
trap 'rm -rf "$WORK"' EXIT
trap 'exit 130' INT TERM
mkdir -p "$WORK/opt" "$WORK/item" "$WORK/status" "$WORK/issue" "$WORK/pr" "$WORK/prseen"

CHANGED=0
ADDED=0
SKIPPED=0
FAILURES=0

warn() { echo "ck-project: WARN — $*" >&2; }
fail() { echo "ck-project: ERROR — $*" >&2; FAILURES=$((FAILURES + 1)); }
pace() { [ "$DRY" -eq 1 ] || sleep "$PACE"; }

# jqesc — escape a string for embedding inside a double-quoted jq string literal.
jqesc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

# rget NAME — read a dynamically named variable (bash 3.2 has no name refs and
# no associative arrays, so the ROLE_*/ROLEID_* families are addressed this way).
rget() { eval "printf '%s' \"\${$1:-}\""; }
lc()   { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# optkey NAME — the on-disk key for a board-column option cache file under
# $WORK/opt/: lowercased, with `/` neutralised (a GitHub column name is
# untrusted remote data and could legitimately contain one) and a bare "."
# or ".." rejected, so a column name can never be read as a path component
# escaping $WORK/opt.
optkey() {
  local k; k=$(lc "$1")
  k=${k//\//_}
  case "$k" in ""|.|..) k="_" ;; esac
  printf '%s' "$k"
}

# ---------------------------------------------------------------------------
# Frontmatter — the shared library's reader and atomic writer
# ---------------------------------------------------------------------------

fm() { ck_fm "$@"; }
set_fm() { ck_fm_set "$@" || { warn "'$2' not written to $1"; return 1; }; }

# epic_dirs — the epic directories in scope: one plan when PLAN is set, else all.
epic_dirs() { ck_epic_dirs "$PLAN"; }

# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------

REPO=""; OWNER=""; NUMBER=""; PROJECT_ID=""; FIELD_NAME=""; FIELD_ID=""
ARCHIVE_SKIP=""; ISSUES_ON=""

load_settings() {
  [ -f "$SETTINGS" ] || return 1
  ISSUES_ON=$(fm "$SETTINGS" github_issues)
  OWNER=$(fm "$SETTINGS" github_project_owner)
  NUMBER=$(fm "$SETTINGS" github_project_number)
  PROJECT_ID=$(fm "$SETTINGS" github_project_id)
  FIELD_NAME=$(fm "$SETTINGS" board_field)
  FIELD_ID=$(fm "$SETTINGS" board_field_id)
  ARCHIVE_SKIP=$(fm "$SETTINGS" board_archive_skip)
  [ -n "$FIELD_NAME" ] || FIELD_NAME="Status"
  return 0
}

resolve_repo() {
  if [ -n "$REPO_ARG" ]; then REPO="$REPO_ARG"; return 0; fi
  REPO=$(fm "$SETTINGS" github_repo)
  [ -n "$REPO" ] && return 0
  REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || true)
  [ -n "$REPO" ] || { echo "ck-project: cannot determine the repository — pass --repo OWNER/REPO" >&2; return 1; }
  return 0
}

write_settings() { # write_settings — create or update _ck-code/tasks/SETTINGS.md
  local f="$SETTINGS" r
  mkdir -p _ck-code/tasks
  if [ ! -f "$f" ]; then
    cat > "$f" <<'EOF'
---
schema: 1
github_issues: true
trunk_branch:
---

# Project Settings

Written by `/ck-code:config` and `/ck-code:plan --publish`; safe to edit by hand.

`github_issues` is the master switch: when it is `false` or absent, every board
call in `build` and `ship` becomes a no-op and no GitHub Project is touched.

Column **names** are authoritative. Each `*_id` beside them is a cache that is
re-resolved automatically whenever it stops matching the live board, so renaming
a column in the GitHub UI needs no edit here. An **empty** `board_<role>` means
this board has no such column — that transition is skipped rather than failed.

Two frontmatter axes decide a column: `status` (is the work finished?) and
`delivery` (empty → `pr` → `merged`: how far it has travelled toward the trunk).
Columns are listed in board order; precedence is bug → blocked → delivery → status.

| Role | Set when |
|---|---|
| `board_blocked` | story `status: todo` with an unmet `blocked_by` |
| `board_todo` | story `status: todo` with every dependency met |
| `board_in_progress` | story `status: in-progress`, no open PR |
| `board_ready_to_ship` | story `status: done`, `delivery` empty — finished, no PR yet |
| `board_in_review` | `delivery: pr` — a PR is open |
| `board_bug` | story `status: bug`, at any delivery |
| `board_done` | story `status: done` and `delivery: merged` |

`board_archive_skip: true` archives the card of any `status: skip` story.

`trunk_branch` names the branch a PR must merge into for a story to count as
delivered, and the base every PR targets. Absent, it is the repository default.
EOF
  fi
  set_fm "$f" schema 1
  set_fm "$f" github_issues true
  # Rewriting trunk_branch with its own value inserts the key when it is absent and
  # never overwrites the answer the user gave.
  set_fm "$f" trunk_branch "$(fm "$f" trunk_branch)"
  set_fm "$f" github_repo "$REPO"
  set_fm "$f" github_project_owner "$OWNER"
  set_fm "$f" github_project_number "$NUMBER"
  set_fm "$f" github_project_id "$PROJECT_ID"
  set_fm "$f" board_field "$FIELD_NAME"
  set_fm "$f" board_field_id "$FIELD_ID"
  for r in $ROLES; do
    set_fm "$f" "board_$r" "$(rget "ROLE_$r")"
    set_fm "$f" "board_${r}_id" "$(rget "ROLEID_$r")"
  done
  set_fm "$f" board_archive_skip "${ARCHIVE_SKIP:-true}"
}

# ---------------------------------------------------------------------------
# Board field resolution
# ---------------------------------------------------------------------------

# load_field — populate FIELD_ID and $WORK/opt/<lowercased name> = option id.
# Falls back to the first single-select field when the configured name is gone,
# which is what makes a UI rename recoverable rather than fatal.
load_field() {
  local out esc
  # Drop any cache from an earlier call — init calls this twice, before and
  # after provisioning columns, and stale options would mask the new ones.
  rm -rf "$WORK/opt" "$WORK/fieldid"; mkdir -p "$WORK/opt"
  esc=$(jqesc "$FIELD_NAME")
  out=$(gh project field-list "$NUMBER" --owner "$OWNER" --format json --limit 50 --jq \
    ".fields[] | select(.type == \"ProjectV2SingleSelectField\") | select(.name == \"$esc\") | .id as \$f | .options[] | [\$f, .id, .name] | @tsv" 2>/dev/null)

  if [ -z "$out" ]; then
    out=$(gh project field-list "$NUMBER" --owner "$OWNER" --format json --limit 50 --jq \
      '[.fields[] | select(.type == "ProjectV2SingleSelectField")][0] as $s | $s.options[] | [$s.id, .id, .name] | @tsv' 2>/dev/null)
    [ -n "$out" ] || { fail "project $NUMBER has no single-select field to use as a board"; return 1; }
    local newname
    newname=$(gh project field-list "$NUMBER" --owner "$OWNER" --format json --limit 50 --jq \
      '[.fields[] | select(.type == "ProjectV2SingleSelectField")][0].name' 2>/dev/null)
    warn "board field '$FIELD_NAME' not found — falling back to '$newname'"
    FIELD_NAME="$newname"
  fi

  # Each option is cached as "<id>\t<name as the board spells it>", keyed by the
  # lowercased name. Keeping the original casing here is what lets map_columns
  # match case-insensitively without a second field-list call per role.
  FIELD_ID=""
  printf '%s\n' "$out" | while IFS="$(printf '\t')" read -r fid oid oname; do
    [ -n "$oname" ] || continue
    printf '%s\t%s' "$oid" "$oname" > "$WORK/opt/$(optkey "$oname")"
    printf '%s' "$fid" > "$WORK/fieldid"
  done
  [ -f "$WORK/fieldid" ] && FIELD_ID=$(cat "$WORK/fieldid")
  [ -n "$FIELD_ID" ] || { fail "could not resolve the board field id"; return 1; }
  return 0
}

opt_id()   { [ -f "$WORK/opt/$(optkey "$1")" ] && cut -f1 "$WORK/opt/$(optkey "$1")"; }
opt_name() { [ -f "$WORK/opt/$(optkey "$1")" ] && cut -f2 "$WORK/opt/$(optkey "$1")"; }

# role_matches ROLE LOWERCASED-COLUMN-NAME — does this column play this role?
# Ambiguous words are REJECTED by the wrong role before the right one is offered
# the column, because a column one role claims is never re-offered:
#   *review* rejected for todo/in_progress  -> "Ready for review"  = in_review
#   *bug*    rejected for blocked           -> "Bugs"              = bug
#   *ship*   rejected for todo              -> "Ready to Ship"     = ready_to_ship
# todo matches bare *ready* ("Ready", "Ready for dev"), which is why both "Ready for
# review" and "Ready to Ship" need an explicit rejection there.
role_matches() {
  case "$1" in
    todo)          case "$2" in *review*|*ship*|*merge*) return 1 ;; *todo*|*"to do"*|backlog*|*ready*|new|*triage*) return 0 ;; esac ;;
    in_progress)   case "$2" in *review*) return 1 ;; *progress*|*wip*|*doing*|*active*|*building*) return 0 ;; esac ;;
    ready_to_ship) case "$2" in *review*) return 1 ;; *ship*|*"to merge"*|*"ready to"*|*staged*) return 0 ;; esac ;;
    in_review)     case "$2" in *review*|*qa*|*testing*|*verify*|*approval*) return 0 ;; esac ;;
    bug)           case "$2" in *bug*|*defect*|*broken*|*regression*) return 0 ;; esac ;;
    blocked)       case "$2" in *bug*|*defect*) return 1 ;; *block*|*hold*|*stall*|*waiting*) return 0 ;; esac ;;
    done)          case "$2" in *done*|*complete*|*shipped*|*closed*|*merged*) return 0 ;; esac ;;
  esac
  return 1
}

# map_columns — fill ROLE_<role>/ROLEID_<role> by matching the board's live
# option names to roles. Column names routinely contain spaces ("In Progress"),
# so the candidate list is read line-by-line and never word-split. A column that
# one role has claimed is not offered to a later role.
map_columns() {
  local r n hit
  : > "$WORK/taken"
  for r in $ROLES; do
    hit=""
    while IFS= read -r n; do
      [ -n "$n" ] || continue
      grep -qxF "$n" "$WORK/taken" && continue
      if role_matches "$r" "$n"; then hit="$n"; break; fi
    done <<EOF
$(ls -1 "$WORK/opt" 2>/dev/null)
EOF
    if [ -n "$hit" ]; then
      printf '%s\n' "$hit" >> "$WORK/taken"
      eval "ROLE_$r=\$(cut -f2 \"\$WORK/opt/\$hit\")"
      eval "ROLEID_$r=\$(cut -f1 \"\$WORK/opt/\$hit\")"
    else
      eval "ROLE_$r=''"
      eval "ROLEID_$r=''"
    fi
  done
}

# ---------------------------------------------------------------------------
# Story → role
# ---------------------------------------------------------------------------

# build_status_map — id → status for EVERY story in the project. blocked_by may
# name a story in another plan (data-model.md: ids are globally unique), so this
# always scans all of _ck-code/tasks/ even when sync is scoped to one plan.
build_status_map() {
  local f id
  find _ck-code/tasks -type f -path '*/epics/*/stories/*.md' -print0 2>/dev/null |
  while IFS= read -r -d '' f; do
    id=$(fm "$f" id)
    [ -n "$id" ] && printf '%s' "$(fm "$f" status)" > "$WORK/status/$id"
  done
}

deps_met() { # deps_met FILE → 0 when every blocker is released (ck_blocker_met)
  local d st
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    st=""
    [ -f "$WORK/status/$d" ] && st=$(cat "$WORK/status/$d")
    ck_blocker_met "$st" || return 1
  done < <(ck_flow_list "$(fm "$1" blocked_by)")
  return 0
}

# role_for_story FILE → role name, or "archive".
# Precedence: bug → blocked → delivery → status (references/github-projects.md).
# Only `todo` is gated on dependencies: a finished or in-flight story is never
# dragged back to Blocked by a dependency that has not landed.
role_for_story() {
  local st dv
  st=$(fm "$1" status)
  dv=$(fm "$1" delivery)
  case "$st" in
    skip) echo archive; return ;;
    bug)  echo bug; return ;;
    done)
      case "$dv" in
        # `direct` is on the trunk with no PR behind it — the same arrival as `merged`,
        # reached without review, so it lands in the same column and never sees In Review.
        merged|direct) echo 'done' ;;
        pr)            echo in_review ;;
        *)             echo ready_to_ship ;;
      esac
      return ;;
    in-progress)
      # A WIP PR is still under review, even though the work is unfinished.
      if [ "$dv" = "pr" ]; then echo in_review; else echo in_progress; fi
      return ;;
  esac
  if deps_met "$1"; then echo todo; else echo blocked; fi
}

role_for_epic() { # role_for_epic EPICDIR → rollup role
  local f st dv any=0 any_bug=0 any_pr=0 any_started=0 all_done=1 all_merged=1
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    st=$(fm "$f" status)
    dv=$(fm "$f" delivery)
    [ "$st" = "skip" ] && continue
    any=1
    [ "$dv" = "pr" ] && any_pr=1
    case "$st" in
      done) case "$dv" in merged|direct) ;; *) all_merged=0 ;; esac ;;
      bug)  any_bug=1; all_done=0; all_merged=0 ;;
      in-progress) any_started=1; all_done=0; all_merged=0 ;;
      *) all_done=0; all_merged=0 ;;
    esac
  done < <(ck_story_files "$1")
  [ "$any" -eq 1 ] || { echo todo; return; }
  [ "$any_bug" -eq 1 ] && { echo bug; return; }
  if [ "$all_done" -eq 1 ]; then
    if [ "$all_merged" -eq 1 ]; then echo 'done'
    elif [ "$any_pr" -eq 1 ]; then echo in_review
    else echo ready_to_ship
    fi
    return
  fi
  [ "$any_pr" -eq 1 ] && { echo in_review; return; }
  [ "$any_started" -eq 1 ] && { echo in_progress; return; }
  echo todo
}

# ---------------------------------------------------------------------------
# Delivery reconciliation — the second axis
# ---------------------------------------------------------------------------
#
# `delivery` answers "how far has this work travelled toward the trunk branch?" It is
# a CACHE over an immutable anchor: `pr:` is a number that cannot drift, and every
# sync re-asks GitHub what that PR did. A PR merged on github.com with no ck-code
# process running is exactly the case this repairs.

TRUNK=""
DELIV_CHANGED=0

# resolve_trunk — the branch a PR must merge into to count as delivered. The project
# gets the first word (_ck-code/tasks/SETTINGS.md), the repo default is the fallback. Same
# resolution as references/branch-topology.md, so the PR base and the delivered test
# can never disagree.
resolve_trunk() {
  [ -n "$TRUNK" ] && return 0
  TRUNK=$(fm "$SETTINGS" trunk_branch)
  [ -n "$TRUNK" ] && return 0
  # The clone already knows the remote's default branch; asking git costs no network.
  TRUNK=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)
  TRUNK=${TRUNK#origin/}
  [ -n "$TRUNK" ] && return 0
  if [ -n "$REPO" ] && command -v gh >/dev/null 2>&1; then
    TRUNK=$(gh repo view "$REPO" --json defaultBranchRef -q .defaultBranchRef.name 2>/dev/null)
  fi
  [ -n "$TRUNK" ] || TRUNK="main"
}

# load_prs — ONE batched call for the whole run: number → "<state>\t<baseRef>".
# Never one call per story.
load_prs() {
  gh pr list --repo "$REPO" --state all --limit 500 --json number,state,baseRefName --jq \
    '.[] | [(.number|tostring), .state, .baseRefName] | @tsv' 2>/dev/null \
    | while IFS="$(printf '\t')" read -r n st base; do
        [ -n "$n" ] || continue
        printf '%s\t%s' "$st" "$base" > "$WORK/pr/$n"
      done
}

# pr_lookup N — guarantee the cache holds N, fetching the one PR the batch missed.
# The batch is an optimisation, not a correctness limit: in a busy repo a plan's PR
# can fall outside the newest 500, and it must still resolve.
pr_lookup() {
  [ -f "$WORK/pr/$1" ] && return 0
  local out
  out=$(gh pr view "$1" --repo "$REPO" --json state,baseRefName --jq '[.state, .baseRefName] | @tsv' 2>/dev/null)
  [ -n "$out" ] || return 1
  printf '%s' "$out" > "$WORK/pr/$1"
  return 0
}

pr_state() { [ -f "$WORK/pr/$1" ] && cut -f1 "$WORK/pr/$1"; }
pr_base()  { [ -f "$WORK/pr/$1" ] && cut -f2 "$WORK/pr/$1"; }

# resolve_one FILE PRNUM [INHERIT] — write the delivery this PR implies onto FILE.
# With INHERIT set, FILE reached this PR through its epic and does not own the pointer
# yet, so the number is written onto FILE too. Materializing BOTH fields is the whole
# contract: ck-index.sh renders the Delivery cell from `delivery:`/`pr:` on the story
# alone, and ck-doctor.sh reports a `delivery:` with no `pr:` as an ERROR. Writing one
# without the other is what left epic-level stories rendering a bare `PR` and needing a
# hand-made "anchor delivered work" commit.
resolve_one() {
  local f="$1" n="$2" inherit="${3:-}" st base want cur label
  label=$(fm "$f" id)
  [ -n "$label" ] || { [ -n "$(fm "$f" epic)" ] && label="epic $(fm "$f" epic)"; }
  [ -n "$label" ] || label="plan $(ck_plan_of "$f")"
  if ! pr_lookup "$n"; then
    warn "PR #$n (referenced by $f) not found on $REPO — delivery left unchanged"
    return 0
  fi
  st=$(pr_state "$n"); base=$(pr_base "$n")
  case "$st" in
    MERGED)
      if [ "$base" = "$TRUNK" ]; then
        want=merged
      else
        want='pr'
        warn "PR #$n merged into '$base', not the trunk '$TRUNK' — $label is not delivered yet"
      fi ;;
    OPEN)   want='pr' ;;
    CLOSED)
      want=""
      warn "PR #$n was closed without merging — clearing delivery for $label" ;;
    *) return 0 ;;
  esac
  # Anchor first. A CLOSED-unmerged PR is not an anchor — it is cleared alongside the
  # delivery it can no longer justify, which returns the story to plain inheritance.
  if [ -n "$inherit" ] && [ "$(fm "$f" pr)" != "$n" ]; then
    if [ "$st" = "CLOSED" ]; then
      :
    else
      echo "  anchor   $label  → PR #$n  (inherited from epic)"
      [ "$DRY" -eq 1 ] || { set_fm "$f" pr "$n" && DELIV_CHANGED=$((DELIV_CHANGED+1)); }
    fi
  fi
  cur=$(fm "$f" delivery)
  [ "$cur" = "$want" ] && return 0
  echo "  delivery $label  ${cur:-(none)} → ${want:-(none)}  (PR #$n)"
  [ "$DRY" -eq 1 ] && return 0
  set_fm "$f" delivery "$want" && DELIV_CHANGED=$((DELIV_CHANGED+1))
}

# ---------------------------------------------------------------------------
# Direct landings — work that reached the trunk with no PR behind it
# ---------------------------------------------------------------------------
#
# Merging a story branch into the trunk locally and pushing leaves `pr:` empty forever:
# reconcile_delivery has no anchor to ask GitHub about, so the card sits in Ready to Ship
# with the work long since shipped. `delivery: direct` is the missing answer — on the
# trunk, no PR — and it is the one delivery value with no `pr:` behind it, which is why
# ck-doctor exempts it from the "delivery with no anchor" check.
#
# The evidence is git, not GitHub: the trunk's OWN COPY of the story file. `ship` stages
# the frontmatter flip with the code it describes, so a trunk already carrying the story
# marked `done` carries the work too. That test costs one `git show`, needs no network,
# and — unlike branch ancestry — still answers after the branch was deleted, which is what
# most people do the moment a merge lands.
#
#   CERTAIN  the trunk's copy reads `status: done` AND that flip travelled with code (its
#            commit touched something outside _ck-code/tasks/, or every `files:` path is present).
#            Applied automatically, exactly like a PR sync finds merged.
#   LIKELY   no such proof, but a story/fix branch for this id is an ancestor of the
#            trunk, or every `files:` path exists there. Consistent with a direct commit
#            on main — and equally consistent with a later story having created those
#            files. Reported always, written only under --include-likely.
#
# The _ck-code/tasks/-only exclusion is what stops the `/ck-code:doctor --fix` bookkeeping commit from
# reading as a delivery: that commit carries the story file to the trunk and nothing else.

TRUNK_REF=""
LANDED_N=0
LANDED_LIKELY=0

# resolve_trunk_ref — the ref the ancestry and content tests run against. origin/<trunk>
# is the truth, because "pushed" is what the user is claiming; a clone with no remote
# falls back to the local branch.
resolve_trunk_ref() {
  [ -n "$TRUNK_REF" ] && return 0
  resolve_trunk
  git rev-parse --verify -q "refs/remotes/origin/$TRUNK" >/dev/null 2>&1 && {
    TRUNK_REF="origin/$TRUNK"; return 0; }
  git rev-parse --verify -q "refs/heads/$TRUNK" >/dev/null 2>&1 && {
    TRUNK_REF="$TRUNK"; return 0; }
  return 1
}

# landed_done_on_trunk FILE → 0 when the trunk's copy of FILE reads `status: done`.
landed_done_on_trunk() {
  # `exit` in a main rule still runs END, so the verdict travels in a flag rather than
  # in the exit status of the rule that found it.
  git show "$TRUNK_REF:$1" 2>/dev/null | awk '
    { sub(/\r$/,"") }
    FNR==1 && $0!="---" { exit }
    FNR==1 { next }
    $0=="---" { exit }
    { i=index($0,":"); if(i>0){ k=substr($0,1,i-1); v=substr($0,i+1)
        gsub(/^[ \t]+|[ \t]+$/,"",k); gsub(/^[ \t]+|[ \t]+$/,"",v)
        gsub(/^["'"'"']|["'"'"']$/,"",v)
        if(k=="status"){ if(v=="done") ok=1; exit } } }
    END { exit (ok ? 0 : 1) }'
}

# landed_with_code FILE → 0 when the newest trunk commit touching FILE also touched a
# path outside _ck-code/tasks/. A plan-only commit is bookkeeping, not a delivery.
landed_with_code() {
  local c
  c=$(git log -1 --format=%H "$TRUNK_REF" -- "$1" 2>/dev/null)
  [ -n "$c" ] || return 1
  git show --name-only --format= "$c" 2>/dev/null | grep -q -v -e '^$' -e '^_ck-code/tasks/'
}

# landed_files_present FILE → 0 when `files:` is non-empty and every path is on the trunk.
landed_files_present() {
  local p n=0
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    n=$((n+1))
    git cat-file -e "$TRUNK_REF:$p" 2>/dev/null || return 1
  done < <(ck_flow_list "$(fm "$1" files)")
  [ "$n" -gt 0 ]
}

# landed_branch ID → print a story/fix branch for ID whose tip is already in the trunk.
# Local and origin both count: the branch may have been merged from either side.
landed_branch() {
  local ref
  for ref in $(git for-each-ref --format='%(refname:short)' \
        "refs/heads/story/$1-*" "refs/heads/fix/$1-*" \
        "refs/remotes/origin/story/$1-*" "refs/remotes/origin/fix/$1-*" 2>/dev/null); do
    git merge-base --is-ancestor "$ref" "$TRUNK_REF" 2>/dev/null && { printf '%s' "$ref"; return 0; }
  done
  return 1
}

# detect_landed TIER — TIER is `certain` (the automatic pass inside sync) or `all`
# (the `landed` subcommand, which also reports and optionally writes the likely tier).
# Only a story that is finished, unanchored and undelivered is a candidate: anything with
# a `pr:` of its own or an epic's is resolve_one's business, and re-deciding it here would
# fight the PR state GitHub just gave us.
detect_landed() {
  local tier="$1" dir ef sf id dv spr ev why branch plan ov
  if ! resolve_trunk_ref; then
    [ "$tier" = "all" ] && warn "no '$TRUNK' branch in this clone — cannot tell what has landed"
    return 0
  fi
  while IFS= read -r dir; do
    [ -n "$dir" ] || continue
    ef="$dir/EPIC.md"
    [ -f "$ef" ] || continue
    # An epic or plan PR anchors every story under it; resolve_one owns those.
    [ -n "$(fm "$ef" pr)" ] && continue
    plan=$(ck_plan_of "$dir"); ov=$(ck_plan_overview "$plan" || true)
    [ -n "$ov" ] && [ -n "$(fm "$ov" pr)" ] && continue
    while IFS= read -r sf; do
      [ -n "$sf" ] || continue
      [ "$(fm "$sf" status)" = "done" ] || continue
      dv=$(fm "$sf" delivery); [ -n "$dv" ] && continue
      spr=$(fm "$sf" pr); [ -n "$spr" ] && continue
      id=$(fm "$sf" id)
      if landed_done_on_trunk "$sf" && { landed_with_code "$sf" || landed_files_present "$sf"; }; then
        ev=certain; why="$TRUNK_REF already carries it as done"
      elif branch=$(landed_branch "$id"); then
        ev=likely; why="branch $branch is merged into $TRUNK_REF"
      elif landed_files_present "$sf"; then
        ev=likely; why="every files: path exists on $TRUNK_REF"
      else
        continue
      fi
      if [ "$ev" = certain ] || [ "$INCLUDE_LIKELY" -eq 1 ]; then
        echo "  landed   ${id:-$sf}  (none) → direct  ($why)"
        LANDED_N=$((LANDED_N+1))
        [ "$DRY" -eq 1 ] || { set_fm "$sf" delivery direct && DELIV_CHANGED=$((DELIV_CHANGED+1)); }
      else
        LANDED_LIKELY=$((LANDED_LIKELY+1))
        [ "$tier" = "all" ] && echo "  likely   ${id:-$sf}  $why — not written without --include-likely"
      fi
    done < <(ck_story_files "$dir")
  done < <(epic_dirs)
}

# reconcile_delivery — refresh every delivery: in scope, materializing inheritance.
# A story with no PR of its own resolves through its epic's (integration: epic or
# feature never gives a story its own PR) and the answer is written onto the STORY,
# so ck-index, track and ck-doctor each read one field on one file.
# scoped_plans — the plans in scope: PLAN when set, else every plan.
scoped_plans() {
  if [ -n "$PLAN" ]; then printf '%s\n' "$PLAN"; else ck_plans; fi
}

# open_anchors — 0 when some file in scope carries a PR whose answer can still change:
# a `pr:` not yet `delivery: merged`, or a story with no PR of its own under an epic or a
# plan that has one and has not been materialized onto it. Nothing else needs GitHub, so
# a project with no open PR never makes a network call — ck-story syncs on every write.
open_anchors() {
  local plan ov list
  list="$WORK/anchor-files"
  : > "$list"
  while IFS= read -r plan; do
    [ -n "$plan" ] || continue
    ov=$(ck_plan_overview "$plan" || true)
    [ -n "$ov" ] && printf '%s\n' "$ov" >> "$list"
    find "$plan/epics" -mindepth 2 -maxdepth 2 -name EPIC.md 2>/dev/null >> "$list"
    ck_story_files "$plan" >> "$list"
  done < <(scoped_plans)
  [ -s "$list" ] || return 1
  tr '\n' '\0' < "$list" | xargs -0 awk '
    function unq(s) { gsub(/^[ \t"\047]+|[ \t"\047]+$/,"",s); return s }
    function plan(f,   d) { d=f; if (!sub(/\/epics\/.*$/,"",d)) sub(/\/[^\/]*$/,"",d); return d }
    FNR==1 { sub(/\r$/,""); infm=($0=="---"); pr[FILENAME]=""; dv[FILENAME]=""; next }
    { sub(/\r$/,"") }
    infm && $0=="---" { infm=0; next }
    infm { i=index($0,":"); if (i>0) { k=substr($0,1,i-1); v=unq(substr($0,i+1))
             if (k=="pr") pr[FILENAME]=v; else if (k=="delivery") dv[FILENAME]=v } }
    END {
      for (f in pr) {
        if (pr[f]!="" && dv[f]!="merged") { found=1; break }
        if (pr[f]=="") continue
        if (f ~ /\/EPIC\.md$/) epr[f]=1
        else if (f !~ /\/epics\//) ppr[plan(f)]=1
      }
      if (!found) for (f in pr) {
        if (f !~ /\/stories\//) continue
        if (pr[f]!="" || dv[f]=="merged") continue
        e=f; sub(/\/stories\/[^\/]*$/,"/EPIC.md",e)
        if ((e in epr) || (plan(f) in ppr)) { found=1; break }
      }
      exit (found ? 0 : 1)
    }'
}

# github_ready — gh on PATH and a repository to ask about. Quiet: the no-board path must
# not print an error for a project that simply never used GitHub.
github_ready() {
  command -v gh >/dev/null 2>&1 || return 1
  [ -n "$REPO" ] && return 0
  REPO=$(fm "$SETTINGS" github_repo)
  [ -n "$REPO" ] && return 0
  REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || true)
  [ -n "$REPO" ]
}

# reconcile_delivery — refresh every delivery: in scope, materializing inheritance.
# A story with no PR of its own resolves through its epic's, and failing that its plan's
# (integration: epic or plan never gives a story its own PR). The answer is written onto
# the STORY, so ck-index, track and ck-doctor each read one field on one file.
reconcile_delivery() {
  local plan ov ppr dir ef epr upr sf spr
  resolve_trunk
  if open_anchors; then
    if ! github_ready; then
      warn "PRs are recorded but gh is unavailable or no repository resolves — their delivery is not re-checked"
    else
      load_prs
      if [ -z "$(ls "$WORK/pr" 2>/dev/null)" ] && ! gh auth status >/dev/null 2>&1; then
        warn "gh is not authenticated — run 'gh auth login'; PR delivery is not re-checked"
      else
        while IFS= read -r plan; do
          [ -n "$plan" ] || continue
          ov=$(ck_plan_overview "$plan" || true)
          ppr=""; [ -n "$ov" ] && ppr=$(fm "$ov" pr)
          [ -n "$ppr" ] && resolve_one "$ov" "$ppr"
          while IFS= read -r dir; do
            [ -n "$dir" ] || continue
            ef="$dir/EPIC.md"
            [ -f "$ef" ] || continue
            epr=$(fm "$ef" pr)
            [ -n "$epr" ] && resolve_one "$ef" "$epr"
            upr="${epr:-$ppr}"
            while IFS= read -r sf; do
              [ -n "$sf" ] || continue
              spr=$(fm "$sf" pr)
              # A materialized anchor that was closed without merging is stale, not
              # authoritative: drop it so the story falls back to the PR its epic or plan
              # carries now, instead of re-resolving the dead number on every sync.
              if [ -n "$spr" ] && [ -n "$upr" ] && [ "$spr" != "$upr" ] \
                 && pr_lookup "$spr" && [ "$(pr_state "$spr")" = "CLOSED" ]; then
                echo "  anchor   $(fm "$sf" id)  PR #$spr closed unmerged → re-inheriting"
                [ "$DRY" -eq 1 ] || set_fm "$sf" pr ""
                spr=""
              fi
              if [ -n "$spr" ]; then
                resolve_one "$sf" "$spr"
              elif [ -z "$epr" ] && [ -n "$ppr" ] && [ "$(fm "$sf" status)" != "done" ]; then
                # The plan PR opens as a draft at the first epic merge, so it is not yet
                # proof that every story's work is in it — only a finished story inherits it.
                :
              elif [ -n "$upr" ]; then
                resolve_one "$sf" "$upr" inherit
              fi
            done < <(ck_story_files "$dir")
          done < <(ck_epic_dirs "$plan")
        done < <(scoped_plans)
      fi
    fi
  fi
  # Whatever GitHub could not answer for — because there was no PR to ask about — git
  # can. Runs last so it only ever sees stories the PR pass left undelivered.
  detect_landed certain
}

# regen_views — the generated views are a function of frontmatter, so anything that
# writes frontmatter regenerates them in the same phase (references/data-model.md).
# stderr is deliberately NOT swallowed: ck-index WARN lines must reach the user.
regen_views() {
  [ "$DELIV_CHANGED" -gt 0 ] || return 0
  ck_run ck-index ${PLAN:+"$PLAN"} >/dev/null || warn "ck-index failed — the generated views are stale"
}

# ---------------------------------------------------------------------------
# Board item cache
# ---------------------------------------------------------------------------

# load_items — issue number → "<item id>\t<current column>" for items belonging
# to THIS repo. A project may span repositories, so matching on the issue number
# alone would place cards from an unrelated repo.
load_items() {
  local url
  url="https://github.com/$REPO"
  gh project item-list "$NUMBER" --owner "$OWNER" --format json --limit 2000 --jq \
    ".items[] | select(.content.number != null) | select(.repository == \"$(jqesc "$url")\") | [(.content.number|tostring), .id, (.status // \"\")] | @tsv" 2>/dev/null \
    | while IFS="$(printf '\t')" read -r num iid st; do
        [ -n "$num" ] || continue
        printf '%s\t%s' "$iid" "$st" > "$WORK/item/$num"
      done
}

item_id()  { [ -f "$WORK/item/$1" ] && cut -f1 "$WORK/item/$1"; }
item_col() { [ -f "$WORK/item/$1" ] && cut -f2 "$WORK/item/$1"; }

# ---------------------------------------------------------------------------
# Mutations
# ---------------------------------------------------------------------------

add_item() { # add_item ISSUE → item id
  local iid
  if [ "$DRY" -eq 1 ]; then echo "DRY"; return 0; fi
  iid=$(gh project item-add "$NUMBER" --owner "$OWNER" \
        --url "https://github.com/$REPO/issues/$1" --format json --jq .id 2>/dev/null)
  pace
  [ -n "$iid" ] || return 1
  printf '%s\t' "$iid" > "$WORK/item/$1"
  echo "$iid"
}

set_column() { # set_column ISSUE ITEMID OPTIONID COLNAME
  if [ "$DRY" -eq 1 ]; then return 0; fi
  gh project item-edit --id "$2" --project-id "$PROJECT_ID" \
     --field-id "$FIELD_ID" --single-select-option-id "$3" >/dev/null 2>&1 || return 1
  pace
  return 0
}

archive_item() { # archive_item ITEMID
  if [ "$DRY" -eq 1 ]; then return 0; fi
  gh project item-archive "$NUMBER" --owner "$OWNER" --id "$1" >/dev/null 2>&1 || return 1
  pace
  return 0
}

# place ISSUE ROLE LABEL — the whole per-card decision, shared by sync and set.
place() {
  local issue="$1" role="$2" label="$3" iid col want wantid
  [ -n "$issue" ] || return 0

  if [ "$role" = "archive" ]; then
    [ "${ARCHIVE_SKIP:-true}" = "true" ] || { SKIPPED=$((SKIPPED+1)); return 0; }
    iid=$(item_id "$issue")
    [ -n "$iid" ] || { SKIPPED=$((SKIPPED+1)); return 0; }
    echo "  archive  #$issue  $label"
    archive_item "$iid" || fail "archive failed for #$issue"
    CHANGED=$((CHANGED+1))
    return 0
  fi

  want=$(rget "ROLE_$role")
  if [ -z "$want" ]; then SKIPPED=$((SKIPPED+1)); return 0; fi
  wantid=$(opt_id "$want")
  if [ -z "$wantid" ]; then
    warn "column '$want' no longer exists on the board — #$issue left where it is"
    SKIPPED=$((SKIPPED+1)); return 0
  fi

  iid=$(item_id "$issue")
  col=$(item_col "$issue")

  # No stickiness. In Review used to be pinned here, because "a PR is open" was not
  # expressible in frontmatter and the next sync would drag the card back to In
  # Progress. `delivery: pr` is that fact now, so the column is derived like any
  # other and cards move in both directions.

  if [ -z "$iid" ]; then
    echo "  add      #$issue → $want  $label"
    iid=$(add_item "$issue") || { fail "could not add #$issue to the board"; return 0; }
    ADDED=$((ADDED+1))
    [ "$DRY" -eq 1 ] && return 0
  elif [ "$col" = "$want" ]; then
    SKIPPED=$((SKIPPED+1)); return 0
  else
    echo "  move     #$issue  ${col:-(none)} → $want  $label"
  fi

  set_column "$issue" "$iid" "$wantid" "$want" || { fail "could not set #$issue to $want"; return 0; }
  CHANGED=$((CHANGED+1))
}

# ---------------------------------------------------------------------------
# Subcommand: discover
# ---------------------------------------------------------------------------

cmd_discover() {
  resolve_repo || exit 1
  local owner
  owner="${OWNER_ARG:-${REPO%%/*}}"
  echo "{"
  printf '  "repo": "%s",\n' "$REPO"
  printf '  "owner": "%s",\n' "$owner"
  printf '  "settings_exists": %s,\n' "$([ -f "$SETTINGS" ] && echo true || echo false)"
  if [ -f "$SETTINGS" ]; then
    printf '  "current": { "issues": "%s", "owner": "%s", "number": "%s", "field": "%s" },\n' \
      "$(fm "$SETTINGS" github_issues)" "$(fm "$SETTINGS" github_project_owner)" \
      "$(fm "$SETTINGS" github_project_number)" "$(fm "$SETTINGS" board_field)"
  fi
  printf '  "projects": '
  gh project list --owner "$owner" --limit 50 --format json --jq \
    '[.projects[] | {number, title, id, closed}]' 2>/dev/null || echo '[]'
  echo "}"
}

# ---------------------------------------------------------------------------
# Subcommand: init
# ---------------------------------------------------------------------------

# ensure_options — make the board carry every preset column, preserving the
# colour and description of options that already exist. Only ever called with
# --extend or on a project this run just created.
#
# updateProjectV2Field replaces the whole option set, so the mutation must send
# the UNION: every existing option first (unchanged), then the missing preset
# ones. Sending only the new ones would delete the user's columns.
ensure_options() {
  local existing missing r name opts color desc
  existing=$(gh api graphql -f query='
    query($id: ID!) { node(id: $id) { ... on ProjectV2SingleSelectField {
      options { name color description } } } }' -F id="$FIELD_ID" \
    --jq '.data.node.options[] | [.name, .color, .description] | @tsv' 2>/dev/null)

  opts=""
  while IFS="$(printf '\t')" read -r name color desc; do
    [ -n "$name" ] || continue
    opts="$opts{name: \"$(jqesc "$name")\", color: ${color:-GRAY}, description: \"$(jqesc "${desc:-}")\"}, "
  done <<EOF
$existing
EOF

  missing=0
  for r in $ROLES; do
    name=$(preset_name "$r")
    color=$(preset_color "$r")
    printf '%s\n' "$existing" | cut -f1 | tr '[:upper:]' '[:lower:]' | grep -qxF "$(lc "$name")" && continue
    opts="$opts{name: \"$(jqesc "$name")\", color: $color, description: \"\"}, "
    missing=$((missing+1))
    echo "  column   + $name"
  done

  [ "$missing" -eq 0 ] && { echo "  columns  already complete"; return 0; }
  [ "$DRY" -eq 1 ] && return 0

  opts="${opts%, }"
  gh api graphql -f query="
    mutation { updateProjectV2Field(input: {fieldId: \"$FIELD_ID\", singleSelectOptions: [$opts]}) {
      projectV2Field { ... on ProjectV2SingleSelectField { id } } } }" >/dev/null 2>&1 \
    || { fail "could not add the missing columns — map the existing ones instead"; return 1; }
  pace
  return 0
}

# reorder_options — rewrite the option ORDER to the preset: every role column in
# ROLES order first, then any column no role claimed, keeping its existing position.
# Colours and descriptions are carried over untouched.
#
# updateProjectV2Field replaces the whole option set, so if GitHub re-mints option
# ids the cards lose their column. That is why the caller always runs a full sync
# straight afterwards — it re-places every card from frontmatter, which is the
# source of truth anyway.
reorder_options() {
  local existing name color desc opts="" r mapped
  existing=$(gh api graphql -f query='
    query($id: ID!) { node(id: $id) { ... on ProjectV2SingleSelectField {
      options { name color description } } } }' -F id="$FIELD_ID" \
    --jq '.data.node.options[] | [.name, .color, .description] | @tsv' 2>/dev/null)
  [ -n "$existing" ] || { warn "could not read the board columns — order left as is"; return 1; }

  : > "$WORK/ordered"
  for r in $ROLES; do
    mapped=$(rget "ROLE_$r")
    [ -n "$mapped" ] && printf '%s\n' "$mapped" >> "$WORK/ordered"
  done
  while IFS="$(printf '\t')" read -r name color desc; do
    [ -n "$name" ] || continue
    grep -qxF "$name" "$WORK/ordered" || printf '%s\n' "$name" >> "$WORK/ordered"
  done <<EOF
$existing
EOF

  echo "  order    $(tr '\n' '|' < "$WORK/ordered" | sed 's/|$//; s/|/ · /g')"

  while IFS= read -r name; do
    [ -n "$name" ] || continue
    color=$(printf '%s\n' "$existing" | awk -F'\t' -v n="$name" '$1==n{print $2; exit}')
    desc=$(printf '%s\n' "$existing" | awk -F'\t' -v n="$name" '$1==n{print $3; exit}')
    opts="$opts{name: \"$(jqesc "$name")\", color: ${color:-GRAY}, description: \"$(jqesc "${desc:-}")\"}, "
  done < "$WORK/ordered"

  [ "$DRY" -eq 1 ] && return 0
  opts="${opts%, }"
  gh api graphql -f query="
    mutation { updateProjectV2Field(input: {fieldId: \"$FIELD_ID\", singleSelectOptions: [$opts]}) {
      projectV2Field { ... on ProjectV2SingleSelectField { id } } } }" >/dev/null 2>&1 \
    || { fail "could not reorder the columns — the board keeps its current order"; return 1; }
  pace
  return 0
}

preset_name() {
  case "$1" in
    blocked) echo "Blocked" ;; todo) echo "Todo" ;; in_progress) echo "In Progress" ;;
    ready_to_ship) echo "Ready to Ship" ;; in_review) echo "In Review" ;;
    bug) echo "Bugs" ;; done) echo "Done" ;;
  esac
}
preset_color() {
  case "$1" in
    blocked) echo GRAY ;; todo) echo BLUE ;; in_progress) echo YELLOW ;;
    ready_to_ship) echo ORANGE ;; in_review) echo PURPLE ;;
    bug) echo RED ;; done) echo GREEN ;;
  esac
}

cmd_init() {
  resolve_repo || exit 1
  OWNER="${OWNER_ARG:-${REPO%%/*}}"
  load_settings >/dev/null 2>&1 || true
  [ -n "$FIELD_NAME" ] || FIELD_NAME="Status"

  if [ -n "$CREATE_TITLE" ]; then
    echo "ck-project: creating project '$CREATE_TITLE' for $OWNER"
    if [ "$DRY" -eq 0 ]; then
      NUMBER=$(gh project create --owner "$OWNER" --title "$CREATE_TITLE" --format json --jq .number 2>/dev/null)
      [ -n "$NUMBER" ] || { echo "ck-project: project create failed (does the token carry the 'project' scope? run: gh auth refresh -s project)" >&2; exit 1; }
      pace
      gh project link "$NUMBER" --owner "$OWNER" --repo "$REPO" >/dev/null 2>&1 \
        || warn "could not link project $NUMBER to $REPO"
      pace
    else
      NUMBER="(new)"
    fi
    EXTEND=1
  elif [ -n "$PROJECT_ARG" ]; then
    NUMBER="$PROJECT_ARG"
  else
    echo "ck-project: init needs --project N or --create \"<title>\"" >&2; exit 1
  fi

  if [ "$DRY" -eq 1 ] && [ "$NUMBER" = "(new)" ]; then
    echo "  would create the project, link it to $REPO, and provision 7 columns"
    return 0
  fi

  PROJECT_ID=$(gh project view "$NUMBER" --owner "$OWNER" --format json --jq .id 2>/dev/null)
  [ -n "$PROJECT_ID" ] || { echo "ck-project: project $NUMBER not found for owner $OWNER" >&2; exit 1; }

  load_field || exit 1
  [ "$EXTEND" -eq 1 ] && { ensure_options; load_field || exit 1; }
  map_columns
  if [ "$REORDER" -eq 1 ]; then
    reorder_options && { load_field || exit 1; map_columns; }
  fi

  local r
  echo "ck-project: project #$NUMBER ($OWNER) · field '$FIELD_NAME'"
  local col
  for r in $ROLES; do
    col=$(rget "ROLE_$r")
    printf '  %-13s %s\n' "$r" "${col:-— no column on this board; transition skipped}"
  done

  [ "$DRY" -eq 1 ] && return 0
  write_settings
  echo "ck-project: wrote $SETTINGS"

  # A reorder may have re-minted the option ids, so every card is re-placed from
  # frontmatter before anyone looks at the board.
  if [ "$REORDER" -eq 1 ]; then
    echo "ck-project: re-placing every card after the reorder"
    cmd_sync
  fi
}

# ---------------------------------------------------------------------------
# Subcommand: sync
# ---------------------------------------------------------------------------

require_board() {
  load_settings || { echo "ck-project: no $SETTINGS — run /ck-code:config first" >&2; exit 1; }
  if [ "$ISSUES_ON" != "true" ]; then
    echo "ck-project: github_issues is not enabled in $SETTINGS — nothing to do"
    exit 0
  fi
  command -v gh >/dev/null 2>&1 || { echo "ck-project: gh not found on PATH" >&2; exit 1; }
  resolve_repo || exit 1
  [ -n "$OWNER" ] && [ -n "$NUMBER" ] || { echo "ck-project: $SETTINGS has no project configured — run /ck-code:config board" >&2; exit 1; }
  if [ -z "$PROJECT_ID" ]; then
    PROJECT_ID=$(gh project view "$NUMBER" --owner "$OWNER" --format json --jq .id 2>/dev/null)
    [ -n "$PROJECT_ID" ] || { echo "ck-project: project $NUMBER not reachable for $OWNER" >&2; exit 1; }
  fi
  load_field || exit 1
  reconcile_ids
}

# board_configured — 0 when _ck-code/tasks/SETTINGS.md turns issue tracking on AND names a
# project. Anything less is a project with no board, which sync serves without one.
board_configured() {
  load_settings >/dev/null 2>&1 || return 1
  [ "$ISSUES_ON" = "true" ] && [ -n "$OWNER" ] && [ -n "$NUMBER" ]
}

# reconcile_ids — settings hold names AND cached ids. Names win: re-derive every
# id from the live board, and rewrite the file when a cached id has gone stale.
reconcile_ids() {
  local r name id cached dirty=0
  for r in $ROLES; do
    name=$(fm "$SETTINGS" "board_$r")
    if [ -z "$name" ]; then eval "ROLE_$r=''"; eval "ROLEID_$r=''"; continue; fi
    id=$(opt_id "$name")
    cached=$(fm "$SETTINGS" "board_${r}_id")
    eval "ROLE_$r=\$name"
    eval "ROLEID_$r=\$id"
    [ "$id" != "$cached" ] && dirty=1
  done
  if [ "$dirty" -eq 1 ] && [ "$DRY" -eq 0 ]; then
    for r in $ROLES; do
      set_fm "$SETTINGS" "board_${r}_id" "$(rget "ROLEID_$r")"
    done
    set_fm "$SETTINGS" board_field_id "$FIELD_ID"
  fi
}

cmd_sync() {
  local board=0
  if board_configured; then
    if command -v gh >/dev/null 2>&1; then
      require_board
      board=1
    else
      warn "a board is configured but gh is not on PATH — cards are not moved"
    fi
  fi

  if [ "$board" -eq 1 ]; then
    echo "ck-project: syncing $([ -n "$PLAN" ] && echo "$PLAN" || echo 'every plan') → project #$NUMBER ($OWNER)$([ "$DRY" -eq 1 ] && echo ' · DRY RUN')"
  else
    echo "ck-project: reconciling delivery for $([ -n "$PLAN" ] && echo "$PLAN" || echo 'every plan')$([ "$DRY" -eq 1 ] && echo ' · DRY RUN')"
  fi

  # Delivery first: a card cannot be placed correctly until we know what GitHub did
  # with its PR. This is also the step that repairs a merge nobody told us about.
  reconcile_delivery
  regen_views

  if [ "$board" -eq 0 ]; then
    [ "$LANDED_LIKELY" -gt 0 ] && \
      echo "ck-project: $LANDED_LIKELY story(ies) look merged to $TRUNK_REF but git cannot prove it — run 'ck-project landed' to review them"
    echo "ck-project: no board configured — $DELIV_CHANGED delivery updated, cards skipped"
    return 0
  fi

  build_status_map
  load_items

  local dir ef enum eissue sf sissue role
  while IFS= read -r dir; do
    [ -n "$dir" ] || continue
    ef="$dir/EPIC.md"
    [ -f "$ef" ] || continue
    enum=$(fm "$ef" epic)
    eissue=$(fm "$ef" issue)
    [ -n "$eissue" ] && place "$eissue" "$(role_for_epic "$dir")" "epic $enum"

    while IFS= read -r sf; do
      [ -n "$sf" ] || continue
      sissue=$(fm "$sf" issue)
      [ -n "$sissue" ] || continue
      role=$(role_for_story "$sf")
      place "$sissue" "$role" "$(fm "$sf" id)"
    done < <(ck_story_files "$dir")
  done < <(epic_dirs)

  [ "$LANDED_LIKELY" -gt 0 ] && \
    echo "ck-project: $LANDED_LIKELY story(ies) look merged to $TRUNK_REF but git cannot prove it — run 'ck-project landed' to review them"
  echo "ck-project: $ADDED added, $CHANGED changed, $SKIPPED already correct, $DELIV_CHANGED delivery updated, $FAILURES failures"
  return "$(( FAILURES == 0 ? 0 : 1 ))"
}

# ---------------------------------------------------------------------------
# Subcommand: reconcile
# ---------------------------------------------------------------------------
#
# The one full pass, in the one order every caller uses (doctor --fix, config, ship):
# landed work and PR delivery, the views, the board when there is one, then the GitHub
# issues when issue tracking is on. Each step depends on the one before it: an issue is
# closed only once delivery says the work is on the trunk.

cmd_reconcile() {
  local rc=0
  cmd_sync || rc=1
  if [ -f "$SETTINGS" ] && [ "$(fm "$SETTINGS" github_issues)" = "true" ] && command -v gh >/dev/null 2>&1; then
    cmd_issues || rc=1
  fi
  return "$rc"
}

# ---------------------------------------------------------------------------
# Subcommand: landed
# ---------------------------------------------------------------------------
#
# The full two-tier scan, reported. `sync` already applies the certain tier on every run,
# so this exists for the half git cannot prove — work committed straight onto the trunk
# with no branch left behind — which a human confirms once and then applies.
#
# Pure git and frontmatter: no board, no network, no gh. It runs in a project that never
# enabled github_issues, because STORIES_INDEX.md renders `delivery:` either way.

cmd_landed() {
  load_settings >/dev/null 2>&1
  git rev-parse --git-dir >/dev/null 2>&1 || { echo "ck-project: not a git repository" >&2; exit 1; }
  [ -d _ck-code/tasks ] || { echo "ck-project: no _ck-code/tasks/ in this project" >&2; exit 1; }

  resolve_trunk_ref || {
    echo "ck-project: no '$TRUNK' branch in this clone — nothing to compare against" >&2
    exit 1
  }
  echo "ck-project: scanning $([ -n "$PLAN" ] && echo "$PLAN" || echo 'every plan') against $TRUNK_REF$([ "$DRY" -eq 1 ] && echo ' · DRY RUN')"

  detect_landed all

  if [ "$LANDED_N" -eq 0 ] && [ "$LANDED_LIKELY" -eq 0 ]; then
    echo "ck-project: nothing landed unrecorded — every finished story is already delivered or still in flight"
    return 0
  fi
  [ "$DELIV_CHANGED" -gt 0 ] && [ "$DRY" -eq 0 ] && regen_views
  echo "ck-project: $LANDED_N marked direct$([ "$DRY" -eq 1 ] && echo ' (dry run)'), $LANDED_LIKELY unproven"
  [ "$LANDED_LIKELY" -gt 0 ] && \
    echo "ck-project: re-run with --include-likely to apply the unproven ones"
  [ "$DELIV_CHANGED" -gt 0 ] && [ "$DRY" -eq 0 ] && \
    echo "ck-project: run 'ck-project sync' to move the cards"
  return 0
}

# ---------------------------------------------------------------------------
# Subcommand: backfill
# ---------------------------------------------------------------------------
#
# Work finished before 6.4 has no `pr:`, so it would sit in Ready to Ship forever.
# GitHub still knows which PR closed each linked issue — `ship` always writes a
# `Closes #<issue>` footer — so the pointer is recoverable rather than lost.

cmd_backfill() {
  require_repo
  local dir f issue prnum found=0 miss=0

  echo "ck-project: backfilling pr: from closed issues$([ "$DRY" -eq 1 ] && echo ' · DRY RUN')"

  while IFS= read -r f; do
    [ -f "$f" ] || continue
    dir=$(dirname "$f"); [ "$(basename "$dir")" = "stories" ] && dir=$(dirname "$dir")
    [ -n "$(fm "$f" pr)" ] && continue          # never overwrite a known pointer
    # Only finished work can have been delivered by a PR. Asking GitHub about a `todo`
    # story costs a network round-trip to learn nothing, and a plan is mostly todo.
    case "$f" in
      */EPIC.md) [ "$(role_for_epic "$dir")" = "todo" ] && continue ;;
      *) case "$(fm "$f" status)" in todo|in-progress|skip) continue ;; esac ;;
    esac
    issue=$(fm "$f" issue)
    [ -n "$issue" ] || continue
    # The newest linking PR wins: a story reopened for a fix has more than one.
    prnum=$(gh issue view "$issue" --repo "$REPO" \
              --json closedByPullRequestsReferences \
              --jq '[.closedByPullRequestsReferences[]?.number] | max // empty' 2>/dev/null)
    if [ -z "$prnum" ]; then
      miss=$((miss+1))
      echo "  skip     issue #$issue — no linking PR found  ($f)"
      continue
    fi
    found=$((found+1))
    echo "  pr       issue #$issue ← PR #$prnum  ($f)"
    [ "$DRY" -eq 1 ] || set_fm "$f" pr "$prnum"
  done < <(epic_dirs | while IFS= read -r d; do printf '%s\n' "$d/EPIC.md"; ck_story_files "$d"; done)

  if [ "$found" -eq 0 ] && [ "$miss" -eq 0 ]; then
    echo "ck-project: nothing to backfill — every entry already carries a pr: or has no issue:"
    return 0
  fi

  # Having recovered the anchors, answer the delivery question straight away; the
  # caller then only needs a sync to place the cards.
  [ "$DRY" -eq 1 ] || { reconcile_delivery; regen_views; }
  echo "ck-project: $found recovered, $miss without a linking PR, $DELIV_CHANGED delivery updated"
  echo "ck-project: run 'ck-project sync' to place the cards"
  return 0
}

# ---------------------------------------------------------------------------
# Subcommand: closes
# ---------------------------------------------------------------------------
#
# GitHub closes an issue on merge only when the PR body names it with a closing
# keyword. Leaving that footer to be composed by hand is why a promotion PR closed
# every issue one time, all but the epic issue the next, and none the time after —
# the set is derived from frontmatter, so derive it.
#
# Scope follows the argument, which mirrors what the PR actually delivers:
#   a story file  → that story's issue
#   an epic dir   → the epic issue + every non-skip story issue under it
#   a plan dir    → the plan issue + every epic and story of the plan, when the plan's
#                   OVERVIEW.md says `integration: plan` (only then does one PR carry it)
#
# Reads frontmatter only: no gh, no network, safe to run before a repo has issues.

emit_closes() { # emit_closes FILE LABEL → print one footer line, count it
  local n; n=$(fm "$1" issue)
  [ -n "$n" ] || { CLOSES_MISS=$((CLOSES_MISS+1)); warn "$2 has no issue: — it will not close on merge ($1)"; return 0; }
  case "$n" in
    *[!0-9]*) CLOSES_MISS=$((CLOSES_MISS+1)); warn "$2 has a non-numeric issue: '$n' — skipped ($1)"; return 0 ;;
  esac
  echo "Closes #$n"
  CLOSES_N=$((CLOSES_N+1))
}

closes_epic() { # closes_epic EPICDIR — the epic issue, then its stories in id order
  local dir="$1" sf
  [ -f "$dir/EPIC.md" ] && emit_closes "$dir/EPIC.md" "epic $(fm "$dir/EPIC.md" epic)"
  while IFS= read -r sf; do
    [ -n "$sf" ] || continue
    [ "$(fm "$sf" status)" = "skip" ] && continue
    emit_closes "$sf" "story $(fm "$sf" id)"
  done < <(ck_story_files "$dir")
}

# closes_scope TARGET — the Closes lines for a story file, an epic dir or a plan dir.
# Returns 2 when TARGET is none of those.
closes_scope() {
  local target="$1" dir ov
  case "$target" in */EPIC.md) target="${target%/EPIC.md}" ;; esac
  if [ -f "$target" ]; then
    emit_closes "$target" "story $(fm "$target" id)"
  elif [ -d "$target/stories" ] || [ -f "$target/EPIC.md" ]; then
    closes_epic "$target"
  elif [ -d "$target/epics" ]; then
    ov=$(ck_plan_overview "$target" || true)
    if [ -z "$ov" ] || [ "$(fm "$ov" integration)" != "plan" ]; then
      warn "$target is not at integration: plan — a plan PR closes nothing"
      return 0
    fi
    emit_closes "$ov" "plan $(basename "$target")"
    while IFS= read -r dir; do
      [ -n "$dir" ] && closes_epic "$dir"
    done < <(ck_epic_dirs "$target")
  else
    return 2
  fi
}

CLOSES_N=0
CLOSES_MISS=0

cmd_closes() {
  [ -n "$PLAN" ] || { echo "ck-project: closes needs a story file, an epic directory, or a plan directory" >&2; exit 1; }
  closes_scope "$PLAN"
  if [ $? -eq 2 ]; then
    echo "ck-project: '$PLAN' is not a story file, an epic directory, or a plan directory" >&2
    exit 1
  fi
  # Nothing on stdout is a valid answer (an unpublished plan), and the caller must be
  # able to tell it apart from a failure — so it is stderr plus exit 0, never an error.
  [ "$CLOSES_N" -eq 0 ] && warn "no linked issues — the PR body gets no Closes footer"
  return 0
}

# ---------------------------------------------------------------------------
# Subcommand: issues
# ---------------------------------------------------------------------------
#
# The GitHub side of reconciliation. `sync` answers "where does this card belong";
# this answers "does GitHub still show work that the plan says is delivered".
#
# It exists because closing keywords are best-effort: a squash merge rewrites commit
# messages, a PR opened by hand never had a footer, and a keyword only fires when the
# PR merges into the default branch. Any of those leaves a merged story with an issue
# still open, which nothing else in ck-code ever repairs.
#
# Frontmatter is the authority in one direction only: a story that is `done` AND
# `delivery: merged` may close its issue. Nothing here ever re-opens one, and nothing
# here writes frontmatter — GitHub is the follower in this subcommand.

ISS_CLOSED=0
ISS_TICKED=0
ISS_FOOTER=0
ISS_MISS=0

require_repo() {
  load_settings
  if [ -f "$SETTINGS" ] && [ "$ISSUES_ON" != "true" ]; then
    echo "ck-project: github_issues is not enabled in $SETTINGS — nothing to do"
    exit 0
  fi
  resolve_repo || exit 1
}

# load_issues — ONE batched call for the whole run: number → state.
load_issues() {
  gh issue list --repo "$REPO" --state all --limit 500 --json number,state --jq \
    '.[] | [(.number|tostring), .state] | @tsv' 2>/dev/null \
    | while IFS="$(printf '\t')" read -r n st; do
        [ -n "$n" ] || continue
        printf '%s' "$st" > "$WORK/issue/$n"
      done
}

# issue_state N — guarantee the cache holds N; the batch is an optimisation, not a
# correctness limit (a long-lived repo can push a plan's issues past the newest 500).
issue_state() {
  [ -f "$WORK/issue/$1" ] && { cat "$WORK/issue/$1"; return 0; }
  local s
  s=$(gh issue view "$1" --repo "$REPO" --json state -q .state 2>/dev/null)
  [ -n "$s" ] || return 1
  printf '%s' "$s" > "$WORK/issue/$1"
  printf '%s' "$s"
}

delivered() { # delivered FILE → 0 when the work is done AND on the trunk
  [ "$(fm "$1" status)" = "done" ] || return 1
  case "$(fm "$1" delivery)" in merged|direct) return 0 ;; esac
  return 1
}

close_issue() { # close_issue NUM LABEL REASON
  local n="$1" label="$2" why="$3" st
  st=$(issue_state "$n") || { warn "issue #$n ($label) not found on $REPO"; return 0; }
  [ "$st" = "CLOSED" ] && return 0
  echo "  close    #$n  $label — $why"
  ISS_CLOSED=$((ISS_CLOSED+1))
  [ "$DRY" -eq 1 ] && return 0
  gh issue close "$n" --repo "$REPO" --comment "$why" >/dev/null 2>&1 || fail "could not close #$n"
  pace
}

# tick_epic EPICDIR NUM — flip the checklist item of every delivered story to [x].
# Items are matched by `#<story issue>` when the story has one, else by the bracketed
# padded id `[EE-SS]` — the same tokens `ship` writes, and `[02-01]` never collides
# with `[02-10]`.
tick_issue() { # tick_issue NUM LABEL STORYFILE… — tick every delivered story's item
  local n="$1" label="$2" sf tok body cnt tf bf
  shift 2
  tf="$WORK/tokens"; bf="$WORK/body"
  : > "$tf"
  for sf in "$@"; do
    delivered "$sf" || continue
    tok=$(fm "$sf" issue)
    if [ -n "$tok" ]; then tok="#$tok"; else tok="[$(fm "$sf" id)]"; fi
    printf '%s\n' "$tok" >> "$tf"
    # A plan body lists stories by `[EE-SS]` even once they have issues.
    [ "${tok#\#}" != "$tok" ] && printf '[%s]\n' "$(fm "$sf" id)" >> "$tf"
  done
  [ -s "$tf" ] || return 0
  body=$(gh issue view "$n" --repo "$REPO" --json body -q .body 2>/dev/null)
  [ -n "$body" ] || return 0
  # A body carries TWO kinds of unchecked box: the story links this owns, and the
  # issue's own acceptance criteria, which it must never touch. Matching on the story
  # token is what separates them. `#13` is anchored against a following digit so it
  # cannot tick `#130`; `[EE-SS]` needs no anchor — the brackets already delimit it.
  cnt=$(printf '%s\n' "$body" | awk -v tf="$tf" -v out="$bf" '
    BEGIN { while ((getline t < tf) > 0) if (t != "") toks[++nt] = t }
    {
      if ($0 ~ /^[ \t]*[-*][ \t]*\[[ ]\]/) {
        for (i = 1; i <= nt; i++) {
          t = toks[i]
          if (substr(t, 1, 1) == "#") { if (!match($0, t "([^0-9]|$)")) continue }
          else if (index($0, t) == 0) continue
          sub(/\[[ ]\]/, "[x]"); n++; break
        }
      }
      print > out
    }
    END { print n+0 }
  ')
  [ "${cnt:-0}" -gt 0 ] || return 0
  echo "  tick     #$n  $label — $cnt item(s) now checked"
  ISS_TICKED=$((ISS_TICKED + cnt))
  [ "$DRY" -eq 1 ] && return 0
  gh issue edit "$n" --repo "$REPO" --body-file "$bf" >/dev/null 2>&1 || fail "could not edit $label issue #$n"
  pace
}

# repair_footer PRNUM SCOPE LABEL — add any Closes line an OPEN PR body is missing.
# A body is never rewritten, only appended to: a footer that is already there in any
# closing form (`closes #17`, `Fixes #17`) is left exactly as the author wrote it.
repair_footer() {
  local n="$1" scope="$2" label="$3" want body missing line num bf
  [ -f "$WORK/prseen/$n" ] && return 0
  : > "$WORK/prseen/$n"
  pr_lookup "$n" || return 0
  [ "$(pr_state "$n")" = "OPEN" ] || return 0

  want=$(closes_scope "$scope" 2>/dev/null)
  [ -n "$want" ] || return 0

  body=$(gh pr view "$n" --repo "$REPO" --json body -q .body 2>/dev/null) || return 0
  bf="$WORK/prbody"
  printf '%s\n' "$body" > "$bf"
  missing=""
  for line in $(printf '%s' "$want" | awk '{print $2}'); do
    num=${line#\#}
    grep -Eiq "(clos(e|es|ed)|fix(|es|ed)|resolv(e|es|ed))[[:space:],:]*#$num([^0-9]|\$)" "$bf" && continue
    missing="$missing${missing:+ }#$num"
  done
  [ -n "$missing" ] || return 0

  echo "  footer   PR #$n  $label — adding Closes $missing"
  ISS_FOOTER=$((ISS_FOOTER+1))
  [ "$DRY" -eq 1 ] && return 0
  { echo; for line in $missing; do echo "Closes $line"; done; } >> "$bf"
  gh pr edit "$n" --repo "$REPO" --body-file "$bf" >/dev/null 2>&1 || fail "could not edit PR #$n"
  pace
}

cmd_issues() {
  require_repo
  echo "ck-project: reconciling GitHub issues for $([ -n "$PLAN" ] && echo "$PLAN" || echo 'every plan') on $REPO$([ "$DRY" -eq 1 ] && echo ' · DRY RUN')"
  resolve_trunk
  load_issues
  load_prs

  local plan ov pissue ppr pall dir ef enum eissue epr sf sissue spr stories
  while IFS= read -r plan; do
    [ -n "$plan" ] || continue
    ov=$(ck_plan_overview "$plan" || true)
    pissue=""; ppr=""
    [ -n "$ov" ] && { pissue=$(fm "$ov" issue); ppr=$(fm "$ov" pr); }
    pall=1

    while IFS= read -r dir; do
      [ -n "$dir" ] || continue
      ef="$dir/EPIC.md"
      [ -f "$ef" ] || continue
      enum=$(fm "$ef" epic); eissue=$(fm "$ef" issue); epr=$(fm "$ef" pr)

      stories=$(ck_story_files "$dir")
      while IFS= read -r sf; do
        [ -n "$sf" ] || continue
        [ "$(fm "$sf" status)" = "skip" ] && continue
        sissue=$(fm "$sf" issue)
        spr=$(fm "$sf" pr)
        if [ -z "$sissue" ]; then
          ISS_MISS=$((ISS_MISS+1))
          echo "  no issue story $(fm "$sf" id) — publish the plan to give it one  ($sf)"
        elif delivered "$sf"; then
          # A direct landing has no PR to name — say where it went instead, so the close
          # comment never reads "Delivered in PR #" with nothing after it.
          if [ -n "${spr:-${epr:-$ppr}}" ]; then
            close_issue "$sissue" "story $(fm "$sf" id)" "Delivered in PR #${spr:-${epr:-$ppr}}."
          else
            close_issue "$sissue" "story $(fm "$sf" id)" "Delivered directly on $TRUNK."
          fi
        fi
        [ -n "$spr" ] && [ "$spr" != "${epr:-$ppr}" ] && repair_footer "$spr" "$sf" "story $(fm "$sf" id)"
      done <<<"$stories"

      [ -n "$epr" ] && repair_footer "$epr" "$dir" "epic $enum"
      [ "$(role_for_epic "$dir")" = "done" ] || pall=0

      if [ -z "$eissue" ]; then
        ISS_MISS=$((ISS_MISS+1))
        echo "  no issue epic $enum — publish the plan to give it one  ($ef)"
        continue
      fi
      # Tick before closing: a closed issue still accepts an edit, but a reader seeing the
      # close notification should already find every box checked.
      # shellcheck disable=SC2046  # one story path per line; generated slugs carry no spaces
      tick_issue "$eissue" "epic $enum" $(printf '%s\n' "$stories")
      [ "$(role_for_epic "$dir")" = "done" ] && \
        close_issue "$eissue" "epic $enum" "Every story in this epic is delivered."
    done < <(ck_epic_dirs "$plan")

    [ -n "$ppr" ] && repair_footer "$ppr" "$plan" "plan $(basename "$plan")"
    if [ -n "$pissue" ]; then
      # shellcheck disable=SC2046
      tick_issue "$pissue" "plan $(basename "$plan")" $(ck_story_files "$plan")
      [ "$pall" -eq 1 ] && close_issue "$pissue" "plan $(basename "$plan")" "Every epic in this plan is delivered."
    fi
  done < <(scoped_plans)

  echo "ck-project: $ISS_CLOSED closed, $ISS_TICKED checklist item(s) ticked, $ISS_FOOTER PR footer(s) repaired, $ISS_MISS without an issue, $FAILURES failures"
  return "$(( FAILURES == 0 ? 0 : 1 ))"
}

# ---------------------------------------------------------------------------
# Subcommand: show
# ---------------------------------------------------------------------------

cmd_show() {
  [ -f "$SETTINGS" ] || { echo "ck-project: no $SETTINGS in this project"; exit 1; }
  local r
  echo "ck-project: $SETTINGS"
  printf '  %-22s %s\n' "github_issues" "$(fm "$SETTINGS" github_issues)"
  printf '  %-22s %s\n' "repo" "$(fm "$SETTINGS" github_repo)"
  printf '  %-22s %s (#%s)\n' "project" "$(fm "$SETTINGS" github_project_owner)" "$(fm "$SETTINGS" github_project_number)"
  printf '  %-22s %s\n' "board field" "$(fm "$SETTINGS" board_field)"
  printf '  %-22s %s\n' "trunk_branch" "$(fm "$SETTINGS" trunk_branch)"
  for r in $ROLES; do
    printf '  %-22s %s\n' "$r" "$(fm "$SETTINGS" "board_$r")"
  done
}

# ---------------------------------------------------------------------------

case "$CMD" in
  discover) cmd_discover ;;
  init)     cmd_init ;;
  sync)     cmd_sync ;;
  reconcile) cmd_reconcile ;;
  landed)   cmd_landed ;;
  backfill) cmd_backfill ;;
  closes)   cmd_closes ;;
  issues)   cmd_issues ;;
  show)     cmd_show ;;
  -h|--help|help) usage 0 ;;
  *) echo "ck-project: unknown command '$CMD'" >&2; usage 1 ;;
esac
