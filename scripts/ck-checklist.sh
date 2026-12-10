#!/usr/bin/env bash
# ck-checklist.sh — a plan's manual-verification checklist: its items, their state, and the
# test session that walks them. `verify` writes it only through this script.
#
# Layout (skills/verify/references/checklist-format.md):
#   _ck-code/tasks/<plan>/CHECKLIST.md               index: frontmatter (plan, feature, format, session_*)
#                                           + Before you test + Not yet testable
#   _ck-code/tasks/<plan>/checklist/NN_<epic-slug>/C-NN_<slug>.md   an item of one epic: state + steps
#   _ck-code/tasks/<plan>/checklist/journeys/C-NN_<slug>.md        a journey, or an item spanning epics
#
# Usage:
#   ck-checklist.sh init    <plan> [--feature <slug>] [--title "<plan title>"]
#   ck-checklist.sh new     <plan> --title T --stories "NN-SS …" --source S
#                                  [--criterion C] [--checks X] [--expected E] [--after C-NN] [--recorded]
#   ck-checklist.sh list    <plan> [--open]
#   ck-checklist.sh summary <plan>
#   ck-checklist.sh count   <plan>
#   ck-checklist.sh start   <plan> [--epic NN] [--all | --recheck]
#   ck-checklist.sh next    <plan> [-n N] [--tester auto|human|unset]
#   ck-checklist.sh record  <plan> C-NN pass|fail|blocked|skip ["tester's words"]
#   ck-checklist.sh record  <plan> C-NN pass|fail "evidence" --auto
#   ck-checklist.sh set     <plan> C-NN key=value…
#   ck-checklist.sh path    <plan> C-NN
#   ck-checklist.sh close   <plan>
#
# new      Allocate the next free C-NN (never reused) and write the item as an outline.
#          --recorded: the human check is already ticked, so it enters as pass.
# list     Items grouped by epic, journeys last: id, status, stories, title · source. --open keeps todo|fail|blocked.
# summary  Counts overall and per epic, the Retest and Waiting-on-fix lists, the open session.
# count    The number of open items (0 when the plan has no checklist). `ship` reads it.
# start    Open a new session (number, scope, --all). Items answered in it are not
#          offered again by `next`, so a --all retest never loops. --recheck first resets every
#          item in scope to todo (recorded passes too, previous result kept as `was`), for a
#          clean retest from step 1; a fail still waiting on its fix is left as it is.
# next     The next N items of the open session (default 2), epic by epic, resumable from any chat.
#          --tester keeps the items `verify --auto` sorted as auto or human, or not sorted yet.
# record   Write a tester's answer: status, dated Result, the previous Result as `was`,
#          and on a pass the tick of the story's human-check line. Prints the files to stage.
#          --auto: Claude ran the item (tester=auto only); the evidence is required and the
#          result reads `pass <date> (auto) — <evidence>`.
# set      Mutable keys: detail (outline|full), tester (auto|human), after (C-NN), source, title,
#          criterion, fix (NN-SS).
# close    End the session. `next` says when nothing is left.
#
# CK_TODAY overrides today's date (tests).

set -uo pipefail

CK_HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
# shellcheck source=scripts/lib/ck-common.sh
. "$CK_HERE/lib/ck-common.sh"

ck_root || true
die() { echo "ck-checklist: ERROR — $*" >&2; exit 1; }
TODAY="${CK_TODAY:-$(date +%F)}"

CMD="${1:-}"
case "$CMD" in
  init|new|list|summary|count|start|next|record|set|path|close) ;;
  -h|--help|"") awk 'NR>=3 { if ($0 !~ /^#/) exit; sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
  *) die "unknown command: $CMD (init|new|list|summary|count|start|next|record|set|path|close)" ;;
esac
PLAN="${2:-}"; PLAN="${PLAN%/}"
[ -n "$PLAN" ] && [ -d "$PLAN" ] || die "no such plan directory: ${PLAN:-<empty>}"
shift 2
IDX="$PLAN/CHECKLIST.md"
DIR="$PLAN/checklist"

# ---- helpers -------------------------------------------------------------------

# q VALUE — a double-quoted YAML scalar, newlines folded to spaces.
q() { printf '"%s"' "$(printf '%s' "$1" | tr '\r\n' '  ' | sed 's/\\/\\\\/g; s/"/\\"/g')"; }
# fm FILE KEY — one frontmatter value, with q's escapes undone.
fm() { ck_fm "$1" "$2" | sed 's/\\"/"/g; s/\\\\/\\/g'; }

need_index() {
  [ -f "$IDX" ] || die "$PLAN has no CHECKLIST.md — run \`ck-checklist init $PLAN\` first"
}
norm_id() {
  local n="${1#C-}"; n="${n#c-}"
  case "$n" in ''|*[!0-9]*) die "not a checklist id: $1" ;; esac
  printf 'C-%02d' "$((10#$n))"
}
item_file() { # ID → its path (empty when absent)
  find "$DIR" -maxdepth 2 -type f -name "$1_*.md" 2>/dev/null | head -1
}
need_item() { local f; f="$(item_file "$1")"; [ -n "$f" ] || die "no item $1 in $DIR"; printf '%s' "$f"; }
slugify() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]\{1,\}/-/g; s/^-//; s/-$//' | cut -c1-40 | sed 's/-$//'; }
story_file() { # NN-SS → the story file of this plan
  local e="${1%%-*}" s="${1#*-}"
  find "$PLAN/epics" -type f -path "*/epics/${e}_*/stories/${s}_*.md" 2>/dev/null | head -1
}
# group_of EPICS SOURCE — the folder an item lives in: its epic's folder name, or `journeys`
# for a flow and for anything spanning several epics.
group_of() {
  case "$2" in journey*) printf 'journeys'; return ;; esac
  case "$1" in *" "*) printf 'journeys'; return ;; esac
  basename "$(find "$PLAN/epics" -mindepth 1 -maxdepth 1 -type d -name "$1_*" 2>/dev/null | head -1)"
}
# group_title GROUP — the heading a group is listed under.
group_title() {
  [ "$1" = journeys ] && { printf 'Journeys'; return; }
  local t; t="$(fm "$PLAN/epics/$1/EPIC.md" title)"
  printf 'Epic %s — %s' "${1%%_*}" "${t:-${1#*_}}"
}
story_status() { local f; f="$(story_file "$1")"; [ -n "$f" ] && ck_fm "$f" status || printf 'missing'; }

# rows — num, id, status, stories, epics, tested_in, file, group, gorder, title, source; one item
# per line, by C-NN. gorder sorts epics by number and journeys last.
# Fields are split by US (\037), never a tab: `read` collapses runs of whitespace IFS, so an
# empty tested_in would shift every later field.
US=$(printf '\037')
rows() {
  [ -d "$DIR" ] || return 0
  local f
  local f g go
  for f in "$DIR"/*/C-*.md "$DIR"/C-*.md; do
    [ -f "$f" ] || continue
    g="$(basename "$(dirname "$f")")"
    case "$g" in journeys|checklist) go=999 ;; *) go="$((10#${g%%_*}))" ;; esac
    printf '%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\n' "$(fm "$f" id | sed 's/^C-0*//;s/^$/0/')" "$(fm "$f" id)" \
      "$(fm "$f" status)" "$(fm "$f" stories)" "$(fm "$f" epics)" "$(fm "$f" tested_in)" "$f" "$g" "$go" "$(fm "$f" title)" "$(fm "$f" source)"
  done | sort -n -k1,1
}

# fail_kind STORIES → retest (every story back at done) or wait (the fix has not landed).
fail_kind() {
  local s
  for s in $1; do [ "$(story_status "$s")" = "done" ] || { printf 'wait'; return; }; done
  printf 'retest'
}

# ---- commands --------------------------------------------------------------------

cmd_init() {
  local feature="" title=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --feature) [ $# -ge 2 ] || die "$1 needs a value"; feature="$2"; shift 2 ;;
      --title)   [ $# -ge 2 ] || die "$1 needs a value"; title="$2"; shift 2 ;;
      *) die "init: unknown option $1" ;;
    esac
  done
  [ -f "$IDX" ] && { echo "ck-checklist: $IDX already exists"; return 0; }
  [ -n "$title" ] || title="$(basename "$PLAN" | sed 's/^[0-9-]*_//')"
  mkdir -p "$DIR"
  {
    printf -- '---\nplan: %s\nfeature: %s\nformat: 2\nupdated: %s\nsession:\nsession_scope:\nsession_all:\nsession_last:\nsession_at:\n---\n\n' \
      "$(basename "$PLAN" | sed 's/^[0-9-]*_//')" "$feature" "$TODAY"
    printf '# Manual verification — %s\n\n## Before you test\n\n1. <prerequisite>\n\n## Not yet testable\n\n' "$title"
  } | sed 's/^\([a-z_]*\): $/\1:/' | ck_write_atomic "$IDX"
  echo "ck-checklist: created $IDX"
}

cmd_new() {
  local title="" stories="" source="" criterion="" checks="" expected="" after="" rec=0 st=todo res="" s epics="" last n id f g
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --title) [ $# -ge 2 ] || die "$1 needs a value"; title="$2"; shift 2 ;;
      --stories) [ $# -ge 2 ] || die "$1 needs a value"; stories="$2"; shift 2 ;;
      --source) [ $# -ge 2 ] || die "$1 needs a value"; source="$2"; shift 2 ;;
      --criterion) [ $# -ge 2 ] || die "$1 needs a value"; criterion="$2"; shift 2 ;;
      --checks) [ $# -ge 2 ] || die "$1 needs a value"; checks="$2"; shift 2 ;;
      --expected) [ $# -ge 2 ] || die "$1 needs a value"; expected="$2"; shift 2 ;;
      --after) [ $# -ge 2 ] || die "$1 needs a value"; after="$(norm_id "$2")"; shift 2 ;;
      --recorded) rec=1; shift ;;
      *) die "new: unknown option $1" ;;
    esac
  done
  need_index
  [ -n "$title" ] && [ -n "$stories" ] && [ -n "$source" ] || die "new needs --title, --stories and --source"
  stories="$(printf '%s' "$stories" | tr ',' ' ' | tr -s ' ' | sed 's/^ //;s/ $//')"
  for s in $stories; do
    printf '%s' "$s" | grep -qE '^[0-9]{2}-[0-9]{2}$' || die "story id must be NN-SS (got: $s)"
    [ -n "$(story_file "$s")" ] || die "no story $s in $PLAN"
    case " $epics " in *" ${s%%-*} "*) ;; *) epics="${epics:+$epics }${s%%-*}" ;; esac
  done
  [ "$rec" = 1 ] && { st=pass; res="$(q "pass (recorded in story)")"; }
  last="$(rows | awk -F'\037' 'END { print ($1 == "" ? 0 : $1) }')"
  n=$((last + 1)); id="$(printf 'C-%02d' "$n")"
  g="$(group_of "$epics" "$source")"
  [ -n "$g" ] || die "no epic folder for $epics in $PLAN/epics"
  mkdir -p "$DIR/$g"
  f="$DIR/$g/${id}_$(slugify "$title").md"
  {
    printf -- '---\nid: %s\ntitle: %s\nstatus: %s\nstories: %s\nepics: %s\nsource: %s\n' "$id" "$(q "$title")" "$st" "$stories" "$epics" "$(q "$source")"
    printf 'criterion: %s\ndetail: outline\ntester:\nafter: %s\nresult: %s\nwas:\nfix:\ntested_in:\nupdated: %s\n---\n\n' \
      "$([ -n "$criterion" ] && q "$criterion")" "$after" "$res" "$TODAY"
    printf -- '- **Checks:** %s\n- **Steps:** outline\n- **Expected:** %s\n' "${checks:-<the behavior under test>}" "${expected:-<one line>}"
  } | sed 's/^\([a-z_]*\): $/\1:/' | ck_write_atomic "$f"
  ck_fm_set "$IDX" updated "$TODAY"
  echo "$id $f"
}

cmd_list() {
  local open=0
  [ "${1:-}" = --open ] && open=1
  need_index
  local g="" num id st stories ep ti file grp go title src
  while IFS="$US" read -r num id st stories ep ti file grp go title src; do
    [ -n "$id" ] || continue
    [ "$open" = 1 ] && case "$st" in todo|fail|blocked) ;; *) continue ;; esac
    [ "$grp" = "$g" ] || { g="$grp"; echo "## $(group_title "$grp")"; }
    printf '%-6s %-8s %-12s %s · %s\n' "$id" "$st" "$stories" "$title" "$src"
  done <<EOF
$(rows | sort -t"$US" -k9,9n -k1,1n)
EOF
}

cmd_count() {
  [ -f "$IDX" ] || { echo 0; return 0; }
  rows | awk -F'\037' '$3=="todo" || $3=="fail" || $3=="blocked" { c++ } END { print c+0 }'
}

cmd_summary() {
  need_index
  local all p f b t k retest="" wait="" auto="" num id st stories ep ti file title sess
  all=0 p=0 f=0 b=0 t=0 k=0
  while IFS="$US" read -r num id st stories ep ti file _; do
    all=$((all + 1))
    case "$st" in
      pass) p=$((p + 1)); case "$(fm "$file" result)" in *" (auto) — "*) auto="$auto $id" ;; esac ;;
      todo) t=$((t + 1)) ;; blocked) b=$((b + 1)) ;; skip) k=$((k + 1)) ;;
      fail) f=$((f + 1))
            if [ "$(fail_kind "$stories")" = retest ]; then retest="$retest $id"; else wait="$wait $id"; fi ;;
    esac
  done <<EOF
$(rows)
EOF
  echo "$all items · $p pass · $f fail · $b blocked · $t todo · $k skip"
  rows | sort -t"$US" -k9,9n -k1,1n | awk -F'\037' '
    $8 != g { if (g != "") out(); g = $8; n = p = o = 0 }
    { n++; if ($3 == "pass") p++; if ($3 == "todo" || $3 == "fail" || $3 == "blocked") o++ }
    function out() { printf "%s\037%d items · %d pass · %d open\n", g, n, p, o }
    END { if (g != "") out() }' | while IFS="$US" read -r grp line; do
    printf '  %s: %s\n' "$(group_title "$grp")" "$line"
  done
  echo "Retest:${retest:- none}"
  echo "Waiting on fix:${wait:- none}"
  [ -z "$auto" ] || echo "Passed by --auto:$auto"
  sess="$(ck_fm "$IDX" session)"
  if [ -n "$(ck_fm "$IDX" session_scope)" ]; then
    echo "Session $sess open · scope $(ck_fm "$IDX" session_scope)$([ "$(ck_fm "$IDX" session_all)" = true ] && printf ' --all') · last $(ck_fm "$IDX" session_last | sed "s/^$/—/") · $(ck_fm "$IDX" session_at) · $(queue | grep -c . | tr -d ' ') left"
  else
    echo "Session: none open"
  fi
}

cmd_start() {
  local scope=all retest_all=false recheck=0 n
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --epic) [ $# -ge 2 ] || die "--epic needs a value"; printf '%s' "${2:-}" | grep -qE '^[0-9]{2}$' || die "--epic needs a two-digit number"; scope="epic $2"; shift 2 ;;
      --all) retest_all=true; shift ;;
      --recheck) recheck=1; retest_all=true; shift ;;
      *) die "start: unknown option $1" ;;
    esac
  done
  need_index
  [ "$recheck" = 1 ] && recheck "$scope"
  n="$(ck_fm "$IDX" session)"; n=$(( ${n:-0} + 1 ))
  ck_fm_set "$IDX" session "$n" && ck_fm_set "$IDX" session_scope "$scope" && ck_fm_set "$IDX" session_all "$retest_all" \
    && ck_fm_set "$IDX" session_last "" && ck_fm_set "$IDX" session_at "$TODAY" || exit 1
  local flag=""
  [ "$retest_all" = true ] && flag=" --all"
  [ "$recheck" = 1 ] && flag=" --recheck"
  echo "ck-checklist: session $n started · scope $scope$flag"
}

# recheck SCOPE — every item in scope back to todo for a clean retest from step 1, recorded
# passes (`new --recorded`) included. The result moves to `was`, so no history is lost. A fail
# still waiting on its fix is kept: there is nothing new to test until the fix lands.
recheck() {
  local num id st stories ep file res fix was reset=0 kept=""
  while IFS="$US" read -r num id st stories ep _ file _; do
    [ -n "$id" ] || continue
    case "$1" in "epic "*) case " $ep " in *" ${1#epic } "*) ;; *) continue ;; esac ;; esac
    [ "$st" = fail ] && [ "$(fail_kind "$stories")" = wait ] && { kept="$kept $id"; continue; }
    res="$(fm "$file" result)"; fix="$(fm "$file" fix)"
    [ "$st" = todo ] && [ -z "$res" ] && continue
    was="$(fm "$file" was)"
    [ -n "$res" ] && was="$res${fix:+ → fix $fix}"
    ck_fm_set "$file" status todo && ck_fm_set "$file" result "" && ck_fm_set "$file" was "$([ -n "$was" ] && q "$was")" \
      && ck_fm_set "$file" fix "" && ck_fm_set "$file" tested_in "" && ck_fm_set "$file" updated "$TODAY" || exit 1
    reset=$((reset + 1))
  done <<EOF
$(rows)
EOF
  ck_fm_set "$IDX" updated "$TODAY"
  echo "ck-checklist: recheck — $reset item(s) back to todo, previous results kept as was"
  [ -z "$kept" ] || echo "ck-checklist: kept, waiting on a fix:$kept"
  echo "stage: $IDX $DIR"
}

# queue — "phase<TAB>gorder<TAB>num<TAB>id<TAB>kind<TAB>file": Retest first, then todo/blocked
# (and pass/skip with --all); each epic by epic, journeys last, C-NN within a group. Never an
# item answered this session or waiting on a fix.
queue() {
  local scope all sess num id st stories ep ti file title kind
  scope="$(ck_fm "$IDX" session_scope)"; all="$(ck_fm "$IDX" session_all)"; sess="$(ck_fm "$IDX" session)"
  while IFS="$US" read -r num id st stories ep ti file _ go _; do
    [ -n "$id" ] || continue
    [ -n "$sess" ] && [ "$ti" = "$sess" ] && continue
    case "$scope" in "epic "*) case " $ep " in *" ${scope#epic } "*) ;; *) continue ;; esac ;; esac
    case "$st" in
      fail) kind="$(fail_kind "$stories")"; [ "$kind" = retest ] || continue; printf '0\t%s\t%s\t%s\t%s\n' "$go" "$num" "$id	retest" "$file" ;;
      todo|blocked) printf '1\t%s\t%s\t%s\t%s\n' "$go" "$num" "$id	$st" "$file" ;;
      pass|skip) [ "$all" = true ] && printf '1\t%s\t%s\t%s\t%s\n' "$go" "$num" "$id	$st" "$file" ;;
    esac
  done <<EOF
$(rows)
EOF
}

cmd_next() {
  local n=2 out tester="" line t
  while [ "$#" -gt 0 ]; do
    case "$1" in
      -n) n="${2:-}"; case "$n" in ''|*[!0-9]*) die "-n needs a number" ;; esac; shift 2 ;;
      --tester) tester="${2:-}"; case "$tester" in auto|human|unset) ;; *) die "--tester must be auto|human|unset" ;; esac; shift 2 ;;
      *) die "next: unknown option $1" ;;
    esac
  done
  need_index
  [ -n "$(ck_fm "$IDX" session_scope)" ] || cmd_start >/dev/null
  echo "# session $(ck_fm "$IDX" session) · scope $(ck_fm "$IDX" session_scope)$([ "$(ck_fm "$IDX" session_all)" = true ] && printf ' --all') · last $(ck_fm "$IDX" session_last | sed 's/^$/—/')"
  out="$(queue | sort -t"$(printf '\t')" -k1,1n -k2,2n -k3,3n | cut -f4- | while IFS= read -r line; do
    if [ -n "$tester" ]; then
      t="$(fm "${line##*	}" tester)"
      [ "${t:-unset}" = "$tester" ] || continue
    fi
    printf '%s\n' "$line"
  done | awk -v n="$n" 'NR <= n')"
  if [ -z "$out" ]; then echo "# nothing left in this session"; else printf '%s\n' "$out"; fi
}

cmd_record() {
  local id="${1:-}" st="${2:-}" words="" by="" a f old_st old_res old_fix result was sfile crit changed
  [ -n "$id" ] && [ -n "$st" ] || die "record needs C-NN and a status"
  id="$(norm_id "$id")"
  case "$st" in pass|fail|blocked|skip) ;; *) die "status must be pass|fail|blocked|skip (got: $st)" ;; esac
  shift 2
  for a in "$@"; do case "$a" in --auto) by=" (auto)" ;; *) [ -n "$words" ] || words="$a" ;; esac; done
  case "$st" in fail|blocked) [ -n "$words" ] || die "$st needs the tester's own words" ;; esac
  need_index; f="$(need_item "$id")"
  if [ -n "$by" ]; then
    case "$st" in pass|fail) ;; *) die "--auto records pass or fail only; hand the item over with \`set $id tester=human\`" ;; esac
    [ "$(fm "$f" tester)" = auto ] || die "$id is not tester=auto; only the user answers it"
    [ -n "$words" ] || die "--auto needs the evidence: the command and what it printed"
  fi
  old_st="$(fm "$f" status)"; old_res="$(fm "$f" result)"; old_fix="$(fm "$f" fix)"
  result="$st $TODAY$by${words:+ — $words}"
  was="$(fm "$f" was)"
  if [ "$old_st" != todo ] && [ -n "$old_res" ]; then was="$old_res${old_fix:+ → fix $old_fix}"; fi
  ck_fm_set "$f" status "$st" && ck_fm_set "$f" result "$(q "$result")" && ck_fm_set "$f" was "$([ -n "$was" ] && q "$was")" \
    && ck_fm_set "$f" fix "" && ck_fm_set "$f" tested_in "$(ck_fm "$IDX" session)" && ck_fm_set "$f" updated "$TODAY" \
    && ck_fm_set "$IDX" session_last "$id" && ck_fm_set "$IDX" updated "$TODAY" || exit 1
  echo "ck-checklist: $id $old_st → $st"
  changed="$IDX $f"
  crit="$(fm "$f" criterion)"
  if [ "$st" = pass ] && [ -n "$crit" ] && printf '%s' "$(fm "$f" source)" | grep -qE '^[0-9]{2}-[0-9]{2} human check'; then
    sfile="$(story_file "$(fm "$f" source | cut -c1-5)")"
    if [ -z "$sfile" ]; then
      echo "ck-checklist: WARN — story $(fm "$f" source | cut -c1-5) not found; nothing ticked" >&2
    elif grep -F -- "$crit" "$sfile" | grep -q -- '- \[x\]'; then
      echo "ck-checklist: human check already ticked in $sfile"
    elif grep -F -- "$crit" "$sfile" | grep -q -- '- \[ \]'; then
      c="$crit" awk '!done && index($0, ENVIRON["c"]) && sub(/- \[ \]/, "- [x]") { done=1 } { print }' "$sfile" | ck_write_atomic "$sfile"
      echo "ck-checklist: ticked the human check in $sfile"
      changed="$changed $sfile"
    else
      echo "ck-checklist: WARN — criterion not found in $sfile; nothing ticked" >&2
    fi
  fi
  echo "stage: $changed"
}

cmd_set() {
  local id="${1:-}" f kv k v
  [ -n "$id" ] || die "set needs C-NN"
  id="$(norm_id "$id")"; shift
  [ "$#" -gt 0 ] || die "no key=value given"
  need_index; f="$(need_item "$id")"
  for kv in "$@"; do
    case "$kv" in *=*) ;; *) die "expected key=value, got: $kv" ;; esac
    k="${kv%%=*}"; v="${kv#*=}"
    case "$k" in
      detail) case "$v" in outline|full) ;; *) die "detail must be outline|full (got: $v)" ;; esac ;;
      tester) case "$v" in auto|human|"") ;; *) die "tester must be auto|human (got: $v)" ;; esac ;;
      after)  [ -z "$v" ] || v="$(norm_id "$v")" ;;
      fix)    [ -z "$v" ] || printf '%s' "$v" | grep -qE '^[0-9]{2}-[0-9]{2}$' || die "fix must be NN-SS (got: $v)" ;;
      source|title|criterion) [ -z "$v" ] || v="$(q "$v")" ;;
      *) die "\`$k\` is not settable (detail, tester, after, source, title, criterion, fix); status and result go through \`record\`" ;;
    esac
    ck_fm_set "$f" "$k" "$v" || exit 1
  done
  ck_fm_set "$f" updated "$TODAY"
  echo "ck-checklist: $id updated"
}

cmd_path() { need_index; need_item "$(norm_id "${1:-}")"; echo; }

cmd_close() {
  need_index
  ck_fm_set "$IDX" session_scope "" && ck_fm_set "$IDX" session_all "" || exit 1
  echo "ck-checklist: session $(ck_fm "$IDX" session) closed"
}

case "$CMD" in
  init) cmd_init "$@" ;; new) cmd_new "$@" ;; list) cmd_list "$@" ;; summary) cmd_summary ;;
  count) cmd_count ;; start) cmd_start "$@" ;; next) cmd_next "$@" ;; record) cmd_record "$@" ;;
  set) cmd_set "$@" ;; path) cmd_path "$@" ;; close) cmd_close ;;
esac
