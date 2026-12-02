---
name: design
description: Use when turning a project spec or feature description into feature-scoped architecture docs, when an existing website, app or CLI should be copied (`replicate <source>`), or when maintaining those docs — `optimize` (dedup into _shared.md), `sync` (scaffold missing feature docs), or `ds [link]` (link or refresh a Claude Design project or Figma file, create one in Figma, preview it). Argument is a spec path, or `replicate`/`optimize`/`sync`/`ds`. Runs before `plan`.
argument-hint: "[path-to-spec | replicate <url|app|cli cmd|path> | optimize | sync | ds [claude.ai/design, claude.ai/artifact or figma.com URL | figma | preview]]"
effort: high
allowed-tools: Bash(ck-bootstrap*) Bash(ck-index*) Bash(awk*) Bash(git ls-files*) Bash(git status*) Bash(git mv*) Bash(mkdir*) Bash(cp*) Bash(date*) Bash(shasum*) Bash(find*) Bash(grep*) Bash(ls*) Bash(sort*) Bash(xargs*) Bash(pbcopy*) Bash(wl-copy*) Bash(xclip*) Bash(ck-replicate*) DesignSync Artifact Skill
---

# Design — Architecture Documenter & Maintainer

Turn a specification into **feature-scoped** architecture documentation ready for
development, and keep that documentation cheap to read as the project grows.

The architecture is a few **global** docs (overview, folder-structure, tech-stack,
`_shared.md`, configuration, dev-guide) plus one **self-contained feature doc** per
feature at `_ck-code/docs/architecture/features/<slug>/index.md`. Each feature doc carries
frontmatter `slug: <slug>` and `design: pending`; a later `build`/`fix` story routes to
the one doc it needs. There are **no journal/delta docs, no `DESIGN_LEDGER.md`, and no
layer docs** (`components.md`, `api-contracts.md`, `database-schema.md`, `data-flow.md`) —
git is the design history, the `design:` flag (which `plan` flips to `planned`) is the
whole design→plan bridge, and every layer's content lives in the feature doc that owns it.

**Six modes** (chosen by `$ARGUMENTS`):

- **New Project** (spec path, or empty) — generate global docs + one feature doc per feature.
- **Feature** (spec path, docs already exist) — add or extend one feature doc, globals kept consistent.
- **optimize** (maintenance) — measure per-doc tokens, dedup repeated content into `_shared.md`.
- **sync** (maintenance) — scaffold feature docs for epics in `EPICS_INDEX` that lack one.
- **ds** (optional) — link a Claude Design project or a Figma file, from a pasted
  `claude.ai/design` or `figma.com` URL or by picking one, and refresh its git-tracked cache;
  `ds figma` draws the brief in a new Figma file; `ds preview` opens the cached design in a
  browser.
- **replicate** — capture an existing app (website, Electron, macOS, Android, iOS, CLI, source
  tree or screenshots) into `_ck-code/docs/replica/<slug>/REPLICA.md`, then design from it.

## ROUTING CHECK (do first)

This skill turns a spec into **architecture docs** (before `plan`) and maintains them.
If the request is actually something else, STOP and recommend the better skill:

- No stakeholder spec yet and you want one → `/ck-code:spec` (first)
- An existing codebase with no spec and no `_ck-code/docs/architecture/`, to be documented as it is built → `/ck-code:init`
- Breaking work into epics/stories → `/ck-code:plan` (design comes first)
- Project is on an older layout (v6 or earlier: committed views, `PROJECT_OVERVIEW.md`, nested team skills, layer/flat docs) → `/ck-code:migrate`

Full matrix: [`workflow-map.md`](../../references/workflow-map.md#misuse-redirects--am-i-the-right-skill).
**Next step after this skill:** `/ck-code:team`.

**Reuse-first:** read the existing docs & spec first, reuse before rebuilding, and design the
simplest thing that meets the requirement — see [`reuse-first.md`](../../references/reuse-first.md).

---

## PROGRESS TRACKING

Open a task list as the **first action of Phase 0** — one task per phase (`TaskCreate`;
`TodoWrite` only where the session has no `TaskCreate`) this run will
actually execute — then flip each to `in_progress` when it starts and `completed` when its
gate passes. Drop a phase that mode routing skips; never leave it pending. A long run's only
view into where it is comes from this list, so update it as you go and never batch the
updates to the end.

## PHASE 0: VERSION GATE (hard gate, inline)

The stamp is injected at skill-load time — **do not spend a `Read` on it**:

Layout stamp: !`cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" && cat _ck-code/tasks/VERSION.md 2>/dev/null || cat tasks/VERSION.md 2>/dev/null || ls _ck-code-lite/tasks/PLAN.md tasks/PLAN.md 2>/dev/null | head -n 1 | sed 's/^/LITE — /' | grep . || echo "ABSENT — no _ck-code/tasks/VERSION.md"`

Reads `layout: v8` → **PASS**, proceed. Anything else (including `ABSENT`) → run the
shared [version gate](../../references/version-gate.md) (HARD GATE) — it detects an older
or newer layout, offers `/ck-code:migrate` for an older one, or a plugin update for a newer
one (never migrate a newer layout), and stamps. Never read or write project state before
this PASSes.

`LITE — …PLAN.md` → a ck-code-lite project, so the wrong plugin, not an old layout:
[redirect to ck-code-lite](../../references/version-gate.md#lite--redirect-to-ck-code-lite) —
print its `↪` line, run `ck-code-lite:design <url>` for `ds [url]` (`ck-code-lite:design preview` for `ds preview`, `ck-code-lite:design figma` for `ds figma`), `ck-code-lite:start <spec>` for a spec path (`optimize`/`sync` → the BLOCK instead), and **stop**. Never offer to run `/ck-code:migrate` for it.

Applies in ALL modes, and runs **once, in the orchestrator** — never inside a fan-out subagent.

---

## MODE ROUTING

Read `$ARGUMENTS`:

- `optimize` → go to **PHASE O** (skip the design flow).
- `sync` → go to **PHASE S** (skip the design flow).
- `ds` (alone, or followed by a link) → go to **PHASE DS** (skip the design flow).
- `replicate` (alone, or followed by a source) → go to **PHASE R**; it ends by handing its
  `REPLICA.md` to the design flow as the spec.
- a spec path, or empty → the **design flow** below (New Project / Feature).

A maintenance mode is a hard scope — never run `optimize`/`sync`/`ds` work in a design run, or
vice versa.

---

## INPUT (design flow)

Spec file path comes from `$ARGUMENTS`.

**If empty:** discover the spec instead of asking for a path — never make the user retype
a path `/ck-code:spec` just wrote. One probe:

```bash
find _ck-code/docs/specs -mindepth 2 -maxdepth 2 -name .metadata.json 2>/dev/null | sort -r \
  | xargs grep -l '"status": *"ready-for-design"' 2>/dev/null
```

1. **`_ck-code/docs/specs/*/spec.md` whose `.metadata.json` `status` is `ready-for-design`**, newest
   folder first (the `YYYY-MM-DD_` prefix sorts by date). Exactly one → use it and say so in
   one line. Several → one `AskUserQuestion` listing them (newest first, the newest marked
   Recommended).
2. **None ready** → the legacy paths `docs/specifications.md`, `docs/spec.md`, `SPEC.md`,
   `docs/requirements.md`. Found → confirm with the user.
3. **Nothing** → ask whether to (A) give a path, (B) write a stakeholder spec first with
   `/ck-code:spec`, or (C) be guided through creating one from scratch. A `draft` spec is
   named in that question as still under review, never picked silently.

**If the file does not exist:** tell the user and ask for the correct path.

---

## EFFORT (design flow)

This skill pins `effort: high`: up to the full 5 Q&A rounds, research every named
technology via context7, and deep component/data-flow detail plus cross-cutting concerns
(scaling, failure modes, observability) in each doc. Depth never means length — the
size budget in CONTENT SHAPE below still binds.

---

## MODE DETECTION (New Project vs Feature)

Both probes below are independent — run them in **one parallel tool-call message** (or a
single batched Bash probe), never two round-trips:

1. Glob `_ck-code/docs/architecture/` — does it exist with files?
2. Check `_ck-code/tasks/` for prior plans, and the codebase for source beyond docs.

```
IF _ck-code/docs/architecture/ exists AND has files → FEATURE MODE
ELSE                                        → NEW PROJECT MODE
```

**Feature Mode entry:** present the existing-project **AskUserQuestion** gate (options
ADD FEATURE / FULL REFRESH / DIFFERENT PROJECT) from
[references/qna-examples.md](references/qna-examples.md) and branch:

- **ADD FEATURE:** read the architecture context per Phase 1.1b (globals + README index
  only — NOT every feature doc), read the spec, ask what feature to add, continue Phase 1
  feature-scoped.
- **FULL REFRESH:** rewrites every global doc, so it needs a **clean tree and a backup**,
  in that order:

  1. Run `git status --porcelain`. **Non-empty → STOP** and tell the user to commit or
     stash first; git is the only way back from a refresh, so a dirty tree makes the run
     unrevertable. Never refresh on a dirty tree.
  2. Back the current docs up to a **second-resolution** timestamped sibling, and refuse
     rather than write into a path that already exists:

     ```bash
     BACKUP="_ck-code/docs/architecture.backup-$(date +%Y-%m-%d_%H%M%S)"
     if [ -e "$BACKUP" ]; then echo "refusing: $BACKUP already exists"; else cp -r _ck-code/docs/architecture "$BACKUP"; fi
     ```

     `%Y-%m-%d_%H%M%S` (not a bare date) is what keeps two refreshes on the same day from
     landing on one path. If the `refusing:` line prints, STOP and report it — never merge
     a refresh into an existing backup.
  3. Then proceed as New Project Mode, naming the backup path in the Phase 4 summary.
- **DIFFERENT PROJECT:** proceed as New Project Mode.

---

## PHASE 1: READ & ASSESS THE SPECIFICATION

### 1.1 Read the Specification

Read the entire file. If it is non-English, process it in its original language but
produce all output in English.

### 1.1b (Feature Mode) Read Existing Architecture Context

BEFORE assessing coverage, token-frugally. Steps 1–2 are independent — issue the global-doc
Reads and the source Glob in **one parallel tool-call message**:

1. Read the global docs (`overview.md`, `tech-stack.md`, `folder-structure.md`,
   `_shared.md`) and the `README.md` index — **NOT** every feature doc. From the index,
   read only the feature doc(s) the new feature will integrate with.
2. Read existing source structure with Glob.
3. Build a model of what exists and what the new feature must integrate with.

New feature docs must be consistent with the existing architecture.

### 1.2 Assess Coverage

Score each of these 12 dimensions as CLEAR / PARTIAL / MISSING. A dimension the spec or an
existing doc already answers is CLEAR — reuse that answer; never manufacture a gap to fill:

Project vision & goals · Target users · System architecture · Folder structure · Tech stack & versions · Component breakdown · Data flow · API contracts · Database schema · Configuration · Build & run instructions · Non-functional requirements

### 1.3 Present Assessment

Show the coverage table, then ask — via **AskUserQuestion** (Start Q&A / Skip) — whether to
begin refinement. For the exact table block see
[references/qna-examples.md](references/qna-examples.md). On Skip, jump to Phase 3 and
generate using only what is available, marking gaps `[TO BE DEFINED]`.

---

## PHASE 2: CONVERSATIONAL REFINEMENT

Fill gaps and clarify ambiguities through adaptive questioning.

- Ask **2-3 questions per round** maximum; start with the highest-impact MISSING dimensions.
- For PARTIAL dimensions, target the vague parts. For CLEAR ones, do not re-ask — confirm and reuse.

### Question Sets

- **Feature Mode:** use the feature-scoped set (Scope & Integration, Architecture,
  Boundaries). Map impact into the **single feature doc** `features/<slug>/index.md`: new
  endpoints → `## API`, new tables → `## Data`, new components → `## Components`, new flows
  → `## Flows`. Truly cross-cutting infra (shared auth, base tables) goes in `_shared.md`
  and is linked from the feature doc.
- **New Project Mode:** use the priority-ordered bank (Architecture & Components → Tech
  Stack → Data Flow & APIs → Database & State → Configuration → Build & Run →
  Non-Functional).

**Design-first offer (New Project Mode only, at most once per project).** A UI project is
designed before it is built ([`design-system.md` § Design
first](../../references/design-system.md#design-first)). Offer only when the answers so far
put a UI in the stack **and both guards below come back empty** — one probe, run once:

```bash
ls -d _ck-code/docs/architecture/design-system _ck-code/docs/design-brief.md 2>/dev/null
find _ck-code/docs/specs -maxdepth 2 -name .metadata.json -exec grep -ho '"status": *"\(none\|awaiting-link\|linked\)"' {} + 2>/dev/null
```

- Any output from the first line → a design system is already cached, or a brief is already
  waiting on the user. Do not offer.
- Any output from the second → some spec already carries a `designSystem.status`, so the
  question has already been answered for this project. **`none` counts**: a decline is a
  decision, not a gap to re-fill ([`design-system.md` § Pending
  link](../../references/design-system.md#pending-link) — *never re-offer*). Do not offer.

When it does run, append the design-system option to an existing question round — never as
a standalone prompt, never in Feature Mode. Wording:
[references/qna-examples.md](references/qna-examples.md) § Design system offer.

**Apply the answer** after Phase 3 completes (the architecture docs exist first, so the brief
and the cache both draw on them):

- **Design first** (recommended) → write the brief from
  [`design-brief.md`](../spec/references/design-brief.md), deriving every section from the
  refined answers and the docs just written: into the spec folder when this run's argument was
  a `_ck-code/docs/specs/*_<slug>/` spec (stamp `designSystem.status: "awaiting-link"` with that
  `briefPath`), else to `_ck-code/docs/design-brief.md` — the file is then the pending marker. Copy it
  to the clipboard (`pbcopy`, else `wl-copy`, else `xclip -selection clipboard`, best-effort)
  and print spec PHASE 5.3's three-line hand-off. Never call `DesignSync` for it.
- **Link one I have** → with a spec folder set `designSystem.status: "awaiting-link"`,
  `briefPath: null`; then run [PHASE DS](#phase-ds-claude-design-system-optional), whose
  step 3 closes that `awaiting-link` to `linked`.
- **Skip** → with a spec folder set `designSystem.status: "none"`, the other four sub-keys
  `null`. Without one nothing is written — the offer cannot recur, because a second design run
  is Feature Mode.

Either way, re-emit the whole file in the canonical key order from
[`templates.md`](../spec/references/templates.md#write-procedure) — never a text patch. With
no spec folder, `_ck-code/docs/design-brief.md` and the `design-system/` directory are the guards,
which is correct.

Full wording of every question and the CLEAR/PARTIAL confirmation phrasing:
[references/qna-examples.md](references/qna-examples.md).

### Research During Refinement

When the user names specific technologies, dispatch one `ck-code:researcher` with a numbered
question per technology (current structure conventions, recommended config patterns) and read
its `RESEARCH:` block — never look them up in this context ([cheap delegates](../../references/subagent-fanout.md#cheap-delegates--the-main-agent-never-explores-or-researches)).

### Refinement Loop

After each round: summarize what was learned, check remaining gaps, ask the next round if
any. Maximum **5 rounds**; then generate, marking remaining gaps `[TO BE DEFINED]`.

---

## PHASE 3: GENERATE ARCHITECTURE DOCUMENTATION

### 3.1 Confirm Before Writing

Present the pre-generation plan (New Project vs Feature content) and confirm via
**AskUserQuestion** (Proceed / Adjust / Cancel). For the exact blocks see
[references/qna-examples.md](references/qna-examples.md).

### 3.2 Create Directory

```bash
mkdir -p _ck-code/docs/architecture
```

### (Feature Mode) Update Strategy

1. **Never delete or overwrite existing content.** Only add or extend.
2. **One feature = one doc.** Write/extend `_ck-code/docs/architecture/features/<slug>/index.md`
   from the Feature Doc template (`mkdir -p` the `<slug>/` folder first). New feature →
   Write the file with frontmatter `slug: <slug>` + `design: pending`; existing feature →
   Read it, Edit the relevant section, and set its frontmatter `design: pending` (design
   changed, so it is unplanned again until `plan` re-flips it). The `<slug>` matches the
   planned epic slug so the generated `EPICS_INDEX.Docs` routes to it.
3. **Cross-cutting only** goes in `_shared.md`: infra 2+ features reuse — add it there and
   link it from the feature doc's `## Shared dependencies`; never duplicate it into the doc.
4. **README.md index:** add the new feature doc to the Feature Documents table.

### 3.3 – 3.10 Generate Each Architecture Document

Generate the files below in `_ck-code/docs/architecture/`. The exact template for each lives in
[references/architecture-templates.md](references/architecture-templates.md) — use it
verbatim, filling placeholders with project-specific content from the spec and answers.

First identify the **feature list** from the spec (the same features `plan` will turn into
epics). Each becomes one `features/<slug>/index.md` (frontmatter `slug` + `design: pending`).
Then generate:

| Step | File                                                                         | Template section                             |
| ---- | ---------------------------------------------------------------------------- | -------------------------------------------- |
| 3.3  | `README.md` (index)                                                          | README.md (Index)                            |
| 3.4  | `overview.md`                                                                | overview.md                                  |
| 3.5  | `folder-structure.md`                                                        | folder-structure.md                          |
| 3.6  | `tech-stack.md`                                                              | tech-stack.md                                |
| 3.7  | `_shared.md` (cross-cutting infra)                                           | \_shared.md                                  |
| 3.8  | `features/<slug>/index.md` — **one per feature**; take the [3.8a](#38a-feature-doc-dispatch-decision-new-project-mode--decide-before-writing-step-38) dispatch decision **first** | features/&lt;slug&gt;/index.md (Feature Doc) |
| 3.9  | `configuration.md`                                                           | configuration.md                             |
| 3.10 | `dev-guide.md`                                                               | dev-guide.md                                 |

**Feature list note:** derive features from the spec's capability breakdown. Pick a short
`<slug>` per feature (e.g. `roles`, `customer`, `billing`) and reuse it as the epic slug so
`EPICS_INDEX.Docs` lines up. Put a component/table/endpoint in `_shared.md` (not a feature
doc) only when **two or more** features rely on it.

**folder-structure.md note:** see the **Important** note under its template — spec-defined
structure is the base; otherwise propose one from the tech stack.

### 3.8a Feature-doc dispatch decision (New Project Mode — decide before writing step 3.8)

Each `features/<slug>/index.md` is self-contained, so per-feature docs parallelize. On a New
Project run, author the globals AND `_shared.md` (steps 3.3–3.7) **first** so `_shared.md` is
frozen, then count the feature list and announce the branch **before writing any feature
doc** (`Fan-out: 5 features ≥ 3 → dispatching 5 agents.`):

- **≥3 independent features** → dispatch one `general-purpose` Agent per feature following
  [../../references/subagent-fanout.md](../../references/subagent-fanout.md) (artifact
  variant, `model: sonnet`), all in a single message. Pass each agent the frozen
  `_shared.md`, its `<slug>`, its spec slice, and `references/architecture-templates.md`
  (used verbatim); it writes ONLY its own `features/<slug>/` directory, with frontmatter
  `slug` + `design: pending`.
- **<3 features** → write them inline; say so in one line.

The orchestrator writes the shared `README.md` index rows once post-merge (never in a
subagent). Feature Mode extends one doc, so it always stays sequential.

### 3.11 Regenerate the epics index

After feature docs are written, regenerate the local views so `EPICS_INDEX.Docs` picks up
any doc that matches an existing epic slug:

```bash
ck-index
```

At greenfield time there are no epics yet, so the script exits cleanly with nothing to
route; `plan` fills the `Docs` column when it creates the epics. In Feature Mode (epics
already exist) it resolves the new doc's `Docs` cell immediately. Never hand-edit an index.
The views are gitignored and disposable — never stage or commit them.

### 3.12 Close the spec loop (spec-folder input only)

When the spec argument was a `_ck-code/docs/specs/*_<slug>/spec.md` (a `/ck-code:spec` folder —
a sibling `.metadata.json` exists), record the pass back into that metadata: set `status`
to `design-in-progress` and `linkedDesign` to the array of feature-doc folders this run
wrote (e.g. `["_ck-code/docs/architecture/features/<slug>/"]`). Change no other field, rewrite the
whole file in the canonical key order from
[`templates.md`](../spec/references/templates.md#write-procedure) — backfilling any key an
older ck-code left out — and skip this step entirely for any other spec source.

---

## PHASE 4: SUMMARY

Present a final summary block (New Project: created files, gaps remaining, next steps —
Feature: UPDATED/CREATED/UNCHANGED files, impact, next steps). Exact blocks:
[references/qna-examples.md](references/qna-examples.md).

The final next step is `/ck-code:team`, which generates the expert and guide skills from
these docs. Hand off per [`skill-invocation.md`](../../references/skill-invocation.md)
(DIRECT, one question), choosing the argument from what is on disk:

- **No `.claude/skills/expert-*/` yet** → `/ck-code:team`, no arguments.
- **Experts exist and this run wrote or edited `tech-stack.md` or `folder-structure.md`**
  → `/ck-code:team --refresh`. Those two docs are the team's sources; a change to either
  makes the generated skills stale, and `--refresh` regenerates only the stale ones.
- **Experts exist and neither doc changed** → no hand-off; the team is still current. Say
  nothing about it.

Then `/ck-code:plan` reads each feature doc's `design: pending` flag to pick up the unplanned
work this run added and flips it to `planned`.

---

## PHASE O: OPTIMIZE (maintenance)

The token diet. Operates on the existing feature docs + `_shared.md` — never invents
content, only restructures and reports. Dedup rules and the token report format live in
[references/maintenance-playbook.md](references/maintenance-playbook.md).

1. **Detect state (read-only):** Glob `_ck-code/docs/architecture/*.md` and
   `_ck-code/docs/architecture/features/*/index.md`. If `_ck-code/docs/architecture/` does not exist, tell
   the user to run `/ck-code:design` first and stop.
2. **Measure** — report a per-doc token estimate (playbook format) and a total. Count the
   feature docs from step 1 and announce the branch **before measuring the first one**:
   at **≥3 feature docs**, dispatch one **read-only** `general-purpose` Agent per
   `features/<slug>/index.md` (investigation variant, `model: haiku`) per
   [../../references/subagent-fanout.md](../../references/subagent-fanout.md); each returns
   `{token estimate, candidate shared sections}` and writes nothing. Merge here. Below 3
   docs, measure inline. All writes stay sequential in the orchestrator.
3. **Plan the dedup (no writes).** Find content that appears in 2+ feature docs (shared
   components, base tables, common middleware) and build the **hoist plan** — one row per
   block: the docs that hold it, the `_shared.md` heading it would land under, and the lines
   it saves. Keep feature-specific extensions in the feature doc; only the shared core is
   ever a candidate. Write nothing yet: a hoist removes content from a feature doc, so it
   goes through step 4's gate.
4. **Plan the prune, then gate both.** Flag sections that are empty, stale
   `[TO BE DEFINED]`, or duplicate the global docs. Present the **hoist plan (step 3) and
   the prune list together**, then ask **one `AskUserQuestion`** — `Apply both` /
   `Hoists only` / `Prunes only` / `Cancel`. Apply only what the answer covers: a hoist
   moves the canonical copy into `_shared.md` and replaces each occurrence with a link under
   `## Shared dependencies`; a prune removes redundant prose and keeps tables/lists. Nothing
   in either list is written before the answer.
5. **Right-size** — if a feature doc really covers two features, propose a split; on
   confirmation create the second doc + a note for the user to wire the new slug into `plan`.
6. **Reindex** — if any feature doc was created/renamed, run
   `ck-index` and update the `README.md` index.
7. Report before/after token totals per doc and the total saved (playbook format).

---

## PHASE S: SYNC (maintenance)

Bring the doc set into lockstep with `EPICS_INDEX` — the "as the project grows" pass. This
does **not** do layout migration (flat→subfolder, legacy layer docs) — that is `/ck-code:migrate`.

1. **Detect state:** read `_ck-code/tasks/EPICS_INDEX.md`. If missing or lacking the generated
   header, regenerate it (`ck-index`, local only) then read it. If
   `_ck-code/docs/architecture/` does not exist, tell the user to run `/ck-code:design` and stop.
2. For each epic in `EPICS_INDEX`, check whether
   `_ck-code/docs/architecture/features/<slug>/index.md` exists.
3. **Missing** → `mkdir -p features/<slug>/` and scaffold `features/<slug>/index.md` from the
   Feature Doc template (frontmatter `slug`, header + section stubs + a `[TO BE DEFINED]`
   note), using the epic's description for `## Summary`. Set `design:` from whether an epic
   already routes to the slug
   (`find tasks -path '*/epics/*' -name EPIC.md -exec grep -lx 'slug: <slug>' {} +`):
   a match → `design: planned` (the work is already planned; a `pending` stub would make
   `plan` plan it twice); none → `design: pending`. Do NOT invent
   component/API/data detail — leave stubs for a real `design`/`build` pass to fill.
4. **Slug drift** → a feature doc under a different slug than its epic (design used `roles`,
   plan's epic is `role-management`) leaves `EPICS_INDEX.Docs` unresolved. Fix it in three
   steps, confirming with `AskUserQuestion` before renaming whenever the pairing is
   ambiguous (two candidate docs, or two epics claiming one doc):

   ```bash
   git mv _ck-code/docs/architecture/features/roles _ck-code/docs/architecture/features/role-management
   ```

   `git mv`, never copy-then-delete — the doc's history is the design history.

   Then fix the **inbound links**, which are exactly these three places and no others: the
   `_ck-code/docs/architecture/README.md` Feature Documents table row; any other feature doc's
   `## Shared dependencies` entry or prose link pointing at the old folder; and the renamed
   `index.md`'s own `slug:` frontmatter (set it to the epic slug). Its `../../` links to
   `_shared.md` and the globals are unaffected — the folder moved sideways, not deeper.

   Verify with a grep that must come back **empty** before the step is done:

   ```bash
   grep -rn 'features/roles' _ck-code/docs/architecture/ _ck-code/tasks/ 2>/dev/null
   ```

   Any surviving hit is an inbound link the rename missed; fix it and re-run the grep.
5. **Reindex** — run `ck-index` so each generated
   `EPICS_INDEX.Docs` cell resolves to the doc, and update the `README.md` Feature
   Documents table.
6. Report: docs scaffolded, renamed, and any features still lacking real design content (the
   stubs) so the user knows what needs a `/ck-code:design` pass.

---

## PHASE R: REPLICATE AN EXISTING APP

Capture an app the user wants copied and distil it into `_ck-code/docs/replica/<slug>/REPLICA.md` — a
spec the design flow turns into architecture docs, so the plan rebuilds it screen by screen.
[`replicate.md`](../../references/replicate.md) owns the sources, copy policy, pack layout and
template; run them, never restate them.

Everything after `replicate` is the **source**: a URL, an app name or path (`.app`, an
executable, an `.apk`), `cli <command>`, a source-tree path, or screenshot paths.

### R.1 Identify and ask — one round

Match the source to a row of [§ Sources](../../references/replicate.md#sources): an http(s)
URL → web; a macOS `.app` or app name → `ck-replicate mac "<app>" --out _ck-code/docs/replica/<slug> --static-only`,
whose toolkit line routes an Electron app to the `electron` row; a connected phone or an
`.apk` → android; `cli <command>` → cli; a directory with source → source tree; image paths →
screenshots. Announce `Replicate: <source> — <kind> → _ck-code/docs/replica/<slug>/`.

Then **one `AskUserQuestion`, at most 3 questions** (the source too, when `$ARGUMENTS` named none):

1. **Copy policy** — `Own app` / `Reference only` ([§ Copy policy](../../references/replicate.md#copy-policy)). Always asked.
2. **Fidelity** — `Pixel` (Recommended for an own app) / `Structural` (Recommended otherwise).
3. **Scope** (web only) — `Whole site, up to 12 pages` / `Specific sections` (Other → the paths, passed as `--include`).

### R.2 Capture

`mkdir -p _ck-code/docs/replica/<slug>`; append the three ignore lines from
[§ Pack layout](../../references/replicate.md#pack-layout) to `.gitignore` when absent. Web and
Electron → `ck-replicate doctor` first. Run the row's command; snap-per-screen kinds loop as
§ Sources says. Relay each command's last line; on a failure take § Sources' fallback.

### R.3 Distil

Write `REPLICA.md` by [§ REPLICA.md](../../references/replicate.md#replicamd), then print:

```
=== REPLICA READY ===
Source:  <source> (<kind>) · policy <own app|reference only> · fidelity <pixel|structural>
Screens: <n> (S-01 … S-NN) · tokens <n> · components <n> · entities <n>
Gaps:    <n> — listed in REPLICA.md § Gaps
Pack:    _ck-code/docs/replica/<slug>/  (screenshots are git-ignored; REPLICA.md has the recapture command)
```

### R.4 Hand off

One `AskUserQuestion`:

- **Design from it now** (Recommended) → continue into the design flow with
  `_ck-code/docs/replica/<slug>/REPLICA.md` as the spec path; Phase 2's questions start from its
  `## Gaps`, and each feature doc lists the `S-NN` screens it owns
  ([§ Planning from a replica](../../references/replicate.md#planning-from-a-replica)).
- **Write a Claude Design brief first** → the design-first **Design first** answer, with
  `REPLICA.md` as the requirement and its reference screenshots named for the user to attach.
- **Stop here** → print `/ck-code:design _ck-code/docs/replica/<slug>/REPLICA.md`.

---

## PHASE DS: CLAUDE DESIGN SYSTEM (optional)

Link a `claude.ai/design` design system to this project and keep a git-tracked cache of it
current, so `build` reproduces its components exactly. Entirely optional — a project that
never runs this is unaffected by it.

[`design-system.md`](../../references/design-system.md) owns the procedure. Do not restate
its rules here; run them.

Everything after `ds` in `$ARGUMENTS` is the **link** — a `claude.ai/design` URL, a
`claude.ai/artifact/…` or `claude.ai/code/artifact/…` URL (a design moved to claude.ai), a
`figma.com` URL, a bare project uuid, or a project name. Empty means "pick from a list" or
"refresh". Two words are sub-modes instead:

- **`ds preview`** — no `_ck-code/docs/architecture/design-system/` → say so and stop. Otherwise start
  [§ Preview](../../references/design-system.md#preview) with `run_in_background`, relay its URL
  and counts in two lines, say how to stop it, and that a reload shows a later build's shots.
  Nothing else runs.
- **`ds figma`** — create the design in Figma from the newest brief
  (`_ck-code/docs/specs/*/design-brief.md` whose `.metadata.json` reads `awaiting-link`, else
  `_ck-code/docs/design-brief.md`); none → hand off to `/ck-code:spec` to write one, and stop. Then
  [figma.md § Create in Figma](../../references/figma.md#create-in-figma); a file URL coming back
  continues as a Figma link below.

**A `figma.com` link** → [figma.md](../../references/figma.md): probe the tier (§ Tiers) and run
§ Import for it — `mkdir -p _ck-code/docs/architecture/design-system/cards` first, a linked project of
another source pairs or replaces as in step 2 — then steps 3–5 below. No `DesignSync` is needed,
so step 1 is skipped; a cache that is already Figma refreshes by re-running its import with
`figmaSource`. The report adds the tier and names every frame whose rebuild matched under 98 %.

**A claude.ai artifact link** (checked before any uuid in it) →
[§ Link from an artifact](../../references/design-system.md#link-from-an-artifact) —
`mkdir -p _ck-code/docs/architecture/design-system/cards` first, pairing or replacing as in step 2 — then
steps 3–5. It needs `Artifact`, not `DesignSync`, so step 1 is skipped; a cache whose manifest
has `artifactUrl` refreshes from that artifact by § Freshness protocol, never `DesignSync`.

1. **Tool check** (skipped when the cached `manifest.json` has `artifactUrl` — that refresh
   needs `Artifact`). If the `DesignSync` tool is unavailable in this session, print the one
   line from [§ When DesignSync is unavailable](../../references/design-system.md#when-designsync-is-unavailable)
   and STOP cleanly. Never error.
2. **Branch on `_ck-code/docs/architecture/design-system/`:**
   - **Absent, link given** → run
     [§ From a handed-back URL](../../references/design-system.md#from-a-handed-back-url),
     then steps 4–7 of § Linking a project. No picker.
   - **Absent, no link** → run [§ Linking a project](../../references/design-system.md#linking-a-project)
     steps 1–7. `mkdir -p _ck-code/docs/architecture/design-system/cards` before the first write.
   - **Present** → run [§ Freshness protocol](../../references/design-system.md#freshness-protocol)
     from Tier 0. Announce which tier the run started at in one line. A link resolving to a
     **different** `projectId` than the cached one pairs or replaces per
     [§ Design system and design together](../../references/design-system.md#design-system-and-design-together)
     — asked via `AskUserQuestion` before anything is written, since a replace invalidates
     every cached card.
3. **Close every pending link** (first successful link only). Glob
   `_ck-code/docs/specs/*/.metadata.json`; for each whose `designSystem.status` is `awaiting-link`,
   set `status: "linked"`, `projectId`, `projectUrl` (the URL the user supplied, or the
   project's own when picked), and `linkedAt` = today — re-emitting the whole file in the
   canonical key order from
   [`templates.md`](../spec/references/templates.md#write-procedure). Leaving one pending
   makes the session-start reminder fire forever. Say how many specs were closed.
4. **Report** with the DS Sync Report block in
   [references/qna-examples.md](references/qna-examples.md). A Tier-0 stop reports
   `up to date — 1 call` and nothing else.
5. **Next step.** When this run created the cache for the first time, offer via
   `AskUserQuestion` to run `/ck-code:team --regenerate` right now, per
   [`skill-invocation.md`](../../references/skill-invocation.md) — that is what generates
   `guide-design-system` and makes UI stories pick up the fidelity rules automatically. On
   Skip, print the command.

---

## CONTENT SHAPE

Which sections a doc includes (and when to omit one) is a template concern — follow
**Conditional content** in
[references/architecture-templates.md](references/architecture-templates.md).

**Size budget:** a feature doc is a lookup sheet a story reads before building, not a
spec — target **≤ 250 lines**; `_shared.md` **≤ 150**. Spend lines on contracts
(components, API shapes, data, flows) and cut narrative; a doc that cannot fit is covering
two features (split it — `optimize` step 5) or restating globals/`_shared.md` (link
instead). Every line here is re-read by every story that touches the feature.

---

## RULES

- **Never search the codebase or research a technology in this context** — `ck-code:context-scout` and `ck-code:researcher` (haiku, low effort) do it and return a compact brief ([cheap delegates](../../references/subagent-fanout.md#cheap-delegates--the-main-agent-never-explores-or-researches)).
- **Never modify the original specification file** — it is read-only input.
- **Never capture an app the user did not name, or get around a sign-in or bot block** — and under
  `Reference only`, never copy its logo, name, imagery or copy ([`replicate.md`](../../references/replicate.md#copy-policy)).
- **Never write the feature docs inline when ≥3 features are in scope** (3.8a) — count and
  announce the dispatch decision before the first doc, never after the last. Same rule for
  the `optimize` measurement pass (PHASE O step 2).
- **Never invent information** — mark anything undetermined `[TO BE DEFINED]`; `sync`
  scaffolds stubs only, it does not author technical detail.
- **Never leave a template's `[bracketed placeholder]` in a written file** — every one is
  replaced with real content, or with the literal `[TO BE DEFINED]`, which is the **only**
  bracketed string allowed to survive. A shipped `[Component Name]` or `[type]` is a defect,
  not a stub.
- **Never write a `DESIGN_LEDGER.md`, design-record, or dated delta/journal doc** — the
  layout has none; the feature-doc `design:` flag and git are the history. Every feature doc `design`
  writes or updates is left `design: pending`; `plan` flips it to `planned`. The one
  exception is a `sync` stub for a slug an epic already routes to — it starts `planned` (PHASE S step 3).
- **Always relay `ck-index: WARN` lines** printed by `ck-index` — a skipped story is invisible in every generated view while its file still exists ([stories-index.md](../../references/stories-index.md)).
- **Never hand-edit or commit a generated view** (`EPICS_INDEX.md`, `STORIES_INDEX.md`) —
  change the feature docs / story frontmatter and regenerate with `ck-index`; the views are
  gitignored and rebuilt on the next read.
- **Never delete non-empty content in a maintenance run** without confirming first; `optimize`
  restructures and measures, it does not silently drop content.
- **Never hardcode** — derive everything from the spec and the user's answers.
- **Always write project-specific content**, each file self-contained and cross-referenced.
- **Always output in English**, regardless of the spec's language.
