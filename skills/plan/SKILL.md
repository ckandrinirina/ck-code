---
name: plan
description: Use when breaking a spec, feature doc or feature description into epics, stories and a roadmap under `_ck-code/tasks/`, adding one small story to an existing epic (`--quick`), or publishing an existing plan to GitHub Issues (`--publish`).
argument-hint: "[path-to-spec] | --quick [brief] [--epic NN] | --publish [--mode plan|epics|stories] [_ck-code/tasks/<plan>]"
effort: high
allowed-tools: Bash(ck-bootstrap*) Bash(ck-index*) Bash(ck-plan*) Bash(ck-epic*) Bash(ck-issues*) Bash(ck-project*) Bash(git status*) Bash(git branch*) Bash(git rev-parse*) Bash(git ls-files*) Bash(gh auth status*) Bash(gh repo view*) Bash(gh issue list*) Bash(mkdir*) Bash(awk*) Bash(find*) Bash(grep*) Bash(sed*) Bash(sort*) Bash(tail*) Bash(npx*) Bash(ls*) Skill
hooks:
  PreToolUse:
    - matcher: Bash
      hooks:
        - type: command
          command: "\"${CLAUDE_PLUGIN_ROOT}\"/scripts/no-ai-guard.sh"
---

# Project Architect — Spec to Epics/Stories (+ Quick Single-Story, Publish)

Transform a specification into a structured implementation plan — epics, stories,
dependencies, roadmap — under `_ck-code/tasks/`, add one small story to an existing epic, or
publish a plan to GitHub Issues.

**Three operating modes:**

- **Full plan** (default) — a spec or feature doc becomes epics, stories, and a roadmap.
  Sub-modes: New Project, Increment, Continue Existing Plan.
- **Quick** (`--quick`) — one small story dropped into an existing epic, no full cycle.
- **Publish** (`--publish`) — an existing plan becomes GitHub Issues, and each issue number
  is written back into frontmatter.

Story state lives in **story-file frontmatter**; each plan's record lives in
`_ck-code/tasks/<plan>/OVERVIEW.md` frontmatter. `STORIES_INDEX.md` and `EPICS_INDEX.md` are
**generated** by `ck-index`, gitignored, and never hand-written or committed (see
[`data-model.md`](../../references/data-model.md)).

**Hand-off:** requires `/ck-code:design` (architecture docs in `_ck-code/docs/architecture/`),
then `/ck-code:team` (expert + guide skills). If no `.claude/skills/expert-*/` exists and
`_ck-code/tasks/SETTINGS.md` does not read `experts: none`, say so and recommend `/ck-code:team`
before continuing — `build` relies on it. Only `--quick` hands off to `/ck-code:build`
(its new story); a full planning run ends by naming `/ck-code:build`, after its own
`--publish` mode when issue tracking is on.

## HARD GATES

- [Version gate](../../references/version-gate.md) — inlined in Phase 0. BLOCK halts the skill.
- **Fan-out decision announced before producing units** (2.5, 5.4) — count, compare to the
  threshold of 3, print the branch taken. Deciding after the units exist is a gate failure.

## ROUTING CHECK (do first)

This skill builds a **full epic/story plan** (or, with `--quick`, adds one story to an
existing epic). If the request is something else, STOP and recommend the better skill:

- No architecture docs yet → hand off to `/ck-code:design <the spec path this run was
  given>` per [`skill-invocation.md`](../../references/skill-invocation.md) — one question,
  the path already resolved, so the spec path the user just supplied is not retyped. On
  **Run it**, resume `plan` on the same spec once `design` returns. On **Skip**, stop cleanly.
- A stakeholder-facing spec, not a task breakdown → `/ck-code:spec`
- A bug in already-implemented code → `/ck-code:fix`
- `--quick` but no `_ck-code/tasks/` plan or target epic exists → fall through to full plan (Phase 1.2)
- `--publish` but no `_ck-code/tasks/<plan>/OVERVIEW.md` exists → there is nothing to publish; plan first
- Committing or opening a PR for finished code → `/ck-code:ship`

Full matrix: [`workflow-map.md`](../../references/workflow-map.md#misuse-redirects--am-i-the-right-skill).
**Next step after this skill:** `/ck-code:build`.

**Reuse-first:** plan from the design docs and existing `_ck-code/tasks/` — reuse settled
architecture instead of re-deriving it, and pick the simplest viable epic/story
structure. See [`reuse-first.md`](../../references/reuse-first.md).

## EFFORT

This skill pins `effort: high`: every story gets edge cases, test notes, a finer
`## Implementation Tasks` breakdown, and the roadmap gets an explicit dependency graph.
Effort controls **depth per story**, never story count or size — do **not** make stories
larger to spend effort; add task and criteria depth instead.

---

## PROGRESS TRACKING

Open a task list as the **first action of Phase 0** — one task per phase (`TaskCreate`;
`TodoWrite` only where the session has no `TaskCreate`) this run will
actually execute — then flip each to `in_progress` when it starts and `completed` when its
gate passes. Drop a phase that mode routing skips; never leave it pending. A long run's only
view into where it is comes from this list, so update it as you go and never batch the
updates to the end.

## PHASE 0: VERSION GATE (hard gate)

The stamp is injected at skill-load time — **do not spend a `Read` on it**:

Layout stamp: !`cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" && cat _ck-code/tasks/VERSION.md 2>/dev/null || cat tasks/VERSION.md 2>/dev/null || ls _ck-code-lite/tasks/PLAN.md tasks/PLAN.md 2>/dev/null | head -n 1 | sed 's/^/LITE — /' | grep . || echo "ABSENT — no _ck-code/tasks/VERSION.md"`

Reads `layout: v8` → **PASS**, proceed. Anything else (including `ABSENT`) → run the
shared [version gate](../../references/version-gate.md) (HARD GATE) — it detects an older
or newer layout, offers `/ck-code:migrate` or a plugin update, and stamps. Never read or
write project state before this PASSes. The gate covers `--quick` and `--publish` too.

`LITE — …PLAN.md` → a ck-code-lite project, so the wrong plugin, not an old layout:
[redirect to ck-code-lite](../../references/version-gate.md#lite--redirect-to-ck-code-lite) —
print its `↪` line, run `ck-code-lite:start` with the brief or spec path (`--publish` → the BLOCK instead), and **stop**. Never offer to run `/ck-code:migrate` for it.

---

## PHASE 1: INPUT & MODE

### 1.0 Settle number clashes (every mode, no question)

```bash
ck-epic resolve
```

It renumbers any local epic that lost its number to a plan on another branch, before this
run reads a single epic folder ([`data-model.md`](../../references/data-model.md#epic-and-story-numbers-are-globally-unique)). Relay
each `ck-epic: renumbered …` and `WARN` line; silence means no clash. Never ask about it
and never stop over it — the run continues either way.

`ck-epic: command not found` here or at any later `ck-epic` call (3.1, 5.1, Q.1, Q.4) means
a stale `PATH`, not a missing step: re-run it as `"${CLAUDE_PLUGIN_ROOT}"/bin/ck-epic` with
the same arguments ([`stories-index.md`](../../references/stories-index.md#a-ck--command-not-found)).

### 1.1 Route quick, publish or full

- `$ARGUMENTS` contains `--quick` → **QUICK MODE**: `Read` [quick-mode.md](references/quick-mode.md) and run PHASE Q.
- `$ARGUMENTS` contains `--publish` → **PUBLISH MODE**: `Read` [issue-bodies.md](references/issue-bodies.md) and run PHASE P.
  Both flags together → say they are separate runs and stop.
- Otherwise continue with **FULL PLAN MODE** (Phases 2–6).

**Full-plan input:** `$ARGUMENTS` is a path to a spec or feature doc.

- **Empty** → never make the user retype a path `design` just wrote. Offer the feature
  docs still waiting to be planned:

  ```bash
  grep -l 'design: pending' _ck-code/docs/architecture/features/*/index.md 2>/dev/null
  ```

  One → use it and say so. Several → `AskUserQuestion` with one option per feature doc
  (plus **All of them**, planned together as one plan). None → ask for the spec path
  ("e.g. `_ck-code/docs/specs/<date>_<slug>/spec.md`").
- Missing file → say so and ask again. Validate with Read before proceeding.
- File empty or < 50 words → warn and ask whether to continue.

### 1.2 Full-plan sub-mode

Detect existing context, then pick the sub-mode with `AskUserQuestion`:

```
IF _ck-code/docs/architecture/ exists OR _ck-code/tasks/ has prior plans → offer the INCREMENT-mode choice:
ELSE → NEW PROJECT MODE (plan from scratch, no prompt).
```

`AskUserQuestion` — "This project already has architecture/plans. How should I plan?"
Options:

- **Increment** — plan epics/stories for new work on the existing project, reading
  existing architecture and prior plans as context. New dated folder
  `_ck-code/tasks/YYYY-MM-DD_<slug>/` (no prefix; the slug names the work), epic numbering continues
  from the project-wide maximum (3.1).
- **Full Project Plan** — replan the whole project from scratch (new dated folder;
  existing plans untouched).
- **Continue Existing Plan** — append epics/stories to a prior plan. List `_ck-code/tasks/*/`
  folders, ask which to extend, continue epic numbering from the **project-wide** maximum
  (3.1) — which may live in a newer plan than the one being extended, so never read it
  off that folder's own last epic — write into the SAME folder, update `ROADMAP.md`. The
  plan record and its integration level stay as they are.

---

## PHASES 2–5: ANALYSE, STRUCTURE, CONFIRM, GENERATE (full plan only)

`Read` [references/full-plan.md](references/full-plan.md) now and run its Phases 2 to 5 in
order: deep analysis, epic and story structuring, the confirm gate, file generation. Quick
and publish runs never read it. The [HARD GATES](#hard-gates) and [RULES](#rules) of this
file bind those phases.

---

## PHASE 6: SUMMARY

Present a mode-tailored summary from
[roadmap-format.md#phase-6-summary-formats](references/roadmap-format.md#phase-6-summary-formats)
(New Project / Increment / Continue).

---

## PHASE Q AND PHASE P (mode-specific)

`--quick` → `Read` [references/quick-mode.md](references/quick-mode.md) and run PHASE Q. `--publish` → `Read`
[references/issue-bodies.md](references/issue-bodies.md) and run PHASE P. Neither is read by a full-plan run.

---

## NEXT

After a full plan: when `_ck-code/tasks/SETTINGS.md` reads `github_issues: true`, switch to
PUBLISH MODE for the plan just written — one question, the path already resolved
(**Run it** publishes with the P3 confirm still ahead / **Skip** leaves the plan
unpublished; `/ck-code:plan --publish _ck-code/tasks/<plan>` later). It is this skill's own mode, so
no `Skill` call and no chain link ([`workflow-map.md`](../../references/workflow-map.md#invocation-matrix)).

When issue tracking is **off**, ask nothing — an unwanted push to GitHub is exactly what the
confirm gate exists to prevent, and asking every run is noise.

Either way, close by naming `/ck-code:track next` to find the first story to implement. An
epic of independent stories is a natural fit for `/ck-code:build --epic NN`.

---

## RULES

- **Never search the codebase or research a technology in this context** — `ck-code:context-scout` and `ck-code:researcher` (haiku, low effort) do it and return a compact brief ([cheap delegates](../../references/subagent-fanout.md#cheap-delegates--the-main-agent-never-explores-or-researches)).
- **Never restart epic numbering at `01` in a new plan folder** (3.1) — allocate from the project-wide maximum in every mode. Colliding epic numbers make every `EE-SS` ambiguous.
- **Never number an epic or a `--quick` story from the working tree alone** (3.1, Q.1) — `ck-epic next`/`next-story` see every branch and the remote's reservations; a local `find … | tail -1` misses any plan still in a PR or on a teammate's machine, which is how two plans both mint epic 37.
- **Never write an epic folder or a `--quick` story before `ck-epic reserve`/`reserve-story`** (5.1, Q.4), and never under a number it did not print — reserving after Proceed is what makes a concurrent plan pick another number instead of the same one.
- **Never skip 1.0** — `ck-epic resolve` is what turns a clash that still slipped through (an offline plan) into a renumber instead of two epics sharing a number.
- **Never skip a `ck-epic` call because the command is not found** (1.0) — re-run it by its full `"${CLAUDE_PLUGIN_ROOT}"/bin/ck-epic` path; a skipped call numbers from the working tree alone or leaves a clash unsettled.
- **Never block on the remote** — a `ck-epic: WARN` (offline, no remote, refs refused) still yields a number; relay it and continue.
- **Never store the next epic number in a file** — derive it each run (3.1); the remote's `refs/ck-code/*` reservations are the only shared record.
- **Never ask which plan an `--epic NN` belongs to** (Q.1) — the number is unique project-wide; more than one match is a collision to migrate, not a question to ask.
- **Never plan an L/XL story** (3.2) — split at a natural seam and connect with `blocked_by`.
- **Never skip the final Integration & E2E epic** (3.6), and never fold it into another epic.
- **Never plan a backend slice before something can exercise it** (3.1) — demo-first is the default ordering; a headless project (surface `none` in 2.4) says so in one line and falls back to foundation-first.
- **Never plan an epic before the walking skeleton** (3.1) — the first epic built makes the app runnable; a "setup" or "core models" epic that ships nothing a human can see is folded into it. Epic count is free; epics-before-demo is one.
- **Never write an acceptance criterion that needs a manual API client to check** (3.2) — every story, backend included, is verified by a human through the surface already built; the API is exercised by hand only inside the automated test suite.
- **Never introduce a stubbed seam without the story that replaces it** (3.5) — same plan, `blocked_by` the surface story, one Stub Ledger row, and the fixture path gone by its acceptance criteria.
- **Never hand-write, cell-edit, stage or commit `STORIES_INDEX.md` / `EPICS_INDEX.md`** — regenerate with `ck-index` (5.7, Q.5); they are gitignored and disposable.
- **Always relay `ck-index: WARN` lines** printed by `ck-index` — a skipped story is invisible in every generated view while its file still exists ([stories-index.md](../../references/stories-index.md)).
- **Never write an `EPIC.md` `## Stories` table or `integration:` key** — the story list is generated, and the level is the plan's.
- **Never ask the integration level more than once per plan** (Phase 4) — write it with `ck-plan set`; a later change is `/ck-code:config integration`.
- **Never write the plan record's `integration`/`branch`/`issue`/`pr`/`delivery` by hand** — `ck-plan set` and `ck-issues` are their writers.
- **Never prefix a new plan folder** — `_ck-code/tasks/YYYY-MM-DD_<slug>/`, whatever the mode.
- **Never leave a planned feature `design: pending`** — flip it to `planned` (5.5).
- **Never create a new epic in `--quick` mode** — redirect to full plan when no epic exists.
- **Never write story files inline when ≥3 are confirmed** (5.4) — the dispatch decision happens before the first file, never after the last.
- **Never delegate shared writes to a subagent** (5.4) — overview, epics, views, roadmap are orchestrator-owned; subagents write only their own story file.
- **Never publish by hand** (PHASE P) — no per-issue `gh issue create`, no throwaway publisher script, no `Edit` per `issue:` field. Run `ck-issues`: rate-limit pacing, ordering (epics before the story bodies that reference them), write-back, relink and `ck-index` all live inside it. Hand-driving a 12-epic plan is ~200 tool calls, and the `sleep` that paces them is blocked as a foreground call in most harnesses.
- **Never create issues outside the chosen `--publish` mode** — `plan`=1 issue, `epics` makes no story issues, only `stories` builds the full hierarchy.
- **Never re-publish a plan with a different mode** — `issue:` holds one number per file, so a second mode publishes a parallel hierarchy the frontmatter cannot point at.
- **Never create or adopt a Projects board in this skill** — that is `/ck-code:config board`.
- **Never leave a template's `[bracketed placeholder]` in a written file** — every one is replaced with real content, or with the literal `[TO BE DEFINED]`, which is the **only** bracketed string allowed to survive. A shipped `[Story Title]` or `[Criterion 1]` is a defect.
- **Never derive a story's `SS` from a filename** (Q.1, Q.3) — `ck-epic next-story` reads the frontmatter `id:` values; a drifted `SS_` prefix would otherwise mint a duplicate ID.
- **Never hardcode** project names, technologies, or paths — derive everything from the spec.
- **Always cover every functional requirement** with at least one story; flag vague ones for clarification.
- **Always keep frontmatter generator-readable** — one `key: value` per line, inline `[…]` lists, no block scalars.
- **Always use ISO 8601** (`YYYY-MM-DD`) for folder names, and output in English.
