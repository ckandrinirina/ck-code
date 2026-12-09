# Plan — Full-Plan Phases 2 to 5

Read by `plan` only when it reaches this part of the run. Links to `#…` anchors not
defined here point into the skill's own SKILL.md.

## PHASE 2: DEEP ANALYSIS

**Goal:** a full mental model before generating any output.

### 2.1 Read the specification

Read the entire `$ARGUMENTS` file.

### 2.2 (Increment / Continue) read existing context

Groups 1–3 are independent — issue them as **one parallel tool-call message** (batched
Reads + Globs), never three sequential rounds:

1. **Global architecture + feature docs** — `overview.md`, `tech-stack.md`,
   `folder-structure.md`, `_shared.md`, and the `_ck-code/docs/architecture/README.md` index (its
   Feature Documents table). Open a full
   `features/<slug>/index.md` only for a feature the new work directly integrates with.
2. **Existing plans** — read `_ck-code/tasks/EPICS_INDEX.md` (one row per epic, every plan),
   then the `ROADMAP.md` and `EPIC.md` files it points at, to learn what is planned.
3. **The codebase** — Glob to see which planned components already exist as source, so
   you plan only what is not built.

This prevents duplicating stories, planning already-implemented work, or conflicting
with the existing architecture.

### 2.3 Find unplanned design work (replaces the design ledger)

Read the feature docs' frontmatter to find work that has been **designed but not yet
planned**: a `_ck-code/docs/architecture/features/<slug>/index.md` whose frontmatter carries
`design: pending`. Those are the authoritative features to plan in this run — each
`slug` points to the feature doc to plan from. In Phase 5.5 you flip them to
`design: planned`. If no feature docs exist (design has not run), fall back to the
spec alone.

```bash
grep -rl 'design: pending' _ck-code/docs/architecture/features/*/index.md 2>/dev/null
```

### 2.4 Extract core dimensions

Use extended thinking (ultrathink) for **genuine** ambiguities only — where the spec or
`_ck-code/docs/architecture/` already answers something, reuse that answer. Extract:

- **PROJECT IDENTITY** — name (slug: lowercase, hyphens), one-line description, problem, users.
- **ARCHITECTURE** — system shape, components/sub-systems, data flow, external integrations.
- **TECH STACK** — languages/frameworks per component, build tools, package managers, datastores, protocols, deploy targets.
- **FEATURES & REQUIREMENTS** — functional (explicit + implied), non-functional (perf, security, latency), API surface.
- **PHASES / ROADMAP** (if specified) — phased rollout, MVP vs. future scope, priorities.
- **USER-VISIBLE SURFACE** — the entry point a human can exercise once the app runs (web
  route or screen, mobile screen, CLI command, HTTP endpoint) plus the stack command that
  starts it. Answer `none` for a library, daemon, or pure-API project with no human-facing
  surface — that answer is what switches 3.1 to foundation-first ordering.

### 2.5 Parallel domain analysis (fan-out decision — make it before analysing)

Count the genuinely independent components 2.4 surfaced, then announce the branch:

- **≥3 independent components** → fix PROJECT IDENTITY (2.4) first so slugs stay
  consistent, then dispatch one **read-only** `general-purpose` Agent per component
  following the investigation variant in
  [`subagent-fanout.md`](../../../references/subagent-fanout.md) (`model: haiku`). Each
  returns an analysis brief (features, requirements, tech stack, intra-domain deps) and
  writes nothing to `_ck-code/tasks/`. Merge the briefs here.
- **<3, or components tightly coupled** → analyse inline; say so in one line.

Either way, **all** cross-domain dependency mapping stays yours in 2.7 — never a subagent's.

### 2.6 Research tech stack (when beneficial)

Only for unfamiliar or rapidly-evolving frameworks the spec references, dispatch one
`ck-code:researcher` with a numbered question per framework (current best practices, version
considerations, standard project structure) — never look them up in this context
([cheap delegates](../../../references/subagent-fanout.md#cheap-delegates--the-main-agent-never-explores-or-researches)).

### 2.7 Identify dependencies & complexity

Map: which components depend on which (build order); shared artifacts (proto files,
shared types, config schemas); integration points needing multiple components; and
high-risk / high-complexity areas.

---

## PHASE 3: EPIC & STORY STRUCTURING

### 3.1 Define epics

Open a new epic only for a **distinct milestone or a hard dependency boundary** — the
fewest epics that cleanly separate deliverables. Group cohesive work that shares a
milestone under one epic; never create an epic that marks neither a milestone nor a
boundary — fold it into an existing one.

Each epic: a coherent deliverable chunk, numbered sequentially, a short descriptive slug.
**Set the epic slug to match its feature-doc slug** so the generated `EPICS_INDEX.md`
links its `Docs` cell.

**Epic numbers are unique across the whole project, never per-folder** — and across every
branch and every clone, not just this checkout. A plan still in a PR, or on a teammate's
machine, is invisible to the working tree, so never number from the local folders. Take a
provisional first number — in **every** mode, including a brand-new plan folder — then
number consecutively from there:

```bash
ck-epic next
```

It prints the next free number (zero-padded): the maximum over this working tree, every
local and remote-tracking branch, and every number reserved on the remote, after one
fetch. It reserves nothing — numbers are taken only after **Proceed** (5.1), so an
Adjust or Cancel burns none. A `ck-epic: WARN` line means the remote could not be
consulted; relay it and continue — it never blocks. Run it **once**, at the start of 3.1.

Never restart at `01` because the folder is new: two plans owning epic `01` make every
`EE-SS` ambiguous, and `build --epic NN`, `blocked_by` and the `epic/<NN>-*` branch glob
then resolve to whichever plan they reach first. See
[`data-model.md`](../../../references/data-model.md#epic-and-story-numbers-are-globally-unique).

- **Cross-references:** when a story depends on existing plan/code, reference it
  explicitly (e.g. `blocked_by` an existing story ID, or a note citing the source file).
  A globally unique ID means `blocked_by` may name a story in **another plan** — use it
  when the dependency is real rather than duplicating the work.

**Ordering — demo-first (default).** The measure of a good ordering is **how many epics
must be built before a human can run the app and click something** — drive that number to
**one**. Epic count itself is unconstrained: open as many epics as distinct milestones and
hard boundaries call for (3.1 above), but the *first* one built must make the app
testable, and every one after it must leave the app runnable with something new to
exercise. Never plan a layer that nothing can reach. Using the user-visible surface from
2.4:

1. **Walking skeleton — always the first epic built.** It makes the app *run* and its
   primary surface render real-looking output from fixtures: the stack's `dev`/`start`
   command shows something a human can click or invoke. Only the scaffold that milestone
   needs — no speculative infrastructure, and **no epic before it** (no "setup", "core
   models" or "API foundation" epic that ships nothing a human can see).
2. **Surface epics** — each feature's UI/CLI/endpoint next, reading through **one typed seam
   per feature** (a single adapter or service module returning fixtures), never mocks
   scattered through components. The surface story owns the seam's contract file and lists
   it in `files`. Each of these epics is demoable on its own the moment it merges.
3. **Backend epics** — implement the seams the surface already consumes, one slice at a
   time. The surface code does not change; only the seam's implementation swaps from fixture
   to real, so each backend epic is demoed by re-running the click path that already exists.
4. The mandatory Integration & E2E epic (3.6) closes the plan.

Within a step: no-dependency epics before dependents, and respect explicit spec phases.
An epic that, once merged, leaves nothing new for a human to run is mis-ordered or
mis-cut — move its surface forward or fold it into the epic that makes it visible.

**Headless projects** (surface `none` in 2.4 — library, daemon, pure API): say so in one
line and order foundation-first instead — shared/core code, then feature code, then
integration. There is no demo to bring forward, and the API *is* the surface, so its
stories' human check is the automated contract test, not a REST console.

**Override** demo-first only for a hard constraint the spec states (an external contract to
conform to, a migration that must land first) — name the constraint in `ROADMAP.md`. Never
override because backend-first feels tidier.

### 3.2 Define stories

**One story = one agent dispatch.** A single `build` session — or one PARALLEL MODE
sub-agent — implements it end-to-end (red → green → refactor → QA → commit) within its
budget. An oversized story stalls mid-build and forces a costly recovery pass.

Each story: exactly one cohesive concern (a feature, component, or vertical slice);
sized **S or M only**; numbered sequentially within its epic (`01`, `02`, …) with a
short slug; clear testable acceptance criteria and a `files` list.

**Observable from the surface — every story, every layer.** Every story carries at least
one acceptance criterion a human checks by running the app through the surface the plan
has already built — a route renders, a command prints, a click path completes — not only a
passing unit test. A backend story inherits the click path of the surface story whose seam
it replaces: its human-check criterion is "the same path as EE-SS now shows real data and
the fixture path is gone", never "`POST /api/x` returns 201". A criterion that can only be
checked with a manual API client (Postman, curl, a REST console) is a planning defect —
either the surface that exercises it belongs in an earlier epic, or the check belongs in the
story's automated tests, which may hit the API directly. Manual verification is
click-and-look; only the test suite talks to the API by hand.

**Replicated screens.** When a feature doc lists `S-NN` screens from a
`_ck-code/docs/replica/<slug>/REPLICA.md`, every screen gets at least one story whose acceptance
criteria cite it, and the first UI story materializes the replica's `## Tokens`
([`replicate.md` § Planning from a replica](../../../references/replicate.md#planning-from-a-replica)).
A screen left without a story is named in the Phase 6 summary.

**Sizing rubric (S or M only, single-dispatch):**

- **M** — a self-contained concern (one feature, component, or vertical slice with real logic). The default.
- **S** — a small focused change. Fold a trivial S (a lone config or type file) into the M story that consumes it.
- **L / XL** — never plan one. Split at a natural seam (interface vs. implementation,
  per-endpoint, per-component) **even when the parts are coupled**, and order the pieces
  with `blocked_by`. `## Implementation Tasks` (3.4) carries the precision a bigger story
  would have held.

**Always split** when the work exceeds one dispatch, **or** the pieces are independent
and parallelizable, **or** there is a hard dependency boundary (one part must merge and
stabilize before the next), **or** the concerns are unrelated.

### 3.3 Consolidation pass

Before presenting, merge only genuine redundancy — **never merge past one dispatch** (3.2):

- Standalone **S** stories → fold into the story that consumes them.
- Two stories that are truly the same concern on the same files → merge **only if the
  result still fits one dispatch**; else keep them split.
- An epic left with a single story → fold it upward and drop the epic, unless it marks a
  distinct milestone or dependency boundary.

### 3.4 Break each story into tasks

Decompose every story into an ordered list of concrete **implementation tasks** — each
one verifiable action toward its acceptance criteria (e.g. "define the `X` interface",
"implement `Y` against it", "wire `Y` into the handler"). These populate the story's
`## Implementation Tasks` section.

- Tasks are **story-specific**, never generic TDD phases (not "write tests / implement / refactor / QA").
- Order so each builds on the previous; the final task completes the last acceptance criterion.
- Right altitude: a handful of meaningful steps. **> ~8 tasks means the story is too big — split it** (3.2).
- Every acceptance criterion must be reachable by following the task list end to end.

### 3.5 Map story dependencies

For each story, identify blockers (must-complete-first story IDs → `blocked_by`),
parallel-safe siblings, and cross-epic dependencies.

**Every stub is owned.** A surface story that introduces a fixture-backed seam (3.1) is
only plannable alongside the backend story that replaces it. That later story `blocked_by`s
the surface story, and its acceptance criteria state that the surface works **unchanged**
against the real implementation and the fixture path is gone. Record the pair in the
roadmap's Stub Ledger (5.6). A seam with no replacing story in this plan is a mock shipped to production —
plan the replacement or drop the stub.

### 3.6 Mandatory final Integration & E2E epic

**Every plan run ends with a dedicated final epic that validates the whole plan's scope
end-to-end** — no plan is complete without it. Add it as this run's **last**
epic, regardless of mode — which, since 3.1 allocates from the project-wide maximum, is
also the highest-numbered epic in the project:

- **New Project:** covers the whole project end-to-end.
- **Increment:** covers the new work end-to-end, including its integration points with
  what already exists.
- **Continue:** a new final Integration & E2E epic for the appended scope only; do not
  touch the prior plan's epics.

Rules:

- Slug it `integration-e2e` (`NN_integration-e2e`); its Goal states the end-to-end behavior proved.
- `blocked_by` every prior epic's terminal stories — it runs only after the pieces exist,
  so it is last in the roadmap and never a parallel candidate alongside the work it verifies.
- Its stories **exercise real user journeys through the entry point a human uses** (the UI
  click path, the CLI command — the raw API only for a headless project or a message-bus
  seam no surface reaches), asserting cross-component behavior and the seams from 2.7 —
  not more unit tests, and never a manual API-client walkthrough.
- **3–5 critical journeys for the whole plan**, never one per story or per edge case: each is the
  path of a `must` requirement a user would notice broken first (sign in, the core
  create-and-see flow, checkout). Edge and error cases belong to the unit tests of the logic
  that has them ([test-craft.md](../../../references/test-craft.md#which-criteria-get-a-test)).
- **Each E2E story is still S or M, one dispatch** (3.2). When the journeys exceed one
  dispatch, split by journey — never one oversized E2E story.
- Its specs are heavy ([heavy-tests.md](../../../references/heavy-tests.md)): one spec file per journey, so
  the story can run its own file alone and the rest wait for the PR.
- Give each an ordered `## Implementation Tasks` list: set up fixtures → drive the flow → assert observable outcomes.

Do not fold this into another epic, and do not skip it because "the stories already
have tests" — those are per-slice; this epic is the whole-plan guarantee.

---

## PHASE 4: CONFIRM

Present the planned structure (no files written yet) using
[roadmap-format.md#phase-4-plan-confirmation-format](roadmap-format.md#phase-4-plan-confirmation-format),
then gate with **one** `AskUserQuestion` call. New Project and Increment create a plan, so
they carry a second question in the **same** call — the plan's integration level, asked
once, here, and never again by any skill:

1. "Proceed with generating this plan?" — **Proceed** / **Adjust** / **Cancel**.
2. "How should this plan's work be reviewed?" (new plan folder only):
   - **story** — each story its own PR into the trunk (Recommended for small plans)
   - **epic** — stories merge into `epic/NN-<slug>`, one PR per epic
   - **plan** — epics merge into the plan branch, one PR for the whole plan

- **Adjust** → ask what to change, loop back to Phase 3.
- **Cancel** → stop, write nothing.
- **Proceed** → Phase 5, carrying the level for 5.2.

Continue mode asks only question 1: the plan it extends already has a level
(`/ck-code:config integration` changes it).

---

## PHASE 5: GENERATE FILES

### 5.1 Directory structure

Use today's date for `YYYY-MM-DD` (ISO 8601). A new plan folder is
`_ck-code/tasks/YYYY-MM-DD_<slug>/` in every mode — no prefix. Layouts per mode:
[examples.md](examples.md) (New Project / Increment / Continue).

**Reserve the epic numbers before writing any file** — this run's epic count, for the plan
folder being written:

```bash
ck-epic reserve <epic-count> _ck-code/tasks/<plan>
```

It pushes one hidden ref per number (`refs/ck-code/epics/<NN>`) to the remote in a single
atomic, create-only push, and prints the first number of the reserved consecutive range.
When a teammate reserved the same numbers meanwhile it retries with the next free ones on
its own, so the printed first number can be **higher than 3.1's**. When it is, shift every
epic number of this run by the difference — folder names, `epic:`, story `id:`s, and
`blocked_by` entries that name this run's own stories — before the first write; nothing
has been written yet, so the shift is free. Never write an epic folder under a number
`ck-epic reserve` did not print. A `ck-epic: WARN … NOT reserved` line (no remote, offline,
host refusing the refs) still prints a usable number: relay the WARN in the Phase 6
summary with "push this plan soon" and continue.

### 5.2 Overview — the plan record

Write `OVERVIEW.md` from [templates.md](templates.md#overview-template): the
frontmatter record (`slug`, `title`, then `integration`, `branch`, `issue`, `pr`,
`delivery` left empty) and the prose body. Then record the level Phase 4 chose, through its
one writer:

```bash
ck-plan set _ck-code/tasks/<plan> integration=<story|epic|plan>
```

At `plan` it also records `branch: plan/<slug>`. Never type the record's values by hand
after the template is written. Continue mode leaves `OVERVIEW.md` untouched.

### 5.3 EPIC.md (per epic) — with frontmatter, no story table

Write `epics/NN_<slug>/EPIC.md` from
[templates.md#epic-template](templates.md#epic-template). Its frontmatter is
**seven keys, always all seven**: `epic`, `slug`, `title`, `description` filled in here, and
`issue`, `pr`, `delivery` present but **left empty** for `plan --publish`, `ship` and
`ck-project sync` to fill. There is **no `integration:` key** — the level is the plan's.
The generator reads `description` for the `EPICS_INDEX.md` cell. There is **no
`## Stories` table**: the story list is generated into `STORIES_INDEX.md`. Keep the
`## Dependencies` section: it records *why* an epic waits on another, which `blocked_by`
cannot.

### 5.4 Story files (per story) — with frontmatter + Implementation Tasks

Each story file is one independent artifact, fully decided in Phase 3, so **count the
confirmed stories and pick the branch before writing the first one** — announce it in one
line (`Fan-out: 6 stories ≥ 3 → dispatching 6 agents.`):

- **≥3 stories** → dispatch one `general-purpose` Agent per story per the artifact variant
  in [`subagent-fanout.md`](../../../references/subagent-fanout.md) (`model: sonnet`), all in
  a single message. Give each: its full Phase 3 breakdown (title, size, criteria, tasks,
  `blocked_by`, `files`), the template reference, and its exact output path; it writes
  exactly one `stories/SS_<slug>.md` and nothing else. On collection verify every story
  landed, rewriting any missing unit inline.
- **<3 stories** → write them inline.

The content is identical on both branches: `epics/NN_<slug>/stories/SS_<story-slug>.md`
from [templates.md#story-template](templates.md#story-template). Frontmatter is
the source of truth: `id`, `title`, `epic`, `status: todo`, `size` (`S`/`M`), `blocked_by`
(inline `[…]` or `[]`), `files` (inline `[…]` or `[]`), and `issue:` / `pr:` / `delivery:` /
`prior_status:` all empty — `plan --publish`, `ship`, `ck-project sync` and `build`/`fix` fill them later.
Body keeps `## Description`, `## Acceptance Criteria`, `## Implementation Tasks`,
`## Technical Notes`.

The overview (5.2) and every `EPIC.md` (5.3) are orchestrator-owned and already written
before dispatch; 5.5–5.7 also stay with the orchestrator, after collection.

### 5.5 Flip design flag (pending → planned)

For each feature this plan now covers, set its feature-doc frontmatter from
`design: pending` to `design: planned` (Edit `_ck-code/docs/architecture/features/<slug>/index.md`).
Match by `slug`. Leave unplanned features untouched. Skip silently if no feature doc
exists. This is what makes "what still needs planning?" a cheap frontmatter lookup next run.

### 5.6 ROADMAP.md

Write from [roadmap-format.md#roadmapmd-template](roadmap-format.md#roadmapmd-template).
Fill the **Stub Ledger** with one row per seam recorded in 3.5, and state which epic first
yields a runnable demo. Continue mode: update the existing roadmap to include the new epics,
appending Stub Ledger rows rather than replacing existing ones.

### 5.7 Regenerate the views (never hand-write, never commit)

After all story + epic files are written, regenerate `STORIES_INDEX.md` and
`EPICS_INDEX.md` from frontmatter — never write or cell-edit them by hand:

```bash
ck-index
```

The views are disposable: gitignored (`ck-index` writes `_ck-code/tasks/.gitignore` when it is
missing), regenerated on every read, and never staged or committed. It picks up the new
plan, the epic descriptions, and the `Docs` cells automatically.
