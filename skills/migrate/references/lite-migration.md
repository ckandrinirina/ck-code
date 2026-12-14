# Lite → v8 Migration Map

Field-by-field conversion of a **ck-code-lite** project (`_ck-code-lite/docs/ARCHITECTURE.md`, the area
docs its `## Areas` table lists under `_ck-code-lite/docs/areas/`, and `_ck-code-lite/tasks/PLAN.md`) into the ck-code
**v8 layout** under `_ck-code/`, directly. Read by `migrate` PHASE L only. Written against ck-code-lite 1.x;
0.x projects simply have no `## Areas` and no `test-one`, and plans before 1.15 no `group:`.

The two plugins are alternatives, not companions — this is the one-way upgrade path.
Nothing here converts v8 back to lite.

Source contracts (in the ck-code-lite plugin): `references/plan-format.md` and
`skills/start/references/architecture-template.md`.
Target contract: [`data-model.md`](../../../references/data-model.md).

Templates are **never redefined here**. Story, epic and overview come from
[`plan/references/templates.md`](../../plan/references/templates.md), roadmap from
[`plan/references/roadmap-format.md`](../../plan/references/roadmap-format.md),
architecture docs from
[`design/references/architecture-templates.md`](../../design/references/architecture-templates.md).

## Detection (SKILL Phase 1)

```bash
[ -f _ck-code-lite/tasks/PLAN.md ] && echo LITE                                            # ck-code-lite 1.28.0+
[ -f tasks/PLAN.md ] && [ ! -f tasks/VERSION.md ] && echo LITE                            # older ck-code-lite
[ -f .ck-oneshot/PLAN.md ] && [ "$(cat .ck-oneshot/mode 2>/dev/null || echo shot)" = shot ] && echo ONESHOT  # a stopped /ck-oneshot:shot
find tasks _ck-code/tasks -mindepth 2 -maxdepth 2 -name epics 2>/dev/null | grep -q . && echo HAS_EPICS
```

`LITE` or `ONESHOT` with `HAS_EPICS` is a half-migrated project: `migrate` stops. Alone, it
means there is no other plan, so the new epics start at `01` and cannot collide with another
plan's numbers. A one-shot run that finished its hand-over is already a lite project; one
that stopped holds a lite plan and architecture doc in `.ck-oneshot/` (its plan is written by a
byte copy of lite's plan writer), so it takes this same map.

## L0 — the sources in one place

```bash
ck-migrate lite
```

Moves whatever is still outside `_ck-code-lite/` into it — an older lite project's
`tasks/PLAN.md` and `docs/{ARCHITECTURE.md,areas,design-system,replica,design-brief.md}`,
or a one-shot run's `.ck-oneshot/{PLAN.md,ARCHITECTURE.md,areas}` (then removes the rest of
`.ck-oneshot/`: the run ends there) — with `git mv` where tracked, staged, never committed.
It refuses when a target already exists. Every step below reads `_ck-code-lite/` only.
`--dry-run` lists the moves and changes nothing.

## Names

| Name | Derived from |
|---|---|
| project slug | `# PLAN — <name>` in `_ck-code-lite/tasks/PLAN.md`, else `# ARCHITECTURE — <name>`, else the repo directory name. Kebab-cased. |
| plan folder | `_ck-code/tasks/$(date +%F)_<project-slug>/` — the same dated convention `plan` writes |
| epic slug | kebab-cased epic name from the grouping, ≤ 4 words |
| story slug | kebab-cased task title, ≤ 5 words |

## Epic grouping

A lite plan is flat; v8 requires epics. **Groups seed the grouping first:** each distinct
`group:` value on the meta lines proposes one epic named after it, holding every task tagged
with it, done ones included, in PLAN order. **Areas seed the rest:** for the tasks with no
`group:`, each `## Areas` row proposes one epic named after the area, holding every task whose `files:` fall under that
row's paths (a task spanning two areas goes to the one covering most of its files; a tie goes
to the row listed first). Infer the rest from task titles and `files:` paths (tasks touching
the same directory usually belong together), then present the
proposal using the **Phase 4 Plan Confirmation Format** in
[`roadmap-format.md`](../../plan/references/roadmap-format.md), extended with a
`T-NN → EE-SS` column so the user sees every ID move before anything is written.

`AskUserQuestion` — "Group the lite tasks into these epics?"

| Option | Effect |
|---|---|
| **Accept** | write the proposed grouping |
| **Single epic** | one epic `01_<project-slug>`, stories in PLAN order — the zero-interpretation fallback |
| **Adjust** | ask what to change, re-present, ask again |

Epic numbers follow the proposed order (`01`, `02`, …); story numbers are sequential
within each epic, following PLAN order.

## Story frontmatter

One story file per `T-NN` at
`_ck-code/tasks/<plan-folder>/epics/NN_<epic-slug>/stories/SS_<story-slug>.md`.

Coverage check: the left column names every lite field, the middle column every v8
story key in [`data-model.md`](../../../references/data-model.md#story-file-the-source-of-truth).

| lite field | v8 frontmatter | Rule |
|---|---|---|
| `T-NN` | `id` | `EE-SS` from the grouping. Record every pair in the ID map — `blocked_by` and the report both need it. |
| Title | `title` | verbatim, no `Story EE-SS:` prefix |
| (grouping) | `epic` | `EE`, matches the folder |
| `group: auth` | `epic` | the epic seeded by that group (see Epic grouping); the slug itself becomes the epic slug, not a story key. Absent → the area or inferred grouping |
| `todo` | `status` | `todo` |
| `doing` | `status` | `in-progress` |
| `done` | `status` | `done` |
| `blocked` | `status` | **`todo`**, since v8 has no `blocked` status. Append a `## Technical Notes` line: `Was \`blocked\` in the lite plan — re-triage.` List every such story in the report. |
| `S` / `M` | `size` | unchanged — both vocabularies are S/M, so no re-sizing is ever needed |
| `needs: T-01, T-03` | `blocked_by` | translate through the ID map → `[01-01, 02-01]`. `—` → `[]` |
| `files: a.ts, b.ts` | `files` | `[a.ts, b.ts]`, `—` or absent → `[]` |
| — | `issue` | empty |
| — | `pr` | empty; lite opened PRs without recording them |
| — | `delivery` | empty |
| — | `prior_status` | empty |

Frontmatter stays generator-readable: one `key: value` per line, inline `[…]` lists,
no block scalars.

## Epic frontmatter

One `EPIC.md` per inferred epic, carrying the **same seven keys** a freshly planned epic
does. A lite-migrated epic must be indistinguishable from a planned one:

| lite source | v8 frontmatter | Rule |
|---|---|---|
| (grouping) | `epic` | `NN`, matches the folder |
| (grouping) | `slug` | the kebab-cased epic slug; the same slug names its feature-doc folder, so the `EPICS_INDEX` Docs cell links |
| (grouping) | `title` | the epic name, title-cased |
| (grouping) | `description` | one line summarising that epic's stories, the `EPICS_INDEX` Description cell; no `\|` |
| — | `issue` | empty; lite publishes no issues |
| — | `pr` | empty |
| — | `delivery` | empty |

Emit all seven lines even though three are empty. Never write `integration:` on an epic:
the level lives in the plan record. Keep the template's `## Dependencies` section and fill
it from the translated `blocked_by` between epics (why one epic waits on another), or
`None` when no story crosses an epic boundary.

## Story body

Moved **verbatim** — checkbox state included, so completed work stays completed.

| lite section | v8 section |
|---|---|
| (task title) | `## Description` — the title as a sentence; add nothing the plan does not say |
| `### Acceptance` | `## Acceptance Criteria` |
| `### Tasks` | `## Implementation Tasks` |
| `### Notes` | `## Technical Notes` |

A lite task has no description prose beyond its title. Never invent one — a thin
`## Description` is correct; a fabricated one is a defect.

## Plan record (`OVERVIEW.md` frontmatter)

The plan's `OVERVIEW.md` opens with the record, in this exact key order. Coverage check:
the right column names every record key in
[`data-model.md`](../../../references/data-model.md#plan-record-_ck-codetasksplanoverviewmd).

| lite source | v8 record key | Rule |
|---|---|---|
| project slug ([§ Names](#names)) | `slug` | the plan slug, the folder name without its date |
| `# PLAN — <name>`, else `# ARCHITECTURE — <name>` | `title` | the name; double-quote it when it contains `: ` |
| — (lite has no integration field) | `integration` | `story`: each story its own PR into the trunk, which is how lite shipped tasks. `/ck-code:config integration` changes it later |
| — | `branch` | empty; a `story` plan has no plan branch |
| — | `issue` | empty; lite publishes no issues |
| — | `pr` | empty |
| — | `delivery` | empty |

```markdown
---
slug: word-count
title: Word count CLI
integration: story
branch:
issue:
pr:
delivery:
---
```

## Plan-folder files

| File | Content source |
|---|---|
| `OVERVIEW.md` | the record above, then the overview template body in [`templates.md`](../../plan/references/templates.md): Vision from the `ARCHITECTURE.md` intro paragraph, Tech Stack from `## Stack`, Key Design Decisions from `## Decisions`. Anything lite does not record → `[TO BE DEFINED]`. |
| `ROADMAP.md` | ROADMAP.md Template in [`roadmap-format.md`](../../plan/references/roadmap-format.md); phases follow the epic order, dependencies from the translated `blocked_by`. |
| `epics/NN_<slug>/EPIC.md` | Epic Template in [`templates.md`](../../plan/references/templates.md), frontmatter per [§ Epic frontmatter](#epic-frontmatter) above. No `## Stories` table. |

## Views, stamp and guard

Written once L3 and L4 are done, in this order:

1. `_ck-code/tasks/.gitignore`, so the views never reach git:

   ```
   # Generated by ck-code. The views regenerate from story frontmatter; never commit them.
   STORIES_INDEX.md
   EPICS_INDEX.md
   ```

2. `ck-index` regenerates `_ck-code/tasks/<plan>/STORIES_INDEX.md` and `_ck-code/tasks/EPICS_INDEX.md`.
   They stay uncommitted; relay every `ck-index: WARN` line.
3. `_ck-code/tasks/VERSION.md`, per [`version-gate.md`](../../../references/version-gate.md#the-stamp-_ck-codetasksversionmd):

   ```markdown
   <!-- AUTO-GENERATED by ck-code. DO NOT EDIT BY HAND. -->

   layout: v8
   requires: ck-code >= 7.36.0
   ```

4. The guard, per `migrate` Phase 4 (`ck-bootstrap install` when `check` finds it missing).

## `_ck-code-lite/docs/ARCHITECTURE.md` → `_ck-code/docs/architecture/`

Every target file comes from
[`architecture-templates.md`](../../design/references/architecture-templates.md).

| lite section | v8 destination |
|---|---|
| intro paragraph | `overview.md` → `## Vision` |
| `## Stack` | `tech-stack.md` → `## Overview` table (version into `Version`; every stamp lite writes is dropped: `— verified <date>`, a trailing `· idioms unverified`, and `— unverified` on a line with no version — an unversioned line keeps its name and gets `Version` = `-`). Idiom bullets under a line (ck-code-lite 1.1.1+) → that technology's entry under `## [Component/Layer Name]`, verbatim, as sub-bullets |
| `## Commands` | `dev-guide.md` → `## Setup` / `## Running` / `## Testing`; `test-one` is the "run a subset" line and each `test-e2e` and `test-integration` line the end-to-end line under `## Testing`. `.ck-heavy-tests` is the same file in both plugins and is left alone; its `ck-heavy: T-NN` markers stay and match no story, so `ship` reaches those specs through *Affected* or *Whole suite* |
| `## Folder structure` | `folder-structure.md` → `## Directory Tree` |
| `## Decisions` | `overview.md` → `## Key Design Decisions` |
| `## Conventions` | `_shared.md` → `## Conventions` |
| `## Areas` | not copied — `EPICS_INDEX`'s Docs column takes over the routing; the rows only seed the [epic grouping](#epic-grouping) |
| `## Design` (ck-code-lite 1.2.0+) | not copied — the state is carried by the design files below. A `none` line has no counterpart and needs none: the migrated project has `_ck-code/docs/architecture/`, so `design` runs in Feature Mode and never re-offers |

### Claude Design files (ck-code-lite 1.2.0+)

| lite path | v8 destination |
|---|---|
| `_ck-code-lite/docs/design-system/` (`index.md`, `manifest.json`, `cards/`) | `git mv` to `_ck-code/docs/architecture/design-system/` — the cache format is identical by contract ([`design-system.md`](../../../references/design-system.md) § Cache layout), with one edit: `index.md`'s `## Off-ramp` is rewritten (see below). `manifest.json` `tokensPath` already names the repo-relative token file, so it carries over as-is, and so does `artifactUrl` (a design linked from a claude.ai artifact) — ck-code refreshes such a cache from the artifact by the same key |
| `_ck-code-lite/docs/design-brief.md` | `git mv` to `_ck-code/docs/design-brief.md`. With no `_ck-code/docs/architecture/design-system/`, it is ck-code's no-spec pending marker ([§ Pending link](../../../references/design-system.md#pending-link)) |
| `_ck-code-lite/docs/replica/<slug>/` (ck-code-lite 1.11.0+) | `git mv` to `_ck-code/docs/replica/<slug>/` — ck-code reads the same pack ([`replicate.md`](../../../references/replicate.md) § Pack layout). Its `.gitignore` lines carry over. Task criteria citing `S-NN` move verbatim into story criteria, which is how ck-code finds the pack; the `- Replica:` line under lite's `## Design` is not copied |

After the `git mv`, rewrite the `## Off-ramp` section of `_ck-code/docs/architecture/design-system/index.md`:
lite's text points at `_ck-code-lite/docs/design-system/` and a `## Design` line that no longer exist. Replace
its body with ck-code's wording — "Delete `_ck-code/docs/architecture/design-system/` and run
`/ck-code:team --regenerate`. Nothing else in the project references the design system." —
the same text [`architecture-templates.md`](../../design/references/architecture-templates.md)
§ `design-system/index.md` generates. No other line of `index.md` changes.

After the move, the report names `/ck-code:team --regenerate` when a design system came across —
that generates `guide-design-system`, which is how UI stories pick up the fidelity rules.

Also written: `README.md` (index, listing the globals and every feature doc) and
`configuration.md` — the latter only when the repo actually has config files, else
listed in `README.md` as "Not applicable for this project."

Sections lite never records (Goals, Target Users, Scope, prerequisites versions) →
`[TO BE DEFINED]`.

## Feature docs

One `_ck-code/docs/architecture/features/<epic-slug>/index.md` per epic, so the `EPICS_INDEX`
Docs cell resolves.

```markdown
---
slug: <epic-slug>
design: planned
---
```

`design: planned` because the epic already has stories.

**An epic seeded by an area** gets its feature doc from `_ck-code-lite/docs/areas/<area>.md`, moved
verbatim:

| area doc section | feature doc section |
|---|---|
| intro paragraph | `## Summary` |
| `## Decisions`, `## Conventions` | `## Summary`, after the paragraph, as `**Decisions**` and `**Conventions**` bullet lists — a feature doc is self-contained, so the rules stay with the code they govern |
| `## Structure` | `## Components` |
| `## Interfaces` | `## API` |

Every section the area doc lacks is `[TO BE DEFINED]`.

**Every other epic** gets a **stub**: `## Summary` from the epic description, every other
section `[TO BE DEFINED]`. The lite core holds no component, API, data, or flow detail, so
there is nothing to convert — inventing it here would put unreviewed architecture in front of
a `build`.

**An area no task falls under** proposes no epic, so its doc has no feature doc to land in:
append it verbatim to `_shared.md` under a `## <Area>` heading and list it in the report.
Nothing an area doc says is dropped.

The report tells the user to run `/ck-code:design` to fill the `[TO BE DEFINED]` sections.

## Retiring the lite artifacts

Content is kept; only the live plan is stood down. One call, after the stamp, with the L2 ID
map on stdin, one `T-NN EE-SS` pair a line for every task of the plan:

```bash
ck-migrate lite --retire 2026-12-14_word-count <<'MAP'
T-01 01-01
T-02 01-02
MAP
```

It renames `_ck-code-lite/tasks/PLAN.md` to `PLAN.superseded.md` (`git mv`) and puts on top of
it the superseded banner naming the plan folder, then a `## Task ID map` table of every pair —
the only place in the repo that turns a `T-NN` in a story body, a commit (`feat(T-12)`) or a PR
into its story id. `_ck-code-lite/docs/ARCHITECTURE.md` and every `_ck-code-lite/docs/areas/*.md`
get the one-line `> **Superseded** by _ck-code/docs/architecture/` banner. Every original line
stays below: the script checks each file's line count and stops on a mismatch. It refuses a map
that misses a task, names one twice or puts two tasks on one story, and changes nothing then.
`--dry-run` lists the rename and banners.

Story bodies keep their `T-NN` references verbatim; the map resolves them.

The rename is what stops a stray `/ck-code-lite:build` writing into a plan ck-code no
longer reads, and it clears the `_ck-code-lite/tasks/PLAN.md` marker so the
[version gate](../../../references/version-gate.md) cannot re-fire.

## Plugin swap

Read `.claude/settings.json`. If `enabledPlugins` has
`"ck-code-lite@ck-marketplace": true`, ask once (`AskUserQuestion`, Swap / Leave it):

> ck-code and ck-code-lite are alternatives — leaving both enabled gives this project
> two competing `build` and `ship` skills. Swap them?

On **Swap**: set `"ck-code-lite@ck-marketplace": false` and
`"ck-code@ck-marketplace": true` in the migration commit, and tell the user the change
takes effect after a session restart. When `.claude/ck-code-lite-required.sh` exists, Swap also
removes it and the one `SessionStart` entry whose command names it (an entry left empty goes
with it): the lite plugin is off, so its guard only spends a hook on every start. On
**Leave it**: change neither key nor the lite guard yourself and say so in the report. Never
edit any other key in that file.

**`ck-bootstrap install` adds `"ck-code@ck-marketplace": true` regardless of this answer**
(it keeps only an explicit value already there, which a lite project never has).
It is the guard installer `migrate` Phase 4 runs beside the stamp
([`version-gate.md`](../../../references/version-gate.md)), and it opts the project into the
plugin whose layout the stamp now claims. So **Leave it** does not mean "ck-code stays
disabled"; it means only that `ck-code-lite` is left enabled too, and the project ends the
migration with **both** plugins on. That is the competing-skills state the question warns
about, so the report names the final value of **both** keys rather than just the answer, and
repeats that `/plugin` can flip the lite key later.

## Report additions

On top of the standard `migrate` report:

- the full `T-NN → EE-SS` ID map
- every task that was `blocked` and is now `todo`
- feature docs written from area docs, stubs written, and any area folded into `_shared.md`,
  with the `/ck-code:design` follow-up
- the plan record: `integration: story`, and `/ck-code:config integration` to change it
- the plugin swap: the answer, **and the final value of both `enabledPlugins` keys**.
  `ck-code@ck-marketplace` is `true` either way because `ck-bootstrap install` adds it, so
  say plainly whether `ck-code-lite@ck-marketplace` is still `true` and how to turn it off
- the lite plugin guard, when `.claude/ck-code-lite-required.sh` exists: removed on Swap; on
  Leave it, kept (it goes silent once `PLAN.md` is renamed), and say the user may delete it and
  its `SessionStart` entry
- the `ck-migrate lite --retire` lines: the rename with its kept line count, the banners, and
  that the ID map sits at the top of `_ck-code-lite/tasks/PLAN.superseded.md`
- a moved design system, with `/ck-code:team --regenerate` as the follow-up
