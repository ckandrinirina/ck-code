#!/usr/bin/env bash
# ck-view.sh — render ck-code's read-only dashboards from the generated indexes.
#
# The counterpart to ck-index.sh: that script WRITES the generated views from story
# frontmatter, this one READS them and renders. Everything here is a pure function of
# `_ck-code/tasks/<slug>/STORIES_INDEX.md` — no judgement, no prose, nothing a model needs to
# re-derive — so it costs zero tokens to compute and cannot make an arithmetic or
# dependency-resolution mistake.
#
# Usage:
#   ck-view.sh status   [_ck-code/tasks/<slug>]   # full dashboard (default)
#   ck-view.sh next     [_ck-code/tasks/<slug>]   # the next ready story + Also Ready
#   ck-view.sh progress [_ck-code/tasks/<slug>]   # epic rollup, by-size, bottlenecks, milestones
#   ck-view.sh state                     # project-state probe + counts + routing verdict
#   ck-view.sh waves --epic NN           # dependency-ordered wave plan for one epic
#
# The Ready rule (references/data-model.md): a story is ready iff `status: todo` and every
# `blocked_by` story is `done` or `skip`, OR `status: bug`. The blocker half is the shared
# library's ck_blocker_met, mirrored for awk as CK_AWK_MET. Blockers resolve across ALL
# plans: story ids are unique project-wide and `blocked_by` may name another plan's story.
#
# The views are not committed, so every mode regenerates a missing, unstamped or stale
# view first (a projection of frontmatter — it invents no state), `state` included.

set -uo pipefail

CK_HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
# shellcheck source=scripts/lib/ck-common.sh
. "$CK_HERE/lib/ck-common.sh"

# Locate _ck-code/tasks/ from any subdirectory, so a run from a dispatched subagent is never a
# silent no-op. `state` answers for a project with no _ck-code/tasks/ at all.
if ! ck_root && [ "${1:-status}" != "state" ]; then
  echo "ck-view: no _ck-code/tasks/ directory (cwd: $PWD) — run /ck-code:plan first." >&2
  exit 0
fi

usage() {
  sed -n '3,25p' "$0" | sed 's/^# \{0,1\}//'
}

MODE="status"
[ "$#" -ge 1 ] && { MODE="$1"; shift; }
PLAN_ARG=""
EPIC_ARG=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --epic)   EPIC_ARG="${2:-}"; shift 2 || shift ;;
    --epic=*) EPIC_ARG="${1#*=}"; shift ;;
    -h|--help) usage; exit 0 ;;
    -*)       echo "ck-view: WARN — ignoring unrecognised option: $1" >&2; shift ;;
    *)        # A plan: _ck-code/tasks/<slug>, ./_ck-code/tasks/<slug>, an absolute path to it,
              # or the bare <slug>. Anything else is an error, never a silent "all plans".
              a="${1%/}"; a="${a#./}"; a="${a#"$PWD"/}"
              case "$a" in
                _ck-code/tasks/*) PLAN_ARG="$a" ;;
                */*|"") echo "ck-view: ERROR — not a plan: $1 (expected _ck-code/tasks/<slug> or <slug>)" >&2; exit 1 ;;
                *) if [ -d "_ck-code/tasks/$a" ]; then PLAN_ARG="_ck-code/tasks/$a"
                   else echo "ck-view: ERROR — no such plan: $1" >&2; exit 1; fi ;;
              esac
              shift ;;
  esac
done

case "$MODE" in
  status|next|progress|state|waves) ;;
  -h|--help) usage; exit 0 ;;
  *) echo "ck-view: ERROR — unknown mode: $MODE (status|next|progress|state|waves)" >&2; exit 1 ;;
esac

if [ -n "$PLAN_ARG" ] && [ ! -d "$PLAN_ARG" ]; then
  echo "ck-view: ERROR — no such plan directory: $PLAN_ARG" >&2
  exit 1
fi

TSV="$(mktemp "${TMPDIR:-/tmp}/ck-view.XXXXXX")" || { echo "ck-view: ERROR — cannot create a temp file in ${TMPDIR:-/tmp}; nothing was read" >&2; exit 1; }
FILESMAP=""
trap 'rm -f "$TSV" "$FILESMAP"' EXIT
trap 'exit 130' INT TERM

list_plans() { ck_plans; }

# ensure_views — regenerate every view when any is missing, unstamped or older than the
# frontmatter it projects. One ck-index run covers every plan and the epic index.
ensure_views() {
  [ -d _ck-code/tasks ] || return 0
  ck_views_fresh && return 0
  ck_run ck-index >/dev/null 2>&1 || {
    echo "ck-view: WARN — the generated views are stale and ck-index could not be run." >&2
    return 1
  }
}

# load_rows — emit one TSV row per story across every plan:
#   plan  epicnum  epicdisp  id  title  STATUS  DELIVERY  SIZE  blocked  relfile
# Only rows whose ID cell reads EE-SS are accepted, so the header and separator lines
# of the markdown table can never be mistaken for stories. ck-index escapes a literal
# pipe in a title as `\|`; that is neutralised before the split and restored after,
# otherwise the escape would be counted as a column boundary and shift every later cell.
load_rows() {
  local p
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    [ -f "$p/STORIES_INDEX.md" ] || continue
    awk -v plan="$p" '
      /^\|/ {
        line=$0; gsub(/\\\|/,"\001",line)
        n=split(line,f,"|")
        if (n<10) next
        for (i=1;i<=n;i++) { gsub(/^[ \t]+|[ \t]+$/,"",f[i]); gsub(/\001/,"|",f[i]) }
        if (f[3] !~ /^[0-9]+-[0-9]+$/) next
        epic=f[2]; edisp=""
        if (match(epic, / · /)) { edisp=substr(epic, RSTART+RLENGTH); epic=substr(epic,1,RSTART-1) }
        gsub(/^[ \t]+|[ \t]+$/,"",epic); gsub(/^[ \t]+|[ \t]+$/,"",edisp)
        if (edisp=="") edisp="Epic " epic
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
          plan, epic, edisp, f[3], f[4], f[5], f[6], f[7], f[8], f[9]
      }
    ' "$p/STORIES_INDEX.md"
  done < <(list_plans) | sort -t "$(printf '\t')" -k2,2 -k4,4
}

# plan_name PLANDIR — the overview's `title:`, else its first `# ` heading, else the folder.
plan_name() {
  local p="$1" f n
  f=$(ck_plan_overview "$p" || true)
  if [ -n "$f" ]; then
    n=$(ck_fm "$f" title)
    [ -n "$n" ] || n=$(awk '/^# /{sub(/^# +/,""); print; exit}' "$f")
    [ -n "$n" ] && { printf '%s' "$n"; return; }
  fi
  printf '%s' "${p#_ck-code/tasks/}"
}

# Shared awk preamble: the Ready rule, the progress bar, and the maps every mode needs.
read -r -d '' AWK_COMMON <<'AWKEOF' || true
  function trim(s) { gsub(/^[ \t]+|[ \t]+$/,"",s); return s }
  function bar(d, t, w,   i, filled, s) {
    filled = (t>0) ? int(d*w/t) : 0
    s = "["
    for (i=0;i<w;i++) s = s ((i<filled) ? "=" : "-")
    return s "]"
  }
  function pct(d, t) { return (t>0) ? int(d*100/t + 0.5) : 0 }
  function plural(n) { return (n==1) ? "story" : "stories" }
  # ready(id) — the single Ready rule. BUG is always actionable; TODO needs every
  # blocker released (met: DONE or SKIP). Anything else is not ready.
  function ready(i,   n, a, j, b) {
    if (st[i]=="BUG") return 1
    if (st[i]!="TODO") return 0
    if (bl[i]=="" || bl[i]=="-") return 1
    n = split(bl[i], a, ",")
    for (j=1;j<=n;j++) { b=trim(a[j]); if (b=="") continue; if (!met(st[b])) return 0 }
    return 1
  }
  # unmet(id) — the blockers holding a story back, comma-joined ("" when none).
  function unmet(i,   n, a, j, b, out) {
    if (bl[i]=="" || bl[i]=="-") return ""
    n = split(bl[i], a, ","); out=""
    for (j=1;j<=n;j++) { b=trim(a[j]); if (b=="") continue
      if (!met(st[b])) out = out (out==""?"":", ") b (b in st ? "" : " (unknown)") }
    return out
  }
  {
    N++
    plan[N]=$1; ep[N]=$2; edisp[N]=$3; id[N]=$4; ttl[N]=$5
    stt[N]=$6; dlv[N]=$7; sz[N]=$8; blk[N]=$9; rel[N]=$10
    st[$4]=$6; bl[$4]=$9
    if ($9!="" && $9!="-") { n=split($9,a,","); for (j=1;j<=n;j++) { b=trim(a[j]); if (b!="") blocks[b]++ } }
  }
AWKEOF

# ---------------------------------------------------------------- status ------
render_status() {
  local p="$1" name; name="$(plan_name "$p")"
  awk -v want="$p" -v projname="$name" -F '\t' "
$CK_AWK_MET
$AWK_COMMON
"'
  END {
    for (i=1;i<=N;i++) if (plan[i]==want) {
      if (stt[i]=="SKIP") { skipped++; continue }
      tot++
      if (stt[i]=="DONE") { d++
        if (dlv[i]=="MERGED" || dlv[i]=="DIRECT") c_merged++
        else if (dlv[i] ~ /^PR/) c_review++
        else c_unshipped++ }
      else if (stt[i]=="IN PROGRESS") c_ip++
      else if (stt[i]=="BUG") c_bug++
      else if (ready(id[i])) c_ready++
      else c_blocked++
      if (!(ep[i] in seen)) { seen[ep[i]]=1; nepics++; order[nepics]=ep[i] }
      etot[ep[i]]++; if (stt[i]=="DONE") edone[ep[i]]++
      ename[ep[i]]=edisp[i]
    }
    if (tot==0) { print "No stories in " want " yet. Run /ck-code:plan to generate them."; exit }

    printf "## Project Progress: %s\n\n", projname
    printf "**Plan:** %s\n", want
    printf "**Total:** %d epics, %d stories\n", nepics, tot
    printf "**Progress:** %d/%d stories (%d%%)\n\n", d, tot, pct(d,tot)
    printf "%s %d%%\n", bar(d,tot,38), pct(d,tot)

    for (k=1;k<=nepics;k++) {
      e=order[k]
      printf "\n### Epic %s: %s (%d/%d)\n", e, ename[e], edone[e]+0, etot[e]+0
      printf "%s %d%%\n", bar(edone[e]+0, etot[e]+0, 20), pct(edone[e]+0, etot[e]+0)
      for (i=1;i<=N;i++) {
        if (plan[i]!=want || ep[i]!=e) continue
        s=stt[i]
        if (s=="SKIP")             { icon="[-]"; note="SKIPPED" }
        else if (s=="BUG")         { icon="[\xF0\x9F\x90\x9B]"; note="BUG" }
        else if (s=="DONE")        { icon="[x]"; note="DONE" }
        else if (s=="IN PROGRESS") { icon="[>]"; note="IN PROGRESS" }
        else if (ready(id[i]))     { icon="[ ]"; note="TODO (ready)" }
        else                       { icon="[~]"; note="TODO (blocked by " unmet(id[i]) ")" }
        if (s=="DONE" || s=="BUG") {
          if (dlv[i]=="MERGED")      note=note " · merged"
          else if (dlv[i]=="DIRECT") note=note " · merged (direct)"
          else if (dlv[i] ~ /^PR/)   note=note " · " dlv[i]
          else if (s=="DONE")        note=note " · not shipped"
        }
        printf "  %s %s: %s (%s) — %s\n", icon, id[i], ttl[i], sz[i], note
      }
    }

    print "\n### Summary"
    printf "- DONE · merged: %d %s\n", c_merged+0, plural(c_merged+0)
    printf "- DONE · in review: %d %s\n", c_review+0, plural(c_review+0)
    printf "- DONE · not shipped: %d %s\n", c_unshipped+0, plural(c_unshipped+0)
    printf "- IN PROGRESS: %d %s\n", c_ip+0, plural(c_ip+0)
    printf "- TODO (ready): %d %s\n", c_ready+0, plural(c_ready+0)
    printf "- TODO (blocked): %d %s\n", c_blocked+0, plural(c_blocked+0)
    printf "- BUG: %d %s\n", c_bug+0, plural(c_bug+0)
    if (skipped) printf "- SKIPPED: %d %s (excluded from totals)\n", skipped, plural(skipped)

    print "\n### Quick Actions"
    print "- Next story: /ck-code:track next"
    print "- Full progress: /ck-code:track progress"
  }' "$TSV"
}

# ------------------------------------------------------------------ next ------
render_next() {
  local filter="${1:-}"
  local pick
  pick=$(awk -v want="$filter" -F '\t' "
$CK_AWK_MET
$AWK_COMMON
"'
  function nz(s) { return s == "" ? "-" : s }
  END {
    best=0
    for (i=1;i<=N;i++) {
      if (want!="" && plan[i]!=want) continue
      if (!ready(id[i])) continue
      rank = (stt[i]=="BUG") ? 0 : 1
      key = sprintf("%d|%s", rank, id[i])
      if (best==0 || key < bestkey) { best=i; bestkey=key }
      cand[++nc]=i
    }
    if (best==0) { print "NONE"; exit }
    # tab is IFS-whitespace in the bash read below, so an empty field would collapse: emit "-"
    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%d\n", \
      nz(plan[best]), nz(id[best]), nz(ttl[best]), nz(edisp[best]), nz(sz[best]), nz(stt[best]), \
      plan[best] "/" rel[best], blocks[id[best]]+0
    for (j=1;j<=nc;j++) if (cand[j]!=best) \
      printf "ALSO\t%s\t%s\t%s\t%s\n", id[cand[j]], ttl[cand[j]], sz[cand[j]], stt[cand[j]]
  }' "$TSV")

  if [ "$pick" = "NONE" ] || [ -z "$pick" ]; then
    echo "## No Stories Ready"
    echo
    echo "All remaining TODO stories are blocked by incomplete dependencies."
    echo
    echo "### Blocking Chain"
    awk -v want="${filter}" -F '\t' "
$CK_AWK_MET
$AWK_COMMON
"'
    END {
      for (i=1;i<=N;i++) {
        if (want!="" && plan[i]!=want) continue
        if (stt[i]=="DONE" || stt[i]=="SKIP") continue
        if (blocks[id[i]]+0 == 0) continue
        held=""
        for (j=1;j<=N;j++) { u=unmet(id[j]); if (u ~ ("(^|, )" id[i] "($|,)")) held = held (held==""?"":", ") id[j] }
        if (held!="") { printf "- %s (%s) blocks: %s\n", id[i], stt[i], held; any=1 }
      }
      if (!any) print "- No unfinished story blocks another — nothing is scheduled at all."
    }' "$TSV"
    echo
    echo "Complete the IN PROGRESS stories first, then more will unblock."
    return 0
  fi

  local plan id title epic size status path unblocks
  IFS=$'\t' read -r plan id title epic size status path unblocks <<<"$(printf '%s' "$pick" | head -1)"
  [ "$size" = "-" ] && size="?"

  local why
  if [ "$status" = "BUG" ]; then
    why="Open bug in built code — a diagnosed bug outranks new work (Bug-Fix Mode)"
  elif [ "${unblocks:-0}" -gt 0 ]; then
    why="First ready story in $epic; unblocks $unblocks other stor$([ "$unblocks" -eq 1 ] && echo y || echo ies)"
  else
    why="First ready story in $epic"
  fi

  echo "## Next Story to Implement"
  echo
  printf '**Recommended:** %s — %s\n' "$id" "$title"
  printf '**Epic:** %s\n' "$epic"
  printf '**Size:** %s\n' "$size"
  printf '**Why this one:** %s\n' "$why"
  echo
  echo "### Acceptance Criteria Preview"
  awk '/^## Acceptance Criteria/{f=1;next} f&&/^## /{exit} f&&/^[ \t]*- /{print; n++; if(n>=6) exit}' "$path" \
    | sed 's/^[ \t]*/- /;s/^- - /- /' || true
  grep -q '^## Acceptance Criteria' "$path" 2>/dev/null || echo "- (no Acceptance Criteria section in the story file)"
  echo
  echo "### Files to Touch"
  awk 'FNR==1&&$0!="---"{exit} FNR==1{next} $0=="---"{exit}
       /^files:/{sub(/^files:[ \t]*/,""); gsub(/^\[|\]$/,"");
                 n=split($0,a,","); for(i=1;i<=n;i++){gsub(/^[ \t]+|[ \t]+$/,"",a[i]); if(a[i]!="")print "- " a[i]}}' "$path"
  echo
  echo "**Implement now?**"
  printf 'Run: /ck-code:build %s\n' "$path"

  local also
  also=$(printf '%s' "$pick" | awk -F '\t' '$1=="ALSO"{printf "- %s: %s (%s)%s\n", $2, $3, $4, ($5=="BUG"?" 🐛":"")}')
  if [ -n "$also" ]; then
    echo
    printf '### Also Ready (%d more)\n' "$(printf '%s\n' "$also" | grep -c .)"
    printf '%s\n' "$also"
  fi
  echo
  printf 'NEXT: /ck-code:build %s\n' "$path"
}

# -------------------------------------------------------------- progress ------
render_progress() {
  local p="$1" name; name="$(plan_name "$p")"
  local roadmap="$p/ROADMAP.md"
  [ -f "$roadmap" ] || roadmap=/dev/null
  awk -v want="$p" -v projname="$name" -v today="$(date +%Y-%m-%d)" -v roadmap="$roadmap" -F '\t' "
$CK_AWK_MET
$AWK_COMMON
"'
  END {
    for (i=1;i<=N;i++) if (plan[i]==want) {
      if (stt[i]=="SKIP") continue
      tot++; if (stt[i]=="DONE") d++
      s=sz[i]; if (s=="") s="?"
      if (!(s in seensz)) { seensz[s]=1; szorder[++nsz]=s }
      sztot[s]++; if (stt[i]=="DONE") szdone[s]++
      if (!(ep[i] in seen)) { seen[ep[i]]=1; order[++ne]=ep[i]; ename[ep[i]]=edisp[i] }
      etot[ep[i]]++; if (stt[i]=="DONE") edone[ep[i]]++
      if (stt[i]=="TODO" && !ready(id[i])) nblocked++
    }
    if (tot==0) { print "No stories in " want " yet. Run /ck-code:plan to generate them."; exit }

    printf "## Project Progress Report\n\n"
    printf "**Project:** %s\n", projname
    printf "**Plan:** %s\n", want
    printf "**As of:** %s\n\n", today
    print "### Overall"
    printf "%s %d%%\n", bar(d,tot,40), pct(d,tot)
    printf "%d/%d stories complete\n\n", d, tot

    print "### By Size"
    print "| Size | Done | Total | Remaining |"
    print "|------|------|-------|-----------|"
    for (k=1;k<=nsz;k++) { s=szorder[k]
      printf "| %s | %d | %d | %d |\n", s, szdone[s]+0, sztot[s]+0, sztot[s]-szdone[s] }

    print "\n### By Epic"
    print "| Epic | Title | Done | Total | Progress |"
    print "|------|-------|------|-------|----------|"
    for (k=1;k<=ne;k++) { e=order[k]
      printf "| %s | %s | %d | %d | %s %d%% |\n", e, ename[e], edone[e]+0, etot[e]+0, \
        bar(edone[e]+0, etot[e]+0, 10), pct(edone[e]+0, etot[e]+0) }

    print "\n### Bottlenecks"
    printf "- %d stor%s waiting on dependencies\n", nblocked+0, (nblocked==1?"y":"ies")
    topn=0; top=""
    for (i=1;i<=N;i++) if (plan[i]==want && stt[i]!="DONE" && stt[i]!="SKIP" && blocks[id[i]]+0>topn) { topn=blocks[id[i]]+0; top=id[i] }
    if (topn>0) printf "- Biggest blocker: %s — blocks %d other stor%s\n", top, topn, (topn==1?"y":"ies")
    else print "- No unfinished story blocks another"

    # Milestone tracker — only when ROADMAP.md actually carries a `## Milestones` table.
    if (roadmap != "/dev/null") {
      inms=0; nms=0
      while ((getline line < roadmap) > 0) {
        if (line ~ /^## /) { inms = (line ~ /^## +Milestones/) ; continue }
        if (!inms || line !~ /^\|/) continue
        nf=split(line, c, "|")
        if (nf<4) continue
        nm=c[2]; epics=c[3]
        gsub(/^[ \t]+|[ \t]+$/,"",nm); gsub(/^[ \t]+|[ \t]+$/,"",epics)
        if (nm=="" || nm ~ /^-+$/ || tolower(nm)=="milestone") continue
        ndone=0; ntot=0; list=""
        m=split(epics, ee, /[^0-9]+/)
        for (x=1;x<=m;x++) { v=ee[x]; if (v=="") continue
          if (length(v)==1) v="0" v
          if (!(v in seen)) continue
          ntot++; list = list (list==""?"":", ") "Epic " v
          if (edone[v]+0 == etot[v]+0 && etot[v]+0 > 0) ndone++ }
        if (ntot==0) continue
        if (nms++ == 0) { print "\n### Milestone Tracker (from ROADMAP.md)"
                          print "| Milestone | Status | Epics |"
                          print "|-----------|--------|-------|" }
        printf "| %s | %d/%d epics done | %s |\n", nm, ndone, ntot, list
      }
      close(roadmap)
    }
  }' "$TSV"
}

# ----------------------------------------------------------------- state ------
# count_existing PATH... → how many of the (glob-expanded) arguments exist. An unmatched
# glob arrives as its literal pattern and fails the -e test, so it counts as zero.
count_existing() {
  local n=0 p
  for p in "$@"; do [ -e "$p" ] && n=$((n+1)); done
  echo "$n"
}

render_state() {
  local n_specs n_arch n_team n_tasks n_idx n_src ds_linked ds_pending
  n_specs=$(count_existing _ck-code/docs/specs/*/)
  n_arch=$(find _ck-code/docs/architecture -name '*.md' 2>/dev/null | head -1 | grep -c . || true)
  n_team=$(count_existing .claude/skills/expert-*/ .claude/skills/guide-*/)
  n_tasks=$(count_existing _ck-code/tasks/*/)
  # Tracked source outside docs, plans and tooling: an existing codebase, which
  # /ck-code:init documents as built instead of starting from a spec. Keep this filter in
  # lockstep with init's Phase 1 probe (skills/init/SKILL.md).
  n_src=$(git ls-files 2>/dev/null \
    | grep -vE '^(docs|tasks|_ck-code|_ck-code-lite|\.claude|\.github)/|^[^/]+\.(md|txt|rst)$|^(LICENSE|\.git|\.editorconfig)' \
    | head -1 | grep -c . || true)
  n_idx=0
  if [ -f _ck-code/tasks/EPICS_INDEX.md ] && ls _ck-code/tasks/*/STORIES_INDEX.md >/dev/null 2>&1; then n_idx=1; fi
  ds_linked=0; [ -d _ck-code/docs/architecture/design-system ] && ds_linked=1
  ds_pending=$(grep -l '"awaiting-link"' _ck-code/docs/specs/*/.metadata.json 2>/dev/null | grep -c . || true)
  # A brief /ck-code:design wrote with no spec folder is its own pending marker.
  [ -f _ck-code/docs/design-brief.md ] && [ -d _ck-code/docs/architecture ] && ds_pending=$((ds_pending + 1))

  local counts
  counts=$(awk -F '\t' "
$CK_AWK_MET
$AWK_COMMON
"'
  END {
    for (i=1;i<=N;i++) {
      if (stt[i]=="SKIP") continue
      if (stt[i]=="DONE") { done++
        if (dlv[i]=="MERGED" || dlv[i]=="DIRECT") merged++
        else if (dlv[i] ~ /^PR/) review++
        else unshipped++ }
      else if (stt[i]=="IN PROGRESS") ip++
      else if (stt[i]=="BUG") bug++
      else if (ready(id[i])) rdy++
      else blocked++
    }
    printf "%d %d %d %d %d %d %d %d", rdy+0, bug+0, blocked+0, ip+0, done+0, unshipped+0, review+0, merged+0
  }' "$TSV")
  set -- $counts
  local ready=${1:-0} bug=${2:-0} blocked=${3:-0} ip=${4:-0} done=${5:-0} unshipped=${6:-0} review=${7:-0} merged=${8:-0}
  local total=$((ready + bug + blocked + ip + done))

  local cmd why
  if [ "$n_arch" -eq 0 ] && [ "$n_specs" -eq 0 ] && [ "$n_src" -gt 0 ]; then
    cmd='/ck-code:init'
    why='existing code but no spec and no architecture — init sets ck-code up and documents the code as built'
  elif [ "$n_arch" -eq 0 ] && [ "$n_specs" -eq 0 ]; then
    cmd='/ck-code:spec "<feature description>"'
    why='no spec and no architecture — start with a stakeholder-friendly spec, or skip to /ck-code:design <spec-file> if a written spec already exists'
  elif [ "$n_arch" -eq 0 ]; then
    cmd='/ck-code:design <spec-file>'; why='specs exist but no architecture docs — refine the spec into architecture'
  elif [ "$n_team" -eq 0 ]; then
    cmd='/ck-code:team'; why='architecture exists but no project-tailored expert/guide skills'
  elif [ "$n_tasks" -eq 0 ]; then
    cmd='/ck-code:plan <spec-file>'; why='architecture and team skills exist but nothing is planned'
  elif [ "$n_idx" -eq 0 ]; then
    cmd='/ck-code:track'; why='_ck-code/tasks/ exists but the generated indexes are missing — track regenerates them'
  elif [ "$bug" -gt 0 ]; then
    cmd='/ck-code:track next'; why="$bug open bug(s) — a diagnosed bug outranks new work (Bug-Fix Mode)"
  elif [ "$ready" -gt 0 ]; then
    cmd='/ck-code:track next'; why="$ready ready stor$([ "$ready" -eq 1 ] && echo y || echo ies) to implement"
  elif [ "$ip" -gt 0 ]; then
    cmd='/ck-code:ship <story-path>'; why="$ip in-progress stor$([ "$ip" -eq 1 ] && echo y || echo ies) and nothing else ready"
  elif [ "$unshipped" -gt 0 ]; then
    cmd='/ck-code:ship <story-path>'; why="$unshipped finished stor$([ "$unshipped" -eq 1 ] && echo y || echo ies) with no PR — nothing is on the trunk until they ship"
  elif [ "$done" -gt 0 ]; then
    cmd='/ck-code:track progress'; why="all work is done ($review still awaiting merge) — review the milestones or plan the next increment"
  else
    # n_tasks is already known > 0 here (the `-eq 0` branch above would have
    # matched otherwise), so this is the only remaining case: indexes and
    # counts are all empty even though _ck-code/tasks/ exists.
    cmd='/ck-code:plan'; why='_ck-code/tasks/ exists but carries no story rows — re-check _ck-code/tasks/<slug>/'
  fi

  local dscell='—'
  [ "$ds_linked" -eq 1 ] && dscell='linked'
  [ "$ds_linked" -eq 0 ] && [ "$ds_pending" -gt 0 ] && dscell="$ds_pending awaiting link"

  echo "## ck-code: project state"
  echo
  echo "| Check | Value |"
  echo "|---|---|"
  printf '| _ck-code/docs/specs/        | %s |\n' "$([ "$n_specs" -gt 0 ] && echo "has ($n_specs)" || echo '—')"
  printf '| _ck-code/docs/architecture/ | %s |\n' "$([ "$n_arch" -gt 0 ] && echo 'has' || echo '—')"
  printf '| .claude/skills/    | %s |\n' "$([ "$n_team" -gt 0 ] && echo "$n_team" || echo '—')"
  printf '| _ck-code/tasks/             | %s |\n' "$([ "$n_tasks" -gt 0 ] && echo "has ($n_tasks)" || echo '—')"
  printf '| generated indexes  | %s |\n' "$([ "$n_idx" -gt 0 ] && echo 'has' || echo '—')"
  printf '| Claude Design      | %s |\n' "$dscell"
  if [ "$total" -gt 0 ]; then
    printf '| Stories            | %s ready · %s bug · %s blocked · %s IP · %s done |\n' \
      "$ready" "$bug" "$blocked" "$ip" "$done"
  else
    printf '| Stories            | — |\n'
  fi
  echo
  printf 'FLAGS: specs=%s architecture=%s team_skills=%s tasks=%s indexes=%s ds_linked=%s ds_pending=%s source=%s\n' \
    "$n_specs" "$n_arch" "$n_team" "$n_tasks" "$n_idx" "$ds_linked" "$ds_pending" "$n_src"
  printf 'COUNTS: ready=%s bug=%s blocked=%s in_progress=%s done=%s unshipped=%s in_review=%s merged=%s\n' \
    "$ready" "$bug" "$blocked" "$ip" "$done" "$unshipped" "$review" "$merged"
  printf 'RECOMMEND: %s\n' "$cmd"
  printf 'WHY: %s\n' "$why"
}

# ----------------------------------------------------------------- waves ------
render_waves() {
  local epic="$1"
  case "$epic" in ""|*[!0-9]*) echo "ck-view: ERROR — waves needs --epic NN (digits only)" >&2; exit 1 ;; esac
  [ "${#epic}" -eq 1 ] && epic="0$epic"

  local dirs n
  dirs=$(find _ck-code/tasks -mindepth 3 -maxdepth 3 -type d -path "_ck-code/tasks/*/epics/${epic}_*" 2>/dev/null)
  n=$(printf '%s\n' "$dirs" | grep -c . || true)
  if [ "$n" -eq 0 ]; then
    echo "ck-view: ERROR — no epic $epic in _ck-code/tasks/. Epics present:" >&2
    find _ck-code/tasks -mindepth 3 -maxdepth 3 -type d -path '_ck-code/tasks/*/epics/*' 2>/dev/null \
      | sed 's|.*/epics/||' | sort >&2
    exit 1
  fi
  if [ "$n" -gt 1 ]; then
    echo "ck-view: ERROR — epic $epic exists in more than one plan (colliding epic numbers). Run /ck-code:migrate; never pick one." >&2
    printf '%s\n' "$dirs" >&2
    exit 1
  fi
  local plan; plan=$(printf '%s' "$dirs" | sed 's|/epics/.*||')

  # files: per story — frontmatter only, one bounded awk over the epic's story files.
  # FILESMAP is intentionally NOT `local`: the top-level EXIT/INT/TERM trap cleans it
  # up too, so a signal mid-function never leaks the temp file.
  FILESMAP="$(mktemp "${TMPDIR:-/tmp}/ck-view.XXXXXX")" || { echo "ck-view: ERROR — cannot create a temp file in ${TMPDIR:-/tmp}" >&2; exit 1; }
  find "$plan/epics/${epic}_"*/stories -name '*.md' 2>/dev/null | sort | while IFS= read -r f; do
    awk -v f="$f" '
      FNR==1 && $0!="---" { exit } FNR==1 { next } $0=="---" { exit }
      /^id:/ { sub(/^id:[ \t]*/,""); gsub(/["\x27]/,""); gsub(/^[ \t]+|[ \t]+$/,""); sid=$0 }
      /^files:/ { sub(/^files:[ \t]*/,""); gsub(/^\[|\]$/,"")
                  n=split($0,a,","); for(i=1;i<=n;i++){gsub(/^[ \t]+|[ \t]+$/,"",a[i]); if(a[i]!="") paths=paths (paths==""?"":"\x01") a[i]} }
      END { if (sid!="") printf "%s\t%s\n", sid, paths }
    ' "$f"
  done > "$FILESMAP"

  awk -v want="$plan" -v epic="$epic" -F '\t' "
$CK_AWK_MET
$AWK_COMMON
"'
  # second file: id \t path\x01path…
  FILENAME==ARGV[2] { fmap[$1]=$2; next }
  END {
    for (i=1;i<=N;i++) {
      if (plan[i]!=want || ep[i]!=epic) continue
      if (stt[i]=="DONE" || stt[i]=="SKIP") continue
      scope[++ns]=i
    }
    if (ns==0) { printf "Epic %s — nothing to build: every story is DONE or SKIP.\n", epic; exit }

    # Dependency levels: wave 1 = blockers all released (or none); wave k+1 = blockers
    # released or scheduled in an earlier wave. Fixpoint, so a cycle simply never schedules.
    for (r=1; r<=ns; r++) {
      progressed=0
      for (x=1;x<=ns;x++) { i=scope[x]
        if (id[i] in lvl) continue
        okv=1; h=""
        if (stt[i]!="BUG" && blk[i]!="" && blk[i]!="-") {
          n=split(blk[i],a,",")
          for (j=1;j<=n;j++) { b=trim(a[j]); if (b=="") continue
            if (met(st[b])) continue
            # A blocker scheduled in an EARLIER wave is satisfied by the time this one
            # dispatches; one scheduled in the wave being filled right now is not —
            # `lvl[b] < r`, never `b in lvl`, or a story lands beside its own blocker.
            if ((b in lvl) && lvl[b] < r) continue
            okv=0; h = h (h==""?"":", ") b }
        }
        hold[id[i]]=h
        if (okv) { lvl[id[i]]=r; progressed=1; if (r>depth) depth=r }
      }
      if (!progressed) break
    }

    # Split each dependency level so no two stories in one wave share a declared path.
    w=0
    for (r=1; r<=depth; r++) {
      delete claimed
      while (1) {
        any=0
        w++
        for (x=1;x<=ns;x++) { i=scope[x]
          if (lvl[id[i]]!=r || (id[i] in wave)) continue
          conflict=""
          m=split(fmap[id[i]], pp, "\x01")
          for (k=1;k<=m;k++) { if (pp[k]=="") continue
            key = w "\x01" pp[k]
            if (key in claimed) { conflict=pp[k]; break } }
          if (conflict!="") continue
          for (k=1;k<=m;k++) if (pp[k]!="") claimed[w "\x01" pp[k]]=1
          wave[id[i]]=w; wcount[w]++; any=1
        }
        if (!any) { w--; break }
        # anything left at this level needs another wave
        left=0
        for (x=1;x<=ns;x++) { i=scope[x]; if (lvl[id[i]]==r && !(id[i] in wave)) left=1 }
        if (!left) break
      }
    }
    nwaves=w

    unsched=0
    for (x=1;x<=ns;x++) { i=scope[x]; if (!(id[i] in wave)) unsched++ }

    if (nwaves==0) {
      printf "Epic %s — un-startable: no story has all its blockers DONE.\n\n", epic
      for (x=1;x<=ns;x++) { i=scope[x]; if (hold[id[i]]!="") printf "  %s  %s   ← waiting on %s\n", id[i], ttl[i], hold[id[i]] }
      exit
    }

    printf "Epic %s — Wave plan (%d stor%s, depth %d):\n\n", epic, ns-unsched, ((ns-unsched)==1?"y":"ies"), nwaves
    for (k=1;k<=nwaves;k++) {
      shape = (wcount[k]>1) ? "(parallel)" : "(solo)"
      first=1
      for (x=1;x<=ns;x++) { i=scope[x]
        # Must short-circuit on membership first: referencing wave[id[i]] for an id
        # never scheduled auto-vivifies it to "" (== 0 in numeric comparison), which
        # would make it look "in wave" to the UNSCHEDULABLE check below and drop it
        # from that list silently.
        if (!(id[i] in wave) || wave[id[i]]!=k) continue
        lbl = first ? sprintf("  Wave %-2d %-11s", k, shape) : sprintf("  %-19s", "")
        need = ""
        if (blk[i]!="" && blk[i]!="-") {
          n=split(blk[i],a,","); for (j=1;j<=n;j++) { b=trim(a[j]); if (b!="" && !met(st[b])) need = need (need==""?"":", ") b }
        }
        row = sprintf("%s %-6s %-24s %s", lbl, id[i], ttl[i], sz[i])
        if (need!="") row = row "   ← needs " need
        if (stt[i]=="BUG") row = row "   🐛 Bug-Fix Mode"
        print row
        first=0
      }
    }
    if (unsched) {
      print "\nUNSCHEDULABLE (excluded — blocker never resolves):"
      for (x=1;x<=ns;x++) { i=scope[x]; if (!(id[i] in wave)) printf "  %s  %s   ← waiting on %s\n", id[i], ttl[i], hold[id[i]] }
    }
    if (nwaves>3) printf "\nNote: %d waves means %d sequential merge+dispatch cycles — heavy token use. Consider re-scoping.\n", nwaves, nwaves
    printf "\nPLAN: %s\n", want
  }' "$TSV" "$FILESMAP"
  rm -f "$FILESMAP"
}

# ------------------------------------------------------------------- run ------
ensure_views
load_rows > "$TSV"

case "$MODE" in
  state) render_state ;;
  waves) render_waves "$EPIC_ARG" ;;
  next)  render_next "$PLAN_ARG" ;;
  status|progress)
    PLANS=$(list_plans)
    if [ -n "$PLAN_ARG" ]; then PLANS="$PLAN_ARG"; fi
    NPLANS=$(printf '%s\n' "$PLANS" | grep -c . || true)
    if [ "$NPLANS" -eq 0 ]; then
      echo "No task plans found in _ck-code/tasks/."
      echo "Run /ck-code:plan to generate epics and stories first."
      exit 0
    fi
    if [ "$NPLANS" -gt 1 ]; then
      echo "## Project Plans Found"
      echo
      i=0
      while IFS= read -r p; do
        [ -n "$p" ] || continue
        i=$((i+1))
        printf '%d. %s/ — %s\n' "$i" "$p" "$(plan_name "$p")"
      done <<<"$PLANS"
      echo
      echo "Showing: ALL plans"
      echo
    fi
    first=1
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      [ "$first" -eq 1 ] || echo
      first=0
      if [ "$MODE" = "status" ]; then render_status "$p"; else render_progress "$p"; fi
    done <<<"$PLANS"
    ;;
esac
