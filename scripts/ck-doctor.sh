#!/usr/bin/env bash
# ck-doctor.sh — read-only health report for a ck-code project.
#
# Answers "what is broken in THIS project?" — the counterpart to the marketplace's
# plugin-doctor.sh, which answers "what is broken in the plugin?". Writes nothing:
# every check is a read, and the index-drift check works on a throwaway copy.
#
# Usage:
#   ck-doctor.sh                # check every plan under _ck-code/tasks/
#   ck-doctor.sh _ck-code/tasks/<slug>   # check one plan (other checks still run)
#   ck-doctor.sh --quiet        # print only WARN/ERROR lines
#
# Exit status: 0 clean or warnings only, 1 if any ERROR was found.

set -uo pipefail

QUIET=0
ONLY_PLAN=""
for a in "$@"; do
  case "$a" in
    --quiet|-q) QUIET=1 ;;
    -*) echo "ck-doctor: unknown flag $a" >&2; exit 2 ;;
    *) ONLY_PLAN="${a%/}" ;;
  esac
done

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
# shellcheck source=scripts/lib/ck-common.sh
. "$SCRIPT_DIR/lib/ck-common.sh"
# shellcheck source=scripts/lib/ck-stack.sh
. "$SCRIPT_DIR/lib/ck-stack.sh"

# Run from the repo root so every relative path below resolves the same way.
ck_root || true
ERRORS=0
WARNS=0

# python3 backs the story-frontmatter checks. Without this guard an absent python3
# yields empty output, which the checks below would read as a PASS for a check that
# never ran — degrade to an explicit WARN per check instead.
HAVE_PY=1
command -v python3 >/dev/null 2>&1 || HAVE_PY=0

# Used only when version-gate.md is unreadable (a copied-out script); plugin-doctor's
# layout-const check keeps this in lockstep with the gate.
FALLBACK_LAYOUT="v8"
TMP="$(mktemp -d)" || { echo "ck-doctor: ERROR — cannot create a temp folder in ${TMPDIR:-/tmp}; nothing was checked" >&2; exit 1; }
trap 'rm -rf "$TMP"' EXIT

row() {
  local label="$1" detail="$2" status="$3" line n
  case "$status" in
    ERROR) ERRORS=$((ERRORS+1)) ;;
    WARN)  WARNS=$((WARNS+1)) ;;
    OK)    [ "$QUIET" -eq 1 ] && return 0 ;;
  esac
  line=$(printf '  %-14s %s ' "$label" "$detail")
  printf '%s' "$line"
  n=$(( 64 - ${#line} )); [ "$n" -lt 3 ] && n=3
  printf '%*s' "$n" '' | tr ' ' '.'
  printf ' %s\n' "$status"
}
note() { printf '                   → %s\n' "$1"; }

plans() {
  # ONLY_PLAN (a validated _ck-code/tasks/<slug> directory — see the "run" section at the
  # bottom) restricts every plan-scoped check to that one plan instead of every
  # plan under _ck-code/tasks/.
  if [ -n "$ONLY_PLAN" ]; then
    printf '%s\n' "$ONLY_PLAN"
    return 0
  fi
  ck_plans
}

# story_glob / epic_glob — the find/glob pattern story- and epic-level checks scan.
# Scoped to ONLY_PLAN when set so `ck-doctor _ck-code/tasks/<slug>` never reports another
# plan's problems. Cross-plan invariants (duplicate epic/story ids, blocked_by ids
# that may legitimately live in another plan per data-model.md) intentionally keep
# scanning every plan regardless — see check_ids/check_deps.
story_glob() { [ -n "$ONLY_PLAN" ] && printf '%s' "$ONLY_PLAN/epics/*/stories/*.md" || printf '%s' "_ck-code/tasks/*/epics/*/stories/*.md"; }

# fmv FILE KEY — read one frontmatter scalar. Shared by check_settings and
# check_board; must stay at file scope because check_settings returns early
# when _ck-code/tasks/SETTINGS.md is absent, before any nested definition would run.
# Unquotes like the fm() helper in ck-index/ck-project/ck-story/ck-view — without
# it a quoted `board: "123"` value in SETTINGS.md compares false against an
# unquoted expectation and false-WARNs.
fmv() { ck_fm "$1" "$2"; }

# ---- 1. layout stamp ---------------------------------------------------------
check_layout() {
  # The expected layout major is read from the plugin's own version-gate.md so this
  # script can never drift from it; the literal fallback only covers a copied-out
  # script run away from the plugin tree. tests/smoke.sh keeps the three in lockstep.
  local want got req run
  want=$(awk '/^LAYOUT[ \t]*=/{print $NF; exit}' "$SCRIPT_DIR/../references/version-gate.md" 2>/dev/null)
  [ -n "$want" ] || want="$FALLBACK_LAYOUT"
  got=$(ck_stamp layout)
  req=$(ck_stamp requires)
  run=$(ck_plugin_version)
  if [ -z "$got" ]; then
    row layout "_ck-code/tasks/VERSION.md missing" ERROR
    note "run /ck-code:migrate — every change-producing skill blocks until it is stamped"
  elif [ "${got#v}" -gt "${want#v}" ] 2>/dev/null; then
    row layout "stamped $got, newer than this ck-code ($want)" ERROR
    note "update the plugin: /plugin update ck-code@ck-marketplace — never migrate a newer layout"
  elif [ "$got" != "$want" ]; then
    row layout "stamped $got, expected $want" ERROR
    note "run /ck-code:migrate to upgrade this project to $want"
  elif [ -n "$req" ] && [ -n "$run" ] && ck_version_lt "$run" "$req"; then
    row layout "$got, requires ck-code >= $req, running $run" ERROR
    note "update the plugin: /plugin update ck-code@ck-marketplace"
  else
    row layout "$got${req:+ (requires >= $req)}" OK
  fi

  if ls .claude/skills/experts/*/SKILL.md .claude/skills/guides/*/SKILL.md >/dev/null 2>&1; then
    row "team layout" "nested experts//guides/ folders" ERROR
    note "nested skills are never registered by Claude Code — /ck-code:migrate flattens them"
  fi
}

# ---- 2. story frontmatter ----------------------------------------------------
check_stories() {
  local out total
  [ "$HAVE_PY" -eq 1 ] || { row stories "python3 missing — check skipped" WARN; return 0; }
  cat > "$TMP/stories.py" <<'PY'
import glob, re, sys
STATUS = {'todo','in-progress','done','skip','bug'}
SIZE = {'S','M'}
# The second axis. Empty is the pre-6.4 default and always legal, so the key itself
# is never required — only its value, and only when one is present. `direct` is the one
# value with no `pr:` behind it: work merged to the trunk without ever opening a PR.
DELIVERY = {'', 'pr', 'merged', 'direct'}
bad, total = [], 0
STORY_GLOB = sys.argv[1] if len(sys.argv) > 1 else '_ck-code/tasks/*/epics/*/stories/*.md'
for f in sorted(glob.glob(STORY_GLOB)):
    total += 1
    t = open(f, encoding='utf-8', errors='replace').read()
    m = re.match(r'---\n(.*?)\n---\n', t, re.S)
    if not m:
        bad.append(f"{f}: no frontmatter fence — invisible in every index"); continue
    fm = {}
    for line in m.group(1).split('\n'):
        km = re.match(r'^([A-Za-z][\w-]*):\s*(.*)$', line)
        if km:
            fm[km.group(1)] = km.group(2).strip().strip('"\'')
    for k in ('id','title','epic','status','size'):
        if not fm.get(k):
            bad.append(f"{f}: missing `{k}` — story is skipped by the generator")
    st, sz = fm.get('status'), fm.get('size')
    if st and st not in STATUS:
        bad.append(f"{f}: status `{st}` is not one of {'|'.join(sorted(STATUS))}")
    if sz and sz not in SIZE:
        bad.append(f"{f}: size `{sz}` is not S or M")
    dv, pr = fm.get('delivery', ''), fm.get('pr', '')
    if dv not in DELIVERY:
        bad.append(f"{f}: delivery `{dv}` is not one of pr|merged|direct (or empty)")
    if dv in ('pr','merged') and not pr:
        bad.append(f"{f}: delivery `{dv}` with no `pr:` — nothing anchors it, so sync can never re-check it")
    if dv == 'direct' and pr:
        bad.append(f"{f}: delivery `direct` with `pr: {pr}` — a PR exists, so this is `pr` or `merged`; sync decides which")
    if pr and not pr.isdigit():
        bad.append(f"{f}: pr `{pr}` is not a number")
    if dv in ('merged','direct') and fm.get('status') == 'todo':
        bad.append(f"{f}: delivery `{dv}` with status `todo` — delivered work is not todo")
    if fm.get('status') == 'bug' and '## Bug Report' not in t:
        bad.append(f"{f}: status `bug` with no `## Bug Report` — build will stop; re-run /ck-code:fix")
    # Duplicate ids are reported by check_ids, not here: the stories are well-formed,
    # it is the numbering that collided, and that has its own fix (/ck-code:migrate).
print(total)
print('\n'.join(bad))
PY
  out=$(python3 "$TMP/stories.py" "$(story_glob)")
  total=$(printf '%s' "$out" | head -1)
  local rest; rest=$(printf '%s' "$out" | tail -n +2 | sed '/^$/d')
  if [ "${total:-0}" -eq 0 ]; then row stories "no story files found" WARN; return; fi
  if [ -n "$rest" ]; then
    row stories "$(printf '%s\n' "$rest" | awk 'END{print NR}') of $total malformed" ERROR
    printf '%s\n' "$rest" | sed 's/^/                   ✗ /'
  else
    row stories "$total parsed" OK
  fi
}

# ---- 3. index drift ----------------------------------------------------------
# Regenerate into a throwaway copy and diff. Exact, and it never touches the project.
check_indexes() {
  local tracked stale="" n=0 p
  [ -d _ck-code/tasks ] || { row views "no _ck-code/tasks/ to check" WARN; return; }
  # v8 keeps the views out of git. A committed one is a v6 leftover: every state change
  # would dirty the tree again, and parallel worktrees would conflict on it at merge.
  tracked=$(git ls-files -- '_ck-code/tasks/STORIES_INDEX.md' '_ck-code/tasks/*/STORIES_INDEX.md' \
              _ck-code/tasks/EPICS_INDEX.md _ck-code/tasks/FEATURE_INDEX.md 2>/dev/null)
  if [ -n "$tracked" ]; then
    row views "committed to git" ERROR
    printf '%s\n' "$tracked" | sed 's/^/                   ✗ tracked /'
    note "run /ck-code:migrate — v8 regenerates the views and never commits them"
  fi
  if [ ! -f _ck-code/tasks/.gitignore ] || ! grep -qx 'STORIES_INDEX.md' _ck-code/tasks/.gitignore 2>/dev/null; then
    row views "_ck-code/tasks/.gitignore does not exclude the views" WARN
    note "run ck-index — it writes _ck-code/tasks/.gitignore when the file is missing"
  fi
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    n=$((n+1))
    ck_view_fresh "$p" || stale="$stale$p/STORIES_INDEX.md"$'\n'
  done < <(plans)
  [ -f _ck-code/tasks/EPICS_INDEX.md ] || stale="${stale}_ck-code/tasks/EPICS_INDEX.md"$'\n'
  if [ -n "$stale" ]; then
    row views "stale or missing" WARN
    printf '%s' "$stale" | sed '/^$/d;s/^/                   ✗ /'
    note "harmless — every reader regenerates them; ck-index refreshes them now"
  else
    row views "$n plan(s) current" OK
  fi
}

# ---- 3b. id uniqueness -------------------------------------------------------
# v6 requires epic numbers — and therefore story ids — to be unique across EVERY plan.
# This must run BEFORE check_deps: that check keys its graph on the bare `EE-SS` id, so a
# colliding project would otherwise surface as phantom missing-blocker or cycle errors
# instead of the real cause.
check_ids() {
  local dupes orphans sdupes spaced
  dupes=$(find _ck-code/tasks -mindepth 3 -maxdepth 3 -type d -path '_ck-code/tasks/*/epics/*' 2>/dev/null \
          | sed 's|.*/epics/||;s|_.*||' | grep -v '^$' | sort | uniq -d)

  if [ -n "$dupes" ]; then
    row "epic ids" "$(printf '%s\n' "$dupes" | awk 'END{print NR}') number(s) used by more than one plan" ERROR
    printf '%s\n' "$dupes" | while IFS= read -r n; do
      [ -n "$n" ] || continue
      printf '                   ✗ epic %s: %s\n' "$n" \
        "$(find _ck-code/tasks -mindepth 3 -maxdepth 3 -type d -path "_ck-code/tasks/*/epics/${n}_*" 2>/dev/null \
           | sed 's|^_ck-code/tasks/||;s|/epics/.*||' | sort -u | tr '\n' ' ')"
    done
    note "epic numbers must be unique project-wide — /ck-code:migrate renumbers (Phase R)"
  else
    row "epic ids" "unique across all plans" OK
  fi

  # Story ids inherit epic uniqueness, but check directly: a collision here is what
  # actually breaks build EE-SS, blocked_by, and the story/<EE>-<SS>-* branch name.
  cat > "$TMP/ids.py" <<'PY'
import glob, re
ids = {}
for f in sorted(glob.glob('_ck-code/tasks/*/epics/*/stories/*.md')):
    m = re.match(r'---\n(.*?)\n---\n', open(f, encoding='utf-8', errors='replace').read(), re.S)
    if not m: continue
    fm = dict(re.findall(r'^([A-Za-z][\w-]*):\s*(.*)$', m.group(1), re.M))
    sid = fm.get('id','').strip().strip('"\'')
    if sid: ids.setdefault(sid, []).append(f)
for i, fs in sorted(ids.items()):
    if len(fs) > 1:
        print(f"story id `{i}` used by {len(fs)} stories: {', '.join(fs)}")
PY
  if [ "$HAVE_PY" -eq 1 ]; then
    sdupes=$(python3 "$TMP/ids.py")
    if [ -n "$sdupes" ]; then
      row "story ids" "$(printf '%s\n' "$sdupes" | awk 'END{print NR}') duplicated across plans" ERROR
      printf '%s\n' "$sdupes" | sed 's/^/                   ✗ /'
      note "an id must name one story anywhere — /ck-code:migrate renumbers (Phase R)"
    else
      row "story ids" "unique across all plans" OK
    fi
  else
    row "story ids" "python3 missing — check skipped" WARN
  fi

  # The same collision before it lands: a number this checkout uses that a plan on another
  # branch (an open PR, a teammate's pushed plan) uses too. Offline — it reads the refs the
  # last fetch left. Working-tree-only duplicates are the ERRORs above, so skip those lines.
  local inflight
  inflight=$("$SCRIPT_DIR/ck-epic.sh" check 2>/dev/null | grep -E '\((heads|remotes)/' || true)
  if [ -n "$inflight" ]; then
    row "ids in flight" "$(printf '%s\n' "$inflight" | awk 'END{print NR}') number(s) also used on another branch" WARN
    printf '%s\n' "$inflight" | sed 's/^/                   ✗ /'
    note "ck-epic resolve renumbers the losing side (plan, build and doctor --fix run it); a started epic waits for /ck-code:migrate"
  else
    row "ids in flight" "no clash with other branches" OK
  fi

  # A directory holding epics but no overview file is invisible to ck-index's plans()
  # and to migrate Phase R, yet still feeds check_deps below. Never renumber around it.
  orphans=$(find _ck-code/tasks -mindepth 2 -maxdepth 2 -type d -name epics 2>/dev/null \
            | sed 's|/epics$||' | while IFS= read -r d; do
                ck_plan_overview "$d" >/dev/null || printf '%s\n' "$d"
              done)
  if [ -n "$orphans" ]; then
    row "plan overview" "$(printf '%s\n' "$orphans" | awk 'END{print NR}') epics dir(s) with no overview" ERROR
    printf '%s\n' "$orphans" | sed 's/^/                   ✗ /'
    note "add OVERVIEW.md — this plan is invisible to ck-index and migrate"
  fi

  # Generated slugs never contain whitespace, but a hand-made plan folder can — and
  # ck-issues/ck-project iterate file lists in a way that silently drops spaced paths.
  spaced=$(find _ck-code/tasks -maxdepth 1 -type d -name '* *' 2>/dev/null)
  if [ -n "$spaced" ]; then
    row "plan naming" "folder name(s) contain whitespace" WARN
    printf '%s\n' "$spaced" | sed 's/^/                   ✗ /'
    note "rename to a hyphenated slug — spaced paths are skipped by ck-issues and ck-project"
  fi
}

# ---- 4. dependencies ---------------------------------------------------------
# Safe to key on the bare `EE-SS` id because check_ids above proves it is globally
# unique; on a colliding project that check has already reported the real fault.
check_deps() {
  local out
  [ "$HAVE_PY" -eq 1 ] || { row dependencies "python3 missing — check skipped" WARN; return 0; }
  cat > "$TMP/deps.py" <<'PY'
import glob, re
ids, deps, status = set(), {}, {}
for f in sorted(glob.glob('_ck-code/tasks/*/epics/*/stories/*.md')):
    m = re.match(r'---\n(.*?)\n---\n', open(f, encoding='utf-8', errors='replace').read(), re.S)
    if not m: continue
    fm = dict(re.findall(r'^([A-Za-z][\w-]*):\s*(.*)$', m.group(1), re.M))
    sid = fm.get('id','').strip().strip('"\'')
    if not sid: continue
    ids.add(sid); status[sid] = fm.get('status','').strip().strip('"\'')
    raw = fm.get('blocked_by','').strip()
    deps[sid] = [d.strip().strip('"\'') for d in raw.strip('[]').split(',') if d.strip()]
bad = []
for sid, ds in deps.items():
    for d in ds:
        if d not in ids:
            bad.append(f"{sid}: blocked_by `{d}` — no story has that id")
        elif d == sid:
            bad.append(f"{sid}: blocked_by itself")
# cycle detection
WHITE, GREY, BLACK = 0, 1, 2
mark = {i: WHITE for i in ids}
def walk(n, path):
    mark[n] = GREY
    for m2 in deps.get(n, []):
        if m2 not in mark: continue
        if mark[m2] == GREY:
            bad.append("dependency cycle: " + " -> ".join(path + [m2])); return
        if mark[m2] == WHITE: walk(m2, path + [m2])
    mark[n] = BLACK
for i in sorted(ids):
    if mark[i] == WHITE: walk(i, [i])
for sid, ds in deps.items():
    if status.get(sid) == 'done':
        open_ = [d for d in ds if d in status and status[d] not in ('done','skip')]
        if open_:
            bad.append(f"{sid}: done, but blocked_by {', '.join(open_)} is not")
print('\n'.join(dict.fromkeys(bad)))
PY
  out=$(python3 "$TMP/deps.py")
  if [ -n "$out" ]; then
    row dependencies "$(printf '%s\n' "$out" | awk 'END{print NR}') problem(s)" ERROR
    printf '%s\n' "$out" | sed 's/^/                   ✗ /'
  else
    row dependencies "all blocked_by ids resolve" OK
  fi
}

# ---- 5. feature docs ---------------------------------------------------------
check_docs() {
  local missing="" n=0
  [ -d _ck-code/docs/architecture ] || { row "feature docs" "no _ck-code/docs/architecture/" WARN
    note "run /ck-code:design to author the architecture docs"; return; }
  while IFS= read -r epicmd; do
    [ -n "$epicmd" ] || continue
    n=$((n+1))
    local slug; slug=$(awk 'NR==1&&$0!="---"{exit} NR==1{next} $0=="---"{exit} /^slug:/{sub(/^slug:[ \t]*/,"");gsub(/["'"'"']/,"");print;exit}' "$epicmd")
    [ -n "$slug" ] || slug=$(basename "$(dirname "$epicmd")" | sed 's/^[0-9]*_//')
    [ -f "_ck-code/docs/architecture/features/$slug/index.md" ] \
      || missing="$missing$slug (epic $(dirname "$epicmd"))"$'\n'
  done < <(find "${ONLY_PLAN:-_ck-code/tasks}" -path '*/epics/*/EPIC.md' 2>/dev/null | sort)
  if [ -n "$missing" ]; then
    row "feature docs" "$(printf '%s' "$missing" | grep -c .) of $n epics unrouted" WARN
    printf '%s' "$missing" | sed '/^$/d;s/^/                   ✗ no feature doc for slug /'
    note "run /ck-code:design sync to scaffold them"
  else
    row "feature docs" "$n epics routed" OK
  fi
}

# ---- 6. team skills ----------------------------------------------------------
check_team() {
  local n bad="" stale
  n=$(ls -d .claude/skills/expert-*/ .claude/skills/guide-*/ 2>/dev/null | wc -l | tr -d ' ')
  if [ "${n:-0}" -eq 0 ]; then
    if [ "$(fmv _ck-code/tasks/SETTINGS.md experts)" = "none" ]; then
      row "team skills" "none, by choice (experts: none)" OK
    else
      row "team skills" "none generated" WARN
      note "run /ck-code:team — build and fix rely on the expert and guide skills"
    fi
    return
  fi
  for f in .claude/skills/expert-*/SKILL.md .claude/skills/guide-*/SKILL.md; do
    [ -f "$f" ] || continue
    local dir fmname
    dir=$(basename "$(dirname "$f")")
    fmname=$(ck_fm "$f" name)
    [ "$dir" = "$fmname" ] || bad="$bad$f: folder '$dir' != name '$fmname'"$'\n'
    grep -q '^description:.*:[[:space:]]' "$f" 2>/dev/null \
      && bad="$bad$f: description contains \": \" — frontmatter will not parse"$'\n'
  done
  if [ -n "$bad" ]; then
    row "team skills" "$n present, some invalid" ERROR
    printf '%s' "$bad" | sed '/^$/d;s/^/                   ✗ /'
    note "run /ck-code:team --refresh, or fix the frontmatter by hand"
    return
  fi
  stale=$(ck_team_stale)
  if [ -n "$stale" ]; then
    row "team skills" "$(printf '%s\n' "$stale" | grep -c .) of $n written against an older tech stack" WARN
    printf '%s\n' "$stale" | head -6 | sed 's|^|                   ✗ |'
    note "run /ck-code:team --refresh — it regenerates only these, keeping MANUAL blocks"
  else
    row "team skills" "$n present, valid and current" OK
  fi
  local drift
  drift=$(ck_team_drift_relevant)
  if [ -n "$drift" ]; then
    row "team stack" "$(printf '%s\n' "$drift" | grep -c .) documented dependency change(s) since the team snapshot" WARN
    printf '%s\n' "$drift" | head -6 | sed 's|^|                   ✗ |'
    note "run /ck-code:team --refresh — it proposes doc and skill updates for these only, and asks first"
  elif ck_team_owned && [ ! -f "$CK_TEAM_SNAPSHOT" ]; then
    row "team stack" "no stack snapshot — dependency changes go undetected" WARN
    note "run /ck-code:team --refresh once — it records the snapshot"
  fi
}

# ---- 7. orphan branches ------------------------------------------------------
check_branches() {
  git rev-parse --git-dir >/dev/null 2>&1 || { row branches "not a git repo" WARN; return; }
  local orphans="" n=0
  while IFS= read -r b; do
    [ -n "$b" ] || continue
    n=$((n+1))
    local num; num=$(printf '%s' "$b" | sed -n 's|^epic/\([0-9][0-9]*\)-.*|\1|p')
    [ -n "$num" ] || continue
    find _ck-code/tasks -path "*/epics/${num}_*/EPIC.md" 2>/dev/null | grep -q . \
      || orphans="$orphans$b"$'\n'
  done < <(git branch --list 'epic/*' --format='%(refname:short)' 2>/dev/null)
  if [ -n "$orphans" ]; then
    row branches "$(printf '%s' "$orphans" | grep -c .) orphan of $n" WARN
    printf '%s' "$orphans" | sed '/^$/d;s/^/                   ✗ no epic folder for /'
  else
    row branches "$n epic branch(es)" OK
  fi
}

# ---- 8. design-system cache --------------------------------------------------
# Local integrity only — never a network call. The design system is optional, so an
# absent directory prints no row at all: most projects have none and must see nothing.
check_design_system() {
  local ds=_ck-code/docs/architecture/design-system
  [ -d "$ds" ] || return 0
  [ "$HAVE_PY" -eq 1 ] || { row "design system" "python3 missing — check skipped" WARN; return 0; }
  if [ ! -f "$ds/manifest.json" ]; then
    row "design system" "cards/ present, manifest.json missing" WARN
    note "run /ck-code:design ds to rebuild the cache manifest"
    return 0
  fi
  if ! python3 -I -c 'import json,sys; json.load(open(sys.argv[1]))' "$ds/manifest.json" 2>/dev/null; then
    row "design system" "manifest.json is not valid JSON" WARN
    note "run /ck-code:design ds to rebuild the cache manifest"
    return 0
  fi
  local bad="" n=0
  while IFS=$'\t' read -r path want; do
    [ -n "$path" ] || continue
    n=$((n+1))
    local f="$ds/cards/$path" got
    if [ ! -f "$f" ]; then
      bad="$bad$path: recorded as cached but the file is missing"$'\n'
      continue
    fi
    got=$(shasum -a 256 "$f" 2>/dev/null | awk '{print $1}')
    [ "$got" = "$want" ] || bad="$bad$path: digest differs from manifest"$'\n'
  done < <(python3 -I -c '
import json,sys
for c in json.load(open(sys.argv[1])).get("cards", []):
    if c.get("cached") and c.get("sha256"):
        print("%s\t%s" % (c["path"], c["sha256"]))
' "$ds/manifest.json" 2>/dev/null)
  if [ -n "$bad" ]; then
    row "design system" "$(printf '%s' "$bad" | grep -c .) of $n cached card(s) drifted" WARN
    printf '%s' "$bad" | sed '/^$/d;s/^/                   ✗ /'
    note "run /ck-code:design ds to refresh the cache"
  else
    row "design system" "$n cached card(s) verified" OK
  fi
}

# ---- 8b. spec metadata -------------------------------------------------------
# _ck-code/docs/specs/*/.metadata.json is generated, and its whole value is that every reader
# (design, session-start, this script) can assume one fixed shape. A run that invents or
# drops a key breaks the next reader silently, so drift is surfaced here rather than at
# the point of failure.
#
# Never an ERROR: specs are optional and sit entirely upstream of the build loop, and
# /ck-code:spec <slug> self-heals a drifted file on its next ADJUST.
check_specs() {
  [ -d _ck-code/docs/specs ] || return 0
  # Collect into an array (not a newline-joined string) so a spec slug containing a
  # space survives both the count and the argv handed to python3 below unmangled.
  local -a files=()
  while IFS= read -r f; do [ -n "$f" ] && files+=("$f"); done \
    < <(find _ck-code/docs/specs -mindepth 2 -maxdepth 2 -name .metadata.json 2>/dev/null | sort)
  [ "${#files[@]}" -gt 0 ] || return 0
  local n="${#files[@]}"
  [ "$HAVE_PY" -eq 1 ] || { row "spec metadata" "python3 missing — check skipped" WARN; return 0; }

  local bad pending
  bad=$(python3 -I - "${files[@]}" <<'EOF'
import json, sys
KEYS = ["slug","title","language","audience","createdAt","updatedAt","status",
        "tags","github","linkedDesign","designSystem"]
STATUS = {"draft","ready-for-design","design-in-progress"}
AUDIENCE = {"Mixed","Product","Technical"}
DS = {"none","awaiting-link","linked"}
for f in sys.argv[1:]:
    try:
        d = json.load(open(f))
    except Exception:
        print("%s: not valid JSON" % f); continue
    if not isinstance(d, dict):
        print("%s: not a JSON object" % f); continue
    missing = [k for k in KEYS if k not in d]
    unknown = [k for k in d if k not in KEYS]
    if missing: print("%s: missing %s" % (f, ", ".join(missing)))
    if unknown: print("%s: unknown key %s" % (f, ", ".join(unknown)))
    if list(d) != KEYS and not missing and not unknown:
        print("%s: keys are out of canonical order" % f)
    if d.get("status") not in STATUS:
        print("%s: status %r is outside the enum" % (f, d.get("status")))
    if d.get("audience") not in AUDIENCE:
        print("%s: audience %r is not one of Mixed|Product|Technical" % (f, d.get("audience")))
    ds = d.get("designSystem")
    if isinstance(ds, dict) and ds.get("status") not in DS:
        print("%s: designSystem.status %r is outside the enum" % (f, ds.get("status")))
EOF
)
  if [ -n "$bad" ]; then
    row "spec metadata" "$(printf '%s' "$bad" | grep -c .) issue(s) in $n file(s)" WARN
    printf '%s\n' "$bad" | sed '/^$/d;s|^|                   ✗ |'
    note "run /ck-code:spec <slug> — its ADJUST pass rewrites the file canonically"
  else
    row "spec metadata" "$n spec(s) canonical" OK
  fi

  # A brief handed out and never linked. Silent once the cache exists.
  [ -d _ck-code/docs/architecture/design-system ] && return 0
  pending=$(grep -l '"awaiting-link"' _ck-code/docs/specs/*/.metadata.json 2>/dev/null | grep -c .)
  if [ "${pending:-0}" -gt 0 ]; then
    row "design link" "$pending spec(s) awaiting a Claude Design link" WARN
    note "paste the design system URL into /ck-code:design ds <url>"
  fi
}

# ---- 9. project settings -----------------------------------------------------
# Local parse always; the board is probed only when gh is available and issue
# tracking is on. Settings are optional, so an absent file prints no row: most
# projects have none and must see nothing.
#
# Never an ERROR. A board is a generated view (references/github-projects.md) —
# a stale mapping costs a skipped card move, never a lost story, and must not
# fail a release gate that also guards story integrity.
check_settings() {
  local f=_ck-code/tasks/SETTINGS.md on owner number field r name missing="" opts
  [ -f "$f" ] || return 0

  if [ "$(head -1 "$f" | tr -d '\r')" != "---" ]; then
    row "settings" "_ck-code/tasks/SETTINGS.md has no frontmatter fence" WARN
    note "run /ck-code:config board to rewrite it"
    return 0
  fi

  on=$(fmv "$f" github_issues)
  if [ "$on" != "true" ]; then
    row "settings" "issue tracking off (github_issues: ${on:-absent})" OK
    return 0
  fi

  owner=$(fmv "$f" github_project_owner)
  number=$(fmv "$f" github_project_number)
  field=$(fmv "$f" board_field)
  if [ -z "$owner" ] || [ -z "$number" ]; then
    row "settings" "github_issues is on but no project is configured" WARN
    note "run /ck-code:config board"
    return 0
  fi

  for r in blocked todo in_progress ready_to_ship in_review bug 'done'; do
    [ -n "$(fmv "$f" "board_$r")" ] || missing="$missing$r "
  done

  if ! command -v gh >/dev/null 2>&1 || ! gh auth status >/dev/null 2>&1; then
    row "settings" "project #$number ($owner), gh unavailable — not probed" OK
    [ -n "$missing" ] && note "no column mapped for: ${missing% } (those transitions are skipped)"
    return 0
  fi

  opts=$(gh project field-list "$number" --owner "$owner" --format json --limit 50 --jq \
    '.fields[] | select(.type == "ProjectV2SingleSelectField") | .options[] | .name' 2>/dev/null)
  if [ -z "$opts" ]; then
    row "settings" "project #$number ($owner) is not reachable" WARN
    note "check the project still exists, or run /ck-code:config board"
    return 0
  fi

  local gone=""
  for r in blocked todo in_progress ready_to_ship in_review bug 'done'; do
    name=$(fmv "$f" "board_$r")
    [ -n "$name" ] || continue
    printf '%s\n' "$opts" | grep -qxF "$name" || gone="$gone$r → '$name' "
  done

  if [ -n "$gone" ]; then
    row "settings" "board columns no longer on project #$number" WARN
    printf '                   ✗ %s\n' "${gone% }"
    note "run /ck-code:config board to re-map"
  else
    row "settings" "project #$number ($owner), field '${field:-Status}' verified" OK
    [ -n "$missing" ] && note "no column mapped for: ${missing% } (those transitions are skipped)"
  fi
}

# ---- 10. board drift ---------------------------------------------------------
# The board is a generated view of frontmatter (references/github-projects.md).
# `sync --dry-run` prints exactly what it would change and changes nothing, so it
# is the authoritative drift probe and safe in a read-only report.
#
# Never an ERROR, for the same reason check_settings never is: a drifted card
# costs one skipped move, never a lost story, and must not fail a release gate
# that also guards story integrity. Silent unless a board is actually configured.
check_board() {
  local f=_ck-code/tasks/SETTINGS.md owner number out n
  [ -f "$f" ] || return 0
  [ "$(fmv "$f" github_issues)" = "true" ] || return 0
  owner=$(fmv "$f" github_project_owner)
  number=$(fmv "$f" github_project_number)
  [ -n "$owner" ] && [ -n "$number" ] || return 0
  command -v gh >/dev/null 2>&1 || return 0
  gh auth status >/dev/null 2>&1 || return 0
  [ -x "$SCRIPT_DIR/ck-project.sh" ] || return 0

  out=$("$SCRIPT_DIR/ck-project.sh" sync --dry-run 2>/dev/null)
  # An unreachable project or a missing field exits non-zero with no plan lines;
  # check_settings has already reported that, so stay quiet rather than repeat it.
  [ -n "$out" ] || return 0

  n=$(printf '%s\n' "$out" | grep -cE '^  (add|move|archive) ')
  if [ "$n" -gt 0 ]; then
    row board "$n card(s) out of step with frontmatter" WARN
    printf '%s\n' "$out" | grep -E '^  (add|move|archive) ' | head -8 \
      | sed 's/^  /                   ✗ /'
    [ "$n" -gt 8 ] && note "…and $((n - 8)) more"
    note "run ck-project sync"
  else
    row board "every card matches frontmatter" OK
  fi
  return 0
}

# ---- 11. the committed ck-code-required guard --------------------------------
# A ck-code project is unusable without the plugin: its plan, stories and architecture
# live in a layout only /ck-code:* commands maintain. A clone on a machine that never
# installed ck-code cannot be told that BY ck-code -- the plugin is what is absent -- so
# the warning has to be committed into the repo. `ck-bootstrap install` writes it; this
# check reports whether it is there and whether it will actually travel.
#
# Never an ERROR: a project missing the guard builds perfectly well on this machine.
# What it loses is the next machine, which is a warning.
check_bootstrap() {
  local guard=".claude/ck-code-required.sh" want have rule
  [ -f _ck-code/tasks/VERSION.md ] || return 0

  want="$CK_GUARD_VERSION"
  have=$(awk '/^# ck-code-guard:/{print $3; exit}' "$guard" 2>/dev/null)

  if [ -z "$have" ]; then
    row bootstrap "$guard missing" WARN
    note "run ck-bootstrap install — without it a clone with no ck-code gets no warning"
  elif [ -n "$want" ] && [ "$have" != "$want" ]; then
    row bootstrap "guard v$have, current is v$want" WARN
    note "run ck-bootstrap install"
  elif ! grep -q 'ck-code-required.sh' .claude/settings.json 2>/dev/null; then
    row bootstrap "guard present but not wired in .claude/settings.json" WARN
    note "run ck-bootstrap install — an unwired guard never fires"
  else
    row bootstrap "ck-code-required guard v$have wired" OK
  fi

  # Uncommitted or ignored, the guard protects only the machine that already has the
  # plugin -- precisely the one case it is not for.
  if [ -n "$have" ]; then
    rule=$(git check-ignore -v --no-index "$guard" 2>/dev/null | head -1)
    if [ -n "$rule" ]; then
      row "bootstrap git" "ignored by ${rule%%$'\t'*}" WARN
      note "a bare .claude/ rule cannot be negated — use .claude/* plus !.claude/settings.json and !$guard"
    elif git rev-parse --git-dir >/dev/null 2>&1 &&
         ! git ls-files --error-unmatch "$guard" >/dev/null 2>&1; then
      row "bootstrap git" "not committed" WARN
      note "run: git add $guard .claude/settings.json"
    fi
  fi

  # Left by the vendor skill, removed in 6.11.0. ck-code@skills-dir and
  # ck-code@ck-marketplace are distinct plugin ids, so neither shadows the other: both
  # load, every /ck-code:* command is listed twice, and the vendored one never updates.
  if [ -f .claude/skills/ck-code/.claude-plugin/plugin.json ]; then
    row "vendored copy" "left by the removed vendor skill" WARN
    note "delete .claude/skills/ck-code/ and the ck-code@skills-dir key in .claude/settings.json"
    note "then: /plugin install ck-code@ck-marketplace"
  fi
  return 0
}

# ---- 12. RTK output filtering (optional) -------------------------------------
# RTK is a third-party CLI proxy that filters command output before it reaches context.
# It is entirely optional: ck-code emits command forms its hook recognizes, but never
# requires, installs or depends on it.
#
# Never an ERROR, and absence is not even a WARN -- a project without RTK is healthy,
# just chattier. The one genuinely actionable state is RTK installed with no hook wired:
# the user paid for the tool and gets nothing from it.
check_rtk() {
  local settings="$HOME/.claude/settings.json" local_settings="$HOME/.claude/settings.local.json"
  local hooked=0 ver

  grep -qs 'rtk hook' "$settings" "$local_settings" && hooked=1

  if ! command -v rtk >/dev/null 2>&1; then
    row rtk "not installed (optional)" OK
    [ "$QUIET" -eq 1 ] || note "rtk filters test/git/gh output before it reaches context — install, then: rtk init"
    return 0
  fi

  # `gain` exists only in this rtk. reachingforthejack/rtk (Rust Type Kit) shadows the
  # name on PATH and would otherwise read as installed.
  if ! rtk gain >/dev/null 2>&1; then
    row rtk "a different tool named rtk is on PATH" WARN
    note "$(command -v rtk) has no 'gain' subcommand — this is not the token-filtering rtk"
    return 0
  fi

  ver=$(rtk --version 2>/dev/null | awk '{print $2}')
  if [ "$hooked" -eq 0 ]; then
    row rtk "v${ver:-?} installed, PreToolUse hook not wired" WARN
    note "run: rtk init — without the hook every command runs unfiltered"
  else
    row rtk "v${ver:-?}, hook wired" OK
  fi
  return 0
}

# ---- 13. Worktree include (build PARALLEL MODE) ------------------------------
# A fan-out wave runs each story in a fresh harness worktree: a bare checkout with no
# gitignored files. A gitignored .env the suite needs is then missing in every worktree,
# and every per-story QA fails for a reason that has nothing to do with the story.
# Claude Code copies (never links) the gitignored files listed in .worktreeinclude into
# each new worktree. Only WARN when such a file exists and there is no .worktreeinclude
# at all -- whether the file lists the right patterns is the project's call.
check_worktreeinclude() {
  local envs
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
  # --directory collapses ignored trees (node_modules/) so this stays fast on big repos.
  envs=$(git ls-files --others --ignored --exclude-standard --directory 2>/dev/null \
    | grep -E '(^|/)\.env(\.[^/]*)?$' | grep -v -E '\.(example|sample|template)$' \
    | head -3 | tr '\n' ' ')
  if [ -z "$envs" ]; then
    row worktree "no gitignored .env to copy" OK
  elif [ -f .worktreeinclude ]; then
    row worktree ".worktreeinclude present" OK
  else
    row worktree "gitignored ${envs% } not in .worktreeinclude" WARN
    [ "$QUIET" -eq 1 ] || note "parallel build worktrees start without it — list it in .worktreeinclude (gitignore syntax)"
  fi
  return 0
}

# ---- 14. Disk (build output) ---------------------------------------------------
# Read-only. Linked worktrees each carry their own build output (a Tauri target/ is often
# 5–20 GB), so a few left standing quietly fill the disk. Only sizes are reported here;
# nothing is deleted — ck-reclaim frees a kept worktree, and the main checkout's cache is
# the user's to clean.
check_disk() {
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
  local main wts=() w kb gb
  main="$(git rev-parse --show-toplevel 2>/dev/null)"
  while IFS= read -r w; do
    # the QA lane is ck-qa's: copy-on-write clones, freed by lane-free
    case "$w" in */.ck-qa/lanes/*) continue ;; esac
    [ -n "$w" ] && [ "$w" != "$main" ] && [ -d "$w" ] && wts+=("$w")
  done < <(git worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p')
  if [ "${#wts[@]}" -gt 0 ]; then
    kb="$(ck_kb_of "${wts[@]}")"; gb="$(awk -v k="$kb" 'BEGIN{printf "%.1f", k/1048576}')"
    if [ "$kb" -ge 1048576 ]; then
      row disk "${#wts[@]} linked worktree(s) hold $gb GB" WARN
      [ "$QUIET" -eq 1 ] || note "merged: ck-reclaim <path>, then git worktree remove --force <path> · kept: ck-reclaim <path> (frees build output and Docker containers, keeps source)"
    else
      row disk "${#wts[@]} linked worktree(s), $gb GB" OK
    fi
  fi
  local dirs=() d
  while IFS= read -r d; do [ -n "$d" ] && dirs+=("$d"); done < <(ck_build_dirs "$main")
  kb="$(ck_kb_of "${dirs[@]+"${dirs[@]}"}")"; gb="$(awk -v k="$kb" 'BEGIN{printf "%.1f", k/1048576}')"
  if [ "$kb" -ge 10485760 ]; then
    row "build output" "$gb GB in this checkout" WARN
    [ "$QUIET" -eq 1 ] || note "rebuildable — e.g. cargo clean in the crate dir; never deleted automatically"
  else
    row "build output" "$gb GB in this checkout" OK
  fi
  # Docker: a removed worktree's test containers keep their volumes in the Docker VM's disk,
  # which never shrinks. ck-qa removes the stopped ones on its next run.
  local orph n
  orph="$("$SCRIPT_DIR/ck-qa.sh" docker-orphans 2>/dev/null)"
  if [ -n "$orph" ]; then
    n="$(printf '%s\n' "$orph" | grep -c .)"
    row docker "$n container(s) of removed worktrees: $(printf '%s\n' "$orph" | awk '{printf "%s%s", (NR>1?", ":""), $1}')" WARN
    [ "$QUIET" -eq 1 ] || note "docker rm -f -v <name>… frees them; their compose volumes: docker volume ls -f dangling=true"
  fi
  # ck-qa's own logs and records in $TMPDIR age out after CK_QA_KEEP_DAYS on every run
  local t="${TMPDIR:-/tmp}"; t="${t%/}"
  kb="$(find "$t" -maxdepth 1 \( -name 'ck-[0-9]*.log*' -o -name 'ck-qa' -o -name 'ck-qa-run' \) -exec du -sk {} + 2>/dev/null | awk '{s+=$1} END{print s+0}')"
  if [ "$kb" -ge 1048576 ]; then
    row "qa logs" "$(awk -v k="$kb" 'BEGIN{printf "%.1f", k/1048576}') GB of ck-qa logs in $t" WARN
    [ "$QUIET" -eq 1 ] || note "the next ck-qa run prunes those older than CK_QA_KEEP_DAYS (default 7); lower it to keep less"
  fi
  return 0
}

# ---- run ---------------------------------------------------------------------
echo
if [ -n "$ONLY_PLAN" ] && [ ! -d "$ONLY_PLAN" ]; then
  echo "ck-doctor: no such plan directory: $ONLY_PLAN" >&2; exit 2
fi
printf '%s\n' "ck-code project health — $(basename "$PWD")"
check_layout
check_stories
check_indexes
check_ids
check_deps
check_docs
check_team
check_branches
check_design_system
check_specs
check_settings
check_board
check_bootstrap
check_rtk
check_worktreeinclude
check_disk
echo
if [ "$ERRORS" -gt 0 ]; then
  echo "$WARNS warning(s), $ERRORS error(s)."
  exit 1
fi
echo "$WARNS warning(s), 0 errors."
exit 0
