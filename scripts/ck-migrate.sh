#!/usr/bin/env bash
# ck-migrate.sh — bring an older ck-code project to the v8 layout, deterministically.
#
# Everything v6/v7 → v8 changes is mechanical, so it is a script, not prose a model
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
# Then, for a v6 project only:
#   1. Each plan's PROJECT_OVERVIEW.md / FEATURE_OVERVIEW.md becomes OVERVIEW.md with a
#      frontmatter record: slug, title, integration, branch, issue, pr, delivery.
#      The plan's level is the widest its epics used (feature → plan, then epic, then
#      story). A `feature` PR v6 copied onto every such EPIC.md moves to the record.
#   2. Every EPIC.md loses `integration:`, a plan property now. Its `## Dependencies`
#      prose stays: it records why one epic waits on another, which blocked_by cannot.
#   3. The views leave git: STORIES_INDEX.md files and FEATURE_INDEX.md are untracked,
#      _ck-code/tasks/.gitignore excludes them, and they are regenerated as EPICS_INDEX.md.
#   4. _ck-code/docs/specs/*/pre-spec.md becomes spec.md; `.metadata.json` drops the constant
#      `stage` key.
#   5. The design-system index.md frontmatter moves into manifest.json, its one home.
#   Both JSON edits are line edits that keep the file's own formatting, so the diff
#   shows the keys that moved and nothing else.
#   6. _ck-code/tasks/VERSION.md is rewritten: layout: v8, requires: ck-code >= 7.36.0.
#
# Refuses: a dirty tree, a project that is already v8 (a no-op, exit 0), a newer layout,
# a target that already exists, and a pre-v6 or ck-code-lite project (the migrate skill
# converts those first).
#
# Idempotent: every step checks before it writes, so a second run finds nothing to do.

set -uo pipefail

CK_HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
# shellcheck source=scripts/lib/ck-common.sh
. "$CK_HERE/lib/ck-common.sh"

TARGET="${1:-}"
case "$TARGET" in v8|v7|lite) ;; *) sed -n '3,38p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;; esac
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
CONVERT=0
case "$layout" in
  v8) ;;
  v7) [ -n "$(find tasks _ck-code/tasks -mindepth 2 -maxdepth 2 \( -name PROJECT_OVERVIEW.md -o -name FEATURE_OVERVIEW.md \) 2>/dev/null)" ] && CONVERT=1 ;;
  v6|"") CONVERT=1 ;;
  v[0-9]*) n=${layout#v}; [ "$n" -gt 8 ] 2>/dev/null && die "layout $layout is newer than this ck-code — update the plugin, never migrate down"
           die "layout $layout is pre-v6 — /ck-code:migrate converts it to v6 first" ;;
  *) die "unreadable layout stamp '$layout' in $stamp_file" ;;
esac
find tasks _ck-code/tasks -type f -path '*/epics/*/stories/*.md' -exec grep -L '^id: ' {} + 2>/dev/null | grep -q . \
  && die "a story has no frontmatter id — this is a pre-v4 project; /ck-code:migrate converts it first"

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

echo "ck-migrate: ${layout:-v6} → v8$([ "$DRY" -eq 1 ] && echo ' · DRY RUN')"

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
    find _ck-code -type f \( -name '*.md' -o -name '*.json' \) -print0 2>/dev/null \
      | xargs -0 perl -pi -e 's{(?<![A-Za-z0-9_./-])(tasks/|docs/(?:architecture|specs|replica|design-brief\.md))}{_ck-code/$1}g'
  fi
fi
[ "$DRY" -eq 1 ] && [ "$CONVERT" -eq 1 ] && [ -n "$MOVES" ] \
  && say "convert  then v6 → v7 inside _ck-code/: plan records, epic integration keys, views out of git, specs, design-system metadata"
ck_root || [ "$DRY" -eq 1 ] || die "no _ck-code/tasks/ after the move"

if [ "$CONVERT" -eq 1 ] && [ -d _ck-code/tasks ]; then

# strip_key FILE KEY — drop one frontmatter line.
strip_key() {
  local f="$1" k="$2" tmp
  grep -q "^$k:" "$f" || return 0
  tmp="$(mktemp "$f.ck.XXXXXX")" || die "cannot create a temp file beside $f"; cp -p "$f" "$tmp"
  awk -v key="$k" '
    NR==1 { inb = ($0=="---"); print; next }
    inb && $0=="---" { inb=0; print; next }
    inb { i=index($0,":"); if (i>0 && substr($0,1,i-1)==key) next }
    { print }' "$f" > "$tmp" && mv -f "$tmp" "$f"
}

# ---- 1 + 2: plan records and epic cleanup -------------------------------------
while IFS= read -r plan; do
  [ -n "$plan" ] || continue
  old=""
  for n in PROJECT_OVERVIEW.md FEATURE_OVERVIEW.md; do [ -f "$plan/$n" ] && { old="$plan/$n"; break; }; done
  [ -n "$old" ] || continue

  level=story; plan_pr=""; plan_dv=""; mixed=""
  while IFS= read -r dir; do
    [ -f "$dir/EPIC.md" ] || continue
    lv="$(ck_fm "$dir/EPIC.md" integration)"
    case "$lv" in
      feature) level=plan
               [ -n "$(ck_fm "$dir/EPIC.md" pr)" ] && { plan_pr="$(ck_fm "$dir/EPIC.md" pr)"; plan_dv="$(ck_fm "$dir/EPIC.md" delivery)"; } ;;
      epic)    [ "$level" = story ] && level=epic ;;
    esac
    # An empty level is an epic v6 never asked about yet, not a choice of `story`.
    [ -n "$lv" ] && case "$mixed" in *"$lv"*) ;; *) mixed="$mixed${mixed:+,}$lv" ;; esac
  done < <(ck_epic_dirs "$plan")

  base="$(basename "$plan")"
  slug="${base#[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]_}"
  slug="${slug#feature-}"
  # The v6 templates headed the file "Project Overview: <name>"; the name is the title.
  title="$(awk '/^# /{sub(/^# +/,""); sub(/^(Project|Feature) Overview: */,""); print; exit}' "$old")"
  [ -n "$title" ] || title="$slug"
  # A ": " inside an unquoted scalar makes YAML read a nested mapping.
  case "$title" in *": "*|\"*|\'*|"#"*) title="\"$(printf '%s' "$title" | sed 's/"/\\"/g')\"" ;; esac
  branch=""
  if [ "$level" = plan ]; then
    if git rev-parse --verify -q "refs/heads/feat/$base" >/dev/null || \
       git rev-parse --verify -q "refs/remotes/origin/feat/$base" >/dev/null; then
      branch="feat/$base"
    else
      branch="plan/$slug"
    fi
  fi

  say "plan     $plan: $(basename "$old") → OVERVIEW.md  (integration: $level${branch:+, branch: $branch}${plan_pr:+, pr: $plan_pr})"
  case "$mixed" in *,*) say "note     $plan epics used mixed levels ($mixed); the plan takes the widest, $level" ;; esac

  if [ "$DRY" -eq 0 ]; then
    git mv "$old" "$plan/OVERVIEW.md" || die "git mv $old failed"
    tmp="$(mktemp)" || die "cannot create a temp file in ${TMPDIR:-/tmp}"
    {
      printf -- '---\nslug: %s\ntitle: %s\nintegration: %s\nbranch: %s\nissue:\npr: %s\ndelivery: %s\n---\n\n' \
        "$slug" "$title" "$level" "$branch" "$plan_pr" "$plan_dv" | sed 's/: $/:/'
      cat "$plan/OVERVIEW.md"
    } > "$tmp" && cat "$tmp" > "$plan/OVERVIEW.md"
    rm -f "$tmp"
  fi

  while IFS= read -r dir; do
    ef="$dir/EPIC.md"
    [ -f "$ef" ] || continue
    if [ -n "$plan_pr" ] && [ "$(ck_fm "$ef" pr)" = "$plan_pr" ]; then
      say "epic     $ef: plan PR #$plan_pr moves to the plan record"
      do_ ck_fm_set "$ef" pr ""
      do_ ck_fm_set "$ef" delivery ""
    fi
    if grep -q '^integration:' "$ef"; then say "epic     $ef: drop integration:"; do_ strip_key "$ef" integration; fi
  done < <(ck_epic_dirs "$plan")
done < <(ck_plans)

# ---- 3: views out of git -----------------------------------------------------------
tracked=$(git ls-files -- '_ck-code/tasks/*/STORIES_INDEX.md' _ck-code/tasks/FEATURE_INDEX.md 2>/dev/null)
if [ -n "$tracked" ]; then
  say "views    untrack $(printf '%s\n' "$tracked" | grep -c .) generated file(s)"
  # shellcheck disable=SC2086  # generated paths carry no spaces
  do_ git rm -q --cached $tracked
fi
if [ -f _ck-code/tasks/FEATURE_INDEX.md ]; then say "views    remove _ck-code/tasks/FEATURE_INDEX.md (now EPICS_INDEX.md)"; do_ rm -f _ck-code/tasks/FEATURE_INDEX.md; fi
if [ ! -f _ck-code/tasks/.gitignore ] || ! grep -qx 'STORIES_INDEX.md' _ck-code/tasks/.gitignore; then
  say "views    write _ck-code/tasks/.gitignore"
  if [ "$DRY" -eq 0 ]; then
    printf '%s\n' "# Generated by ck-code. The views regenerate from story frontmatter; never commit them." \
      "STORIES_INDEX.md" "EPICS_INDEX.md" >> _ck-code/tasks/.gitignore
  fi
fi

# ---- 4: specs ---------------------------------------------------------------------
while IFS= read -r ps; do
  [ -n "$ps" ] || continue
  say "spec     $ps → $(dirname "$ps")/spec.md"
  do_ git mv "$ps" "$(dirname "$ps")/spec.md"
done < <(find _ck-code/docs/specs -mindepth 2 -maxdepth 2 -name pre-spec.md 2>/dev/null | sort)
while IFS= read -r mj; do
  [ -n "$mj" ] || continue
  grep -q '"stage"' "$mj" || continue
  say "spec     $mj: drop stage"
  if [ "$DRY" -eq 0 ]; then
    python3 -I - "$mj" <<'PY' || die "could not rewrite $mj"
import re, sys
p = sys.argv[1]
lines = open(p).read().split("\n")
out = []
for i, l in enumerate(lines):
    if re.match(r'^\s*"stage"\s*:', l):
        # The dropped key was the last one: the line before it loses its comma.
        if not l.rstrip().endswith(",") and out and out[-1].rstrip().endswith(","):
            out[-1] = out[-1].rstrip()[:-1]
        continue
    out.append(l)
open(p, "w").write("\n".join(out))
PY
  fi
done < <(find _ck-code/docs/specs -mindepth 2 -maxdepth 2 -name .metadata.json 2>/dev/null | sort)

# ---- 5: design-system metadata --------------------------------------------------------
dsi=_ck-code/docs/architecture/design-system/index.md
dsm=_ck-code/docs/architecture/design-system/manifest.json
if [ -f "$dsi" ] && [ "$(head -1 "$dsi")" = "---" ]; then
  say "design   $dsi frontmatter → $dsm"
  if [ "$DRY" -eq 0 ]; then
    python3 -I - "$dsi" "$dsm" <<'PY' || die "could not move the design-system metadata"
import json, os, re, sys
idx, man = sys.argv[1], sys.argv[2]
text = open(idx).read()
m = re.match(r'---\n(.*?)\n---\n\n?', text, re.S)
fm = dict(re.findall(r'^([a-z_]+):\s*(.*)$', m.group(1), re.M)) if m else {}
keys = [("project_id", "projectId"), ("project_name", "projectName"),
        ("project_updated_at", "projectUpdatedAt"), ("synced_at", "syncedAt"),
        ("tokens_path", "tokensPath")]
if os.path.exists(man):
    body = open(man).read()
    have = json.loads(body)
    add = [(v, fm[k].strip().strip('"\'')) for k, v in keys if k in fm and v not in have]
    if add:
        # Insert right after the opening brace, in the manifest's own indentation.
        ind = re.search(r'\n(\s+)"', body)
        ind = ind.group(1) if ind else "  "
        ins = "".join('\n%s%s: %s,' % (ind, json.dumps(k), json.dumps(v)) for k, v in add)
        body = body.replace("{", "{" + ins, 1)
        json.loads(body)
        open(man, "w").write(body)
else:
    d = {v: fm[k].strip().strip('"\'') for k, v in keys if k in fm}
    d["cards"] = []
    open(man, "w").write(json.dumps(d, indent=2) + "\n")
if m:
    open(idx, "w").write(text[m.end():])
PY
  fi
fi

fi  # CONVERT

# ---- 6: stamp ------------------------------------------------------------------------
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
