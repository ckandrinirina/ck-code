---
name: team
description: Use when a project has architecture docs and needs project-tailored expert skills and technology guides generated, refreshed (also after a dependency migration), or audited; when capturing the project's house coding conventions into a guide every expert reads; or when creating or adjusting a custom expert or guide skill. Requires _ck-code/docs/architecture/ to exist already — run design first if it does not. Runs only on an explicit request or a hand-off from another ck-code skill.
argument-hint: "[--basic|--standard|--max] [--check|--refresh|--regenerate] [--conventions] [--new expert|guide <slug>] [--adjust <slug>] [--workflow]"
effort: medium
allowed-tools: Bash(ck-bootstrap*) Bash(ck-team*) Bash(ls*) Bash(mkdir*) Bash(rm*) Bash(git status*) Bash(git ls-files*) Bash(find*) Bash(grep*) Bash(awk*) Bash(wc*) Bash(npx*) Skill
---

# Team — Project-Tailored Expert & Guide Skill Factory

Reads the project's architecture docs and generates specialized skills, each tailored to
the project's tech stack, patterns, folder structure, and conventions. A generated skill
links the architecture docs it depends on and reads them on demand; it never carries a
frozen copy of them.

**What it produces (all project-level, in the user's `.claude/skills/`):**

- `expert-<role>/SKILL.md` — expert-persona skills, invoked as `/expert-<role>`
- `guide-<tech>/SKILL.md` — language/framework/library guides, auto-loaded by Claude
- `guide-conventions/SKILL.md` — the project's house-rules guide (offered inline at [2.4](#24-present-the-plan-and-settle-house-conventions); also `--conventions` alone)
- `guide-design-system/SKILL.md` — the project's Claude Design system contract. Generated **only** when `_ck-code/docs/architecture/design-system/index.md` exists; absent otherwise, and dropped by `--refresh`/`--regenerate` once the user deletes that directory

**One skill, one top-level folder — never nest.** Claude Code discovers project skills at
`.claude/skills/<skill-name>/SKILL.md` and takes the command name from that directory, so a
file one level deeper (`skills/experts/frontend/`) is registered as nothing at all. The
folder name *is* the skill name, and it must match the frontmatter `name:`.

**Auto-loaded by:** `/ck-code:build` and `/ck-code:fix`. After `tech-stack.md` or
`folder-structure.md` changes, run `--refresh` — it regenerates only the skills written
against the old docs (`ck-team stale`). It also catches the change made in code alone — a
package migration, a major bump, a removed library — by comparing the code's stack with the
snapshot taken at the last run (`ck-team drift`); `/ck-code:ship` offers it when that happens.
`--regenerate` refreshes every owned skill, e.g. after a framework upgrade that the docs do
not show. Both are **merge-safe** (see
[THE MERGE RULE](#the-merge-rule)); neither clobbers your edits.

## HARD GATES

- **PHASE 0 version gate** — inline below; BLOCK halts the skill.
- **Fan-out decision announced before producing units** (1.6a, 3.1) — count, compare to the
  threshold of 3, print the branch taken. Deciding after the units exist is a gate failure.

## PROGRESS TRACKING

Open a task list as the **first action of Phase 0** — one task per phase (`TaskCreate`;
`TodoWrite` only where the session has no `TaskCreate`) this run will
actually execute — then flip each to `in_progress` when it starts and `completed` when its
gate passes. Drop a phase that mode routing skips; never leave it pending. A long run's only
view into where it is comes from this list, so update it as you go and never batch the
updates to the end.

## PHASE 0: VERSION GATE

The stamp is injected at skill-load time — **do not spend a `Read` on it**:

Layout stamp: !`cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" && cat _ck-code/tasks/VERSION.md 2>/dev/null || cat tasks/VERSION.md 2>/dev/null || ls _ck-code-lite/tasks/PLAN.md tasks/PLAN.md 2>/dev/null | head -n 1 | sed 's/^/LITE — /' | grep . || echo "ABSENT — no _ck-code/tasks/VERSION.md"`

Reads `layout: v8` → **PASS**, proceed. Anything else (including `ABSENT`) → run the
shared [version gate](../../references/version-gate.md) (HARD GATE) — it detects an older
or newer layout, offers `/ck-code:migrate` or a plugin update, and stamps. Never read or
write project state before this PASSes.

`LITE — …PLAN.md` → a ck-code-lite project, so the wrong plugin, not an old layout: print the
[wrong-plugin BLOCK](../../references/version-gate.md#lite--wrong-plugin-block), naming the
`/ck-code-lite:` command to use, and **stop**. Never offer to run `/ck-code:migrate` for it.

## ROUTING CHECK (do first)

This skill turns **architecture docs** into expert + guide skills. If the request is
actually something else, STOP and recommend the better skill:

- No `_ck-code/docs/architecture/` exists yet → `/ck-code:design` (first)
- Breaking the architecture into epics/stories → `/ck-code:plan`

Full matrix: [`workflow-map.md`](../../references/workflow-map.md#misuse-redirects--am-i-the-right-skill).
**Next step after this skill:** `/ck-code:plan`.

**Reuse-first:** generate only skills a real project signal demands, and research only
what is current, version-specific, or project-specific — never well-known fundamentals.
See [`reuse-first.md`](../../references/reuse-first.md).

**Code-craft:** every guide's Code Style section refines the shared clean-code and comment
standard in [`code-craft.md`](../../references/code-craft.md) — read it before writing that
section, state only what this project adds or specialises (case style, doc-comment format,
idioms), and never restate or lower it.

## INPUT

`$ARGUMENTS` may include a path to the architecture docs folder (default
`_ck-code/docs/architecture/`), one **depth flag**, and one **mode flag/argument**.

### Depth flags — how much to generate (stated once; TIER carries through Phases 1–4)

Both axes below are gated by **real detection**: TIER gates *breadth*, detection gates
*relevance*. Never fabricate a need to fill a tier. Default is `--standard`.

| Flag | Expert breadth | Guide depth |
|---|---|---|
| `--basic` | the few core roles the primary work demands + always-on `qa`, `analyst`, `qa-project` | one guide per detected **language** |
| `--standard` | core **+** every specialist the project clearly warrants (security when auth/secrets, database when a schema, devops when deployment) | languages **+** major frameworks **+** core daily-use libraries with strong idiom (styling, primary state lib, i18n) |
| `--max` | the finest justified split — a dedicated expert per distinct area incl. domain-specific roles | the above **+** protocols, the primary test framework (`guide-testing`), a tooling guide when non-trivial, **every** remaining significant library with non-trivial idiom |

### Mode flags

- (none) → **GENERATE** the derived skill set (merge-safe: existing skills are handled per [THE MERGE RULE](#the-merge-rule)).
- `--check` → audit which skills are missing/present **for the resolved tier**, then STOP (report only — never prompts).
- `--refresh` → bring the team back in line with the docs **and** the code: regenerate **only** the owned skills `ck-team stale` lists or a documented dependency change affects, after one approval → [PHASE R](#phase-r-refresh). **Merge-safe.** This is what `/ck-code:design` and `/ck-code:ship` hand off to.
- `--regenerate` → refresh **every** team-owned skill with fresh research, stale or not, **merge-safe** (see below).
- `--conventions` → run **only** the house-rules capture → [PHASE C](#phase-c-conventions-capture). Not needed for a normal run: generation and `--regenerate` already offer it inline at [2.4](#24-present-the-plan-and-settle-house-conventions).
- `--new expert <slug>` / `--new guide <slug>` → scaffold a custom skill → [PHASE N](#phase-n-new-custom-skill).
- `--adjust <slug>` → edit one existing generated skill → [PHASE A](#phase-a-adjust).

A depth flag combines with `--check`/`--regenerate` (e.g. `--max --check`). `--refresh`,
`--conventions`, `--new`, and `--adjust` route to their own phase and ignore the depth flag
(`--refresh` keeps the set it finds; it never widens or narrows the tier).

`--workflow` is orthogonal (opt-in): it runs the Phase 1.6a and 3.1 fan-outs as `Workflow` scripts —
enforced schemas, scripted retry, resume — when their ≥8 thresholds and the gate in
[`dynamic-workflows.md`](../../references/dynamic-workflows.md) are met; otherwise ignored.

## MODE ROUTING

- `--refresh` → [PHASE R](#phase-r-refresh), then STOP.
- `--conventions` → [PHASE C](#phase-c-conventions-capture), then STOP.
- `--new …` → [PHASE N](#phase-n-new-custom-skill), then STOP.
- `--adjust …` → [PHASE A](#phase-a-adjust), then STOP.
- otherwise → the generation pipeline (Phase 0.5 → Phase 4), which settles house conventions
  inline at [2.4](#24-present-the-plan-and-settle-house-conventions)/[2.5](#25-capture-house-conventions-inline).

## THE MERGE RULE

**Regeneration MERGES; it never clobbers.** This is what lets `--conventions`,
`--new`, and hand edits coexist with a research-driven regenerator. Ownership is by two
marker lines `team` writes as the first body lines of every skill it generates:

```
<!-- ck-code:team GENERATED — /ck-code:team may overwrite this file on --refresh or --regenerate. Delete this line to protect manual edits. -->
<!-- ck-code:team SOURCES <digest> -->
```

`<digest>` is the output of `ck-team digest` — a hash of `tech-stack.md` and
`folder-structure.md` at write time. Run it once per run, before Phase 3, and stamp the same
value into every file written or refreshed. `ck-team stale` compares it against the current
docs, which is how `--refresh`, `ck-doctor` and the session hook know a skill is out of date.
Never hand-compute or invent the digest.

Per target path, in **every** generation, `--refresh` and `--regenerate` run:

1. **Absent** → write it (emit both marker lines).
2. **Present, marker missing** → **PROTECTED** — never overwrite. Skip and report as
   preserved. This covers `guide-conventions`, every `--new` skill, and any file whose
   marker the user deleted.
3. **Present, marker found** → team-owned. On plain generation it already exists → skip.
   On `--refresh` (only when `ck-team stale` lists it) or `--regenerate` → refresh the body,
   re-emit both marker lines with the current digest, and **re-insert verbatim** any block
   fenced by `<!-- ck-code:team MANUAL START -->` … `<!-- ck-code:team MANUAL END -->`.

4. **`guide-design-system`, present, marker found, and `_ck-code/docs/architecture/design-system/`
   gone** → **DELETE** `.claude/skills/guide-design-system/` and report the removal. This is
   the single path on which a refresh removes a skill without asking: the
   directory's absence is the integration's off switch
   ([`design-system.md`](../../references/design-system.md)), and a stale guide would keep
   enforcing tokens that no longer have a source. It applies to that one slug and no other —
   a `guide-<tech>` whose technology left `tech-stack.md` is reported as `? extra` and is
   deleted only when the user picks it in [PHASE R](#phase-r-refresh) step 4. A
   `guide-design-system` whose marker the user removed falls under rule 2: PROTECTED,
   reported as preserved, the user deletes it.

   ```bash
   rm -rf .claude/skills/guide-design-system
   ```

So a user protects a whole file by removing its marker line, or protects an addition
inside a team-owned file by wrapping it in a MANUAL fence. `--conventions` and `--new`
never write the GENERATED marker, so their output is protected forever. The SOURCES line
alone grants nothing: a file without the GENERATED line is PROTECTED whatever else it carries.

---

## PHASE 0.5: DETECT EXISTING STATE

**Skip entirely if** no `expert-*` or `guide-*` skills exist yet → go straight to Phase 1
in ALL mode. Otherwise:

1. Quick-read `_ck-code/docs/architecture/tech-stack.md`.
2. Run the Phase 2.1/2.2 derivation, gated by TIER → build the **EXPECTED** list (a skill
   is EXPECTED only when the project has a real need for it at this tier).
3. Scan `.claude/skills/expert-*/` and `guide-*/` → build the **EXISTING** list, tagging each file
   `owned` (GENERATED marker present) or `protected` (marker absent), and additionally
   `stale` when `ck-team stale` prints its path.
4. Compute `MISSING = EXPECTED − EXISTING`; `EXTRA = owned EXISTING − EXPECTED` (tech no
   longer detected). **Protected files are never EXTRA** — they are hand-authored.
5. Show the state table ([examples.md#phase-05-state-table](references/examples.md#phase-05-state-table)).
6. `--check` → STOP (report only).
7. `MISSING` empty → inform the user; suggest `--refresh` when `ck-team stale` prints
   anything, else `--regenerate` if a research refresh is wanted → STOP.
8. `MISSING` non-empty → ask via **AskUserQuestion** (single question, options):
   - **A) Generate missing only** → Phase 1 in MISSING-ONLY mode (target = MISSING).
   - **B) Regenerate all** → Phase 1 in REGENERATE mode (merge-safe per THE MERGE RULE).
   - **C) Abort** → STOP.

**MISSING-ONLY mode** carries through Phases 1–3: Phase 1.6 researches only the tech the
missing skills need; Phase 2.4 plans only missing skills; Phase 3 generates only those.

---

## PHASE 1: READ PROJECT CONTEXT

**Goal:** a complete understanding of the project, to derive the skill set and tailor each
skill. Generated skills link the architecture docs rather than copying them (1.5).

The reads in 1.2, 1.3, and 1.4 are independent — after 1.1 passes, issue them as **one
parallel tool-call message** (batched Reads + Globs/Greps), never three sequential rounds.

### 1.1 Validate prerequisites

If `_ck-code/docs/architecture/` is missing or empty → "No architecture docs found. Run
`/ck-code:design` first." → STOP.

### 1.2 Read the global architecture docs

Generation is driven by stack and structure, which live in the **global** docs:
`overview.md` (vision/users), `folder-structure.md` (the strongest signal for which
experts apply), `tech-stack.md` (languages/frameworks/versions), `_shared.md`
(cross-cutting infra), `configuration.md` (config/env), `dev-guide.md` (build/run/test),
and the `README.md` feature-doc index. Do **not** read every `features/<slug>/index.md` in
full — skim a feature doc's `## Summary` only when structure + stack leave a component
type ambiguous. Read `docs/specifications.md` too if present.

### 1.3 Scan the codebase

Glob/Grep for: source files and languages; test locations and frameworks; CI/CD config;
package-manager files (`package.json`, `Cargo.toml`, …); lint/format config.

### 1.4 Read existing plans

Check `_ck-code/tasks/` for epics and stories to give experts planned-vs-built context.

### 1.5 Resolve the project context links

A generated skill carries a short **Project context** section that *links* the architecture
docs and tells the reader to open them on demand — it never copies the stack table or the
folder tree, because a frozen copy goes wrong the moment `design` edits the docs. Resolve
only what the section names: the project name, the paths of `overview.md`, `tech-stack.md`
and `folder-structure.md` that actually exist, and, per skill, the part of the folder tree
it owns (one line, e.g. "`server/` — the Axum API"). Shape:
[examples.md#project-context-section-resolved-in-phase-15](references/examples.md#project-context-section-resolved-in-phase-15).

### 1.6 Research current best practices (MANDATORY)

**Not optional.** Before generating ANY skill, research current best practices for every
detected technology — scoped to what is **current, version-specific, and project-relevant**,
never padded basics. Full procedure: [references/context7-research.md](references/context7-research.md).

1. List every language, framework, library, and tool (`tech-stack.md` + codebase scan).
2. For each: resolve the context7 library ID and fetch current docs (conventions,
   structure, patterns, anti-patterns, performance, error handling, testing, version notes).
3. Where context7 lacks coverage, supplement with WebSearch.
4. Compile into a "Best Practices Knowledge" block feeding both experts (current advice)
   and guides (their content).

### 1.6a Parallel research (fan-out decision — make it before researching anything)

Each technology's research is independent, read-only, non-interactive. Count the step-1
technologies (MISSING-ONLY: only those the missing skills need) and announce the branch
before fetching a single doc. Below 3, research inline and say so. At **≥3**, dispatch one
Agent per technology per the **investigation** variant in
[../../references/subagent-fanout.md](../../references/subagent-fanout.md) — `model: haiku`
(escalate one unit to `sonnet` only when its guidance needs a trade-off the docs fetch
cannot settle). Each agent runs steps 2–3 for its technology and **returns a structured
research brief** (typed, not prose) with these keys — it writes nothing:

```
technology, version, conventions[], structure, patterns[], anti_patterns[],
performance[], error_handling[], testing[], version_notes[], sources[]
```

The orchestrator merges the briefs into the single "Best Practices Knowledge" block (step
4), keeps verbose doc output out of its own context, and re-runs any failed/empty unit
inline before Phase 2.

**Workflow path (≥8 technologies + `--workflow`).** When the gate in
[`dynamic-workflows.md`](../../references/dynamic-workflows.md) passes, run this fan-out with
`Workflow({ name: "team-research", args: { technologies } })` — the registered plugin workflow,
never an inline `script`. Build `args` from
[`references/research.workflow.md`](references/research.workflow.md), which is the contract for
this call. It retries empty units itself (3 rounds); merge `briefs`, research the returned
`unresolved` ids inline. At 8+ without the flag, print the hint once.

---

## PHASE 2: DERIVE WHICH SKILLS TO GENERATE

**The intelligent core — not a lookup against a fixed list.** Read the Phase 1 context and
*derive* the experts and guides **this specific project** needs.

**Reuse Phase 0.5's derivation when it ran** — its EXPECTED list *is* this phase's output
for the same tier; carry it (and the MISSING-ONLY target set) into 2.3–2.4 instead of
re-deriving from scratch.

**Two non-negotiable principles:**

1. **Necessary only.** Generate a skill only where the project has a real, demonstrable
   area of work — a signal you can point to in the docs or code. If you cannot name the
   files, components, or requirements it serves, do not generate it.
2. **Project-derived, not catalog-bound.** The anchors below are common examples, never a
   mandatory set. A game engine may warrant `expert-graphics`; embedded, `expert-firmware`;
   fintech, `expert-compliance`. Invent the role the project needs; never force a fit.

### 2.1 Derive the expert set

For each genuine **area of concern** (components in feature docs and `_shared.md`,
top-level dirs in `folder-structure.md`, tech in `tech-stack.md`, spec requirements),
generate one expert that owns it. Split only when two areas need genuinely different
expertise; merge when one person would own both. TIER (see [INPUT](#input)) sets how
finely to split — never whether to fabricate a need.

**Prefer a guide over an expert.** A single library or one cross-cutting concern is almost
always a **guide** folded under the expert that owns the surrounding code — not its own
expert. Litmus:

- "How do I write idiomatic X?" → **guide-x**. Even at `--max`, do **not** mint
  `expert-analytics`, `expert-i18n`, or `expert-styling` — these are guides under
  `expert-frontend`/`expert-backend`. API *idioms* are a guide too; `expert-api` is
  minted only on the catalog's signal — a public/external/versioned API contract surface.
- "Who owns this whole subsystem end-to-end?" → **expert-x** — only a distinct body of
  work with its own files and lifecycle. Cross-cutting *qualities* like performance live in
  `expert-analyst` + guides, not a standalone `expert-performance` — unless there is a
  dedicated perf workstream (benchmark suite, a latency budget with its own code).

**Common anchor roles:** the catalog (role → slug → tier → generation signal) lives in
[`expert-templates.md` § Anchor-role catalog](references/expert-templates.md#anchor-role-catalog)
— start there, add project-specific roles as needed. Anchor roles use their per-role
delta; a **derived (project-specific) role** uses the generic
[base template](references/expert-templates.md#the-base-expert-template) filled from
project context + Phase 1.6 research.

### 2.2 Derive the guide set

Generate one guide per **significant technology actually in the stack** — derived from
`tech-stack.md` and the code, not a fixed language list. The bar is **"does this library
have an idiom that is easy to get wrong?"** — most best-practice surface lives in libraries
that are neither a language nor a framework, so they MUST be able to earn a guide.

- **Generate for:** the project's languages, major frameworks and protocols, and any
  library with non-trivial idiom — one that can be misused while still compiling and
  running (styling systems, i18n, state/data layers, client SDKs, forms/validation).
- **Skip idiom-free utilities** — if a newcomer could use it correctly from its signature
  alone (lodash, date-fns, uuid, dotenv), it needs no guide.
- **One guide owns one surface.** Technologies that ship as a single working surface get a
  **single combined guide**, never siblings that restate each other (React Native + Expo →
  one `guide-react-native`; a state library's docs live in its own guide, not repeated in
  the framework guide). Overlapping guides multiply load cost for zero new signal.

Guide **depth by tier** is defined once in [INPUT](#input). A library earns **one** guide,
owned by the expert whose code uses it — never a reason to mint a new expert (2.1). All
guide content comes from Phase 1.6 research; template:
[`references/guide-templates.md`](references/guide-templates.md).

`guide-conventions` is **not** derived here — it is captured at
[2.5](#25-capture-house-conventions-inline) and is a PROTECTED file (THE MERGE RULE).

### 2.3 Self-describing detection metadata (enables dynamic auto-load)

Because the set is derived — not a fixed list `build`/`fix` can hardcode — **every generated
skill describes its own auto-load triggers in frontmatter** so the consumers in
[`../../references/skill-detection.md`](../../references/skill-detection.md) can load it
without knowing its name:

- `paths:` — glob(s) for the files this skill owns (`server/**`, `**/*.rs`, `mobile/**`),
  derived from `folder-structure.md` and the tech's extensions.
- `keywords:` — Technical-Notes / story trigger words (`auth`, `migration`, `endpoint`).

`expert-qa`, `expert-analyst`, `expert-qa-project` set **no** triggers (always loaded).
Set `paths`/`keywords` on every other expert and every guide — and **never write
"always loaded" (or any always-on claim) into any other generated skill's description**:
the always-on set is exactly those three experts plus `guide-conventions`. Every extra
always-on skill is a permanent per-session token tax on `build`/`fix`.

### 2.4 Present the plan (and settle house conventions)

Show every skill to be generated (MISSING-ONLY: only missing ones), the trigger reason and
output path for each, plus which existing files are PROTECTED and will be preserved.

Probe `guide-conventions/SKILL.md` — reuse the Phase 0.5 state-table row when 0.5 ran, probe
directly when it was skipped. Then ask **both** questions in ONE **AskUserQuestion** call:

1. **Plan** — **Proceed** / **Adjust** / **Cancel**.
2. **House conventions** — options depend on the probe:
   - absent → **Capture now** (recommended) / **Skip**
   - present → **Keep as-is** (default) / **Refresh & merge**

On **Adjust**, let the user add/remove/customize, then re-ask question 1 only — carry the
conventions answer forward. On **Cancel**, STOP; nothing is captured. Layout:
[examples.md#plan-presentation-phase-24](references/examples.md#plan-presentation-phase-24).

### 2.5 Capture house conventions (inline)

**Capture now** / **Refresh & merge** → run [PHASE C](#phase-c-conventions-capture) here, before
any file is written, so every prompt is front-loaded and Phase 3 runs unattended.
**Skip** / **Keep as-is** → straight to Phase 3; record the choice for the 4.2 summary.

---

## PHASE 3: GENERATE ALL SKILLS

Experts and guides are generated in **one** pass — both are independent `SKILL.md` files, so
they share the single dispatch decision at 3.1.

### 3.0 Resolve the merge rule (orchestrator, before any write)

Apply [THE MERGE RULE](#the-merge-rule) to **every** target path — absent files are written,
PROTECTED files are preserved, team-owned files are refreshed only under `--regenerate`
(preserving MANUAL fences). MISSING-ONLY writes only the planned missing skills. What
survives this filter is the **write set**: every expert from 2.1 plus every guide from 2.2
that the rule cleared.

### 3.1 Dispatch decision (count the write set BEFORE writing anything)

Count the write set from 3.0 and announce the branch in one line
(`Fan-out: 9 skills ≥ 3 → dispatching 9 agents.`):

- **≥3 skills** → dispatch one `general-purpose` Agent per skill per the **artifact** variant
  in [../../references/subagent-fanout.md](../../references/subagent-fanout.md) —
  `model: sonnet` (each fills a frozen template from an already-resolved research slice) —
  experts and guides together, all in a single message. Give each: its resolved Project
  context section (1.5), its Phase 1.6 research slice, its template (3.2 for an expert, 3.3
  for a guide), and the two marker lines with the run's digest already filled in; it writes
  exactly one file and nothing else.
- **<3 skills** → write them inline, following the same 3.2/3.3 contracts.

**A file that already exists is always regenerated inline, never by a workflow** — the MANUAL
re-insert rule needs the file's current text, and a workflow subagent is handed a template, not
a file. So split the write set: net-new paths may go to a dispatched agent or the `Workflow`
path below; every existing GENERATED file stays with the orchestrator.

All prompts (0.5, 2.4), the 2.5 capture, and the 3.0 merge-rule resolution stay with the
orchestrator and are complete before dispatch; Phase 4.1 verifies centrally.

**Workflow path (≥8 skills + `--workflow`).** Same gate as 1.6a, run as
`Workflow({ name: "team-generate", args: { digest, skills } })` — never an inline
`script`; [`references/generate.workflow.md`](references/generate.workflow.md) is the contract
for `args` and the return shape. `skills` carries **only net-new paths** the merge rule already
cleared — an existing GENERATED file never enters `skills` (3.1). Necessarily a **second,
separate** `Workflow` call: the 2.4/2.5 block sits between the two and a script can never
prompt. Regenerate every slug in the returned `missing` inline.

### 3.2 Expert content contract

Write `expert-<role>/SKILL.md` from the
[base template](references/expert-templates.md#the-base-expert-template) filled with the
role's [per-role delta](references/expert-templates.md#per-role-deltas) (anchor) or from
project context (derived). For each file:

1. Resolve every `[bracketed placeholder]` from real project data, including the
   **Project context** section's links (1.5). Never paste the stack table or folder tree.
2. Inject the relevant Phase 1.6 best-practices slice so advice is current and version-correct.
3. Emit detection frontmatter (2.3): `paths:`/`keywords:` on every expert except the three
   always-on ones.
4. Reference `/guide-conventions` in the standards section so house rules override defaults.
5. Emit the GENERATED and SOURCES marker lines as the first body lines (THE MERGE RULE).

### 3.3 Guide content contract

Write `guide-<tech>/SKILL.md` from
[references/guide-templates.md](references/guide-templates.md). Every section's content MUST
come from Phase 1.6 research (context7 or WebSearch) — if a section has no research data, run
WebSearch to fill it before writing. Resolve every placeholder, including the **Project
context** section's links (1.5), set `user-invocable: false`, and emit the GENERATED and
SOURCES marker lines as the first body lines.

**Size budget — a guide is a project idiom sheet, not a tutorial: ≤ 150 lines** (experts
≤ 120). Spend the budget on what is project-specific, version-specific, or easy to get
wrong *in this codebase*; link official docs for everything a framework tutorial would
cover. A guide that cannot fit is covering more than one surface — split the scope
decision back to 2.2, never pad the file. These skills are loaded into every `build`/`fix`
session that touches their paths: every line is a recurring cost.

### 3.4 Design-system guide contract (conditional)

Branch on whether `_ck-code/docs/architecture/design-system/index.md` exists — that file's absence
is the integration's off switch:

- **Absent, and no `guide-design-system/` on disk** → skip entirely. Do not create the
  guide, do not mention it, do not ask. Most projects have no design system and must see
  nothing.
- **Absent, but `guide-design-system/` exists and carries the GENERATED marker** → this is
  [THE MERGE RULE](#the-merge-rule) step 4: **remove** the skill directory and report the
  removal. Never leave a design-system guide standing over a deleted cache.
- **Absent, and `guide-design-system/` exists without the marker** → PROTECTED. Leave it,
  report it as preserved, and say the cache it describes is gone.
- **Present** → generate or refresh it, as below.

When `index.md` exists, read it plus [`design-system.md`](../../references/design-system.md) and
write `.claude/skills/guide-design-system/SKILL.md` (both marker lines as the first body
lines, `user-invocable: false`, same merge rule as every other guide):

```markdown
---
name: guide-design-system
description: Use when writing or changing UI in this project — components, styles, themes, or layout. Carries the project's Claude Design system tokens, component inventory, and the rules that keep generated UI exact against it.
paths: [UI globs derived from folder-structure.md and tech-stack.md]
keywords: [ui, component, style, css, theme, layout, design]
user-invocable: false
---

<!-- ck-code:team GENERATED — /ck-code:team may overwrite this file on --refresh or --regenerate. Delete this line to protect manual edits. -->
<!-- ck-code:team SOURCES [output of ck-team digest] -->

# Design System — [project name]

Cached at `_ck-code/docs/architecture/design-system/`. Refresh with `/ck-code:design ds`.

## Tokens
[the full ## Foundations table from index.md, verbatim]

## Components
[the full ## Components table from index.md, verbatim]

## Before implementing a component
[the numbered steps from design-system.md § Component lookup order, verbatim]

## After GREEN
Run the Design fidelity loop of ck-code's `references/design-system.md` — shoot the card and
the built screen (`--fonts` the app's font folder), diff, fix up to 3 passes, record the
`Design fidelity` line.

## Rules
[the rules from design-system.md § Fidelity rules, verbatim]
```

The tables are copied **verbatim**, never summarized: this guide is what sits in context
during a build, and a paraphrased token value produces wrong UI. It is therefore exempt
from the 150-line guide budget — an inventory is data, not prose, and truncating it
silently drops components. Derive `paths:` from the project's real UI locations (e.g.
`src/components/**`, `src/app/**/*.tsx`, `**/*.css`, `**/*.vue`); a `paths` match is the
authoritative load signal in
[`skill-detection.md`](../../references/skill-detection.md) Step 2.

---

## PHASE 4: POST-GENERATION

### 4.1 Verify

```bash
ls -la .claude/skills/expert-*/SKILL.md .claude/skills/guide-*/SKILL.md
```

This `ls` is the proof, never a subagent's or workflow manifest's self-report — a resumed workflow
replays cached results without re-writing, so a manifest entry can outlive its file. Write inline any
planned path it does not show.

**Then enforce the size budget on what the workflow wrote.** The `team-generate` manifest
returns a `lines` count per file; the inline and `Agent` paths get it from `wc -l`:

```bash
wc -l .claude/skills/expert-*/SKILL.md .claude/skills/guide-*/SKILL.md
```

Any expert over **120** lines or guide over **150** (3.3) is **regenerated inline**, tighter,
against the same research slice — a dispatched agent already returned, so there is nobody to
send it back to. `guide-design-system` is exempt (3.4: verbatim data). Report each file that
had to be re-tightened; never ship an over-budget skill silently, because every line is
re-read by every `build`/`fix` session that matches its `paths`.

Last, record the stack these skills were written for — the baseline `ck-team drift` compares
the code against:

```bash
ck-team snapshot
```

### 4.2 Summary

Show every generated/refreshed expert and guide (tech focus/version, research source, sample
prompts), list any PROTECTED files that were preserved, note that guides auto-load while
experts are invoked directly, and state the 2.5 house-conventions outcome on its own line —
*captured* / *refreshed* / *preserved unchanged* / *skipped* (only when skipped, point at
`/ck-code:team --conventions`). Close with: run `/ck-code:team --refresh` after
`tech-stack.md` or `folder-structure.md` changes (`/ck-code:design` offers it), and
`--regenerate` after a framework upgrade the docs do not show — both are merge-safe. Layout:
[examples.md#post-generation-summary-phase-42](references/examples.md#post-generation-summary-phase-42).

---

## PHASE R: REFRESH

**Goal:** bring the owned skills back in line with the architecture docs **and** the code,
spending research only on what a change actually broke. Two sources of change: `design`
edited `tech-stack.md`/`folder-structure.md` (`ck-team stale`), or the code moved under the
docs — a package migration, a major bump, a removed library (`ck-team drift`). `ck-team` is
the contract; never re-implement its comparisons by reading marker lines yourself.

**Nothing is written before the step 4 approval** — no doc edit, no skill, no snapshot.

1. **Detect** — all four, one message:

   ```bash
   ck-team digest
   ck-team stale
   ck-team drift
   ck-team drift --relevant
   ```

   An empty digest means neither `tech-stack.md` nor `folder-structure.md` exists → say
   there is nothing to compare against and STOP. `stale` prints one path per owned skill
   whose SOURCES stamp differs from the digest or is missing (PROTECTED files never appear).
   `drift` prints every code change since the last snapshot (`~ dep npm react 18 -> 19`,
   `- dep npm redux 4`, `+ dep npm zustand 4`, `+ dir worker`); `--relevant` keeps only the
   removed or major-bumped dependencies a guide, `tech-stack.md` or `guide-conventions`
   already covers. **No `.claude/skills/.ck-team-stack` yet** → `drift` is empty; step 6
   records the first snapshot.
2. **Scope — the major-need filter.** Only these earn work:
   - a skill `stale` lists — **unless** it is stale only because of this run's own doc
     edits (step 5), which is restamped, never regenerated;
   - for each `--relevant` line: the `guide-<tech>` for that library, any owned expert whose
     body names it, the `tech-stack.md` row, and — when it names the library — a
     **targeted** edit of `guide-conventions` (PROTECTED: only the lines that name it);
   - a library **replacing** a removed one (a `+` line beside a relevant `-`, e.g. redux →
     zustand): a new `guide-<tech>` only if it passes the 2.2 idiom bar;
   - an owned `guide-<tech>` whose technology left the stack → **deletion candidate**, never
     refreshed.

   Everything else in `drift` — a new utility, a dev tool, a minor bump, a new folder no
   expert's `paths:` misses — is **not** worked on: it is recorded by the snapshot and named
   in one line of the plan. A minor or patch bump never reaches this list at all (the
   fingerprint keeps majors only).
3. **Nothing in scope** → `stale` empty and nothing scoped from drift: print
   `Team is current (digest <digest>).`, and when `drift` printed anything or no snapshot
   exists, ask one **AskUserQuestion** — **Record snapshot** / **Leave** — then STOP.
4. **Present the plan — one AskUserQuestion, before any write.** Show, one line each: doc
   edits (`tech-stack.md: React 18 → 19`), skills to refresh with the reason, guides to
   create, the `guide-conventions` lines to change (quoted), and skills that will only be
   restamped. Options:
   - **Apply** — everything listed, then the deletion question below.
   - **Pick** — a multi-select follow-up, nothing pre-selected, one option per item.
   - **Record only** — change no doc and no skill; take the snapshot so these changes stop
     being reported.
   - **Cancel** — write nothing; the next `ship` or session start reports them again.

   When deletion candidates exist and the user did not cancel, ask a second, multi-select
   question, nothing pre-selected (`guide-redux — redux removed from package.json`). Delete
   only what is picked (`rm -rf .claude/skills/guide-<tech>`); an unpicked one stays and is
   reported as `? extra`.
5. **Apply what was approved, in this order.**
   1. Note which owned skills `ck-team stale` listed **before** any edit — only those are
      regenerated for doc reasons.
   2. Make the approved **minimal** edits to `tech-stack.md` / `folder-structure.md` —
      the version cell, the added or removed row; never rewrite a section. These are the
      docs `design` owns; touch only the facts the drift proved.
   3. Research — Phase 1.6, **for the changed technologies only** (the 1.6a fan-out decision
      applies to that count) — then rewrite each approved skill **inline** per THE MERGE RULE
      step 3 and the 3.2/3.3/3.4 contracts: both marker lines with the new digest, every
      MANUAL fence re-inserted verbatim. Every refreshed path already exists, so none goes to
      an `Agent` or `Workflow` (3.1); a new guide follows 3.3 like any generation.
   4. Edit `guide-conventions` only on the lines the user approved — the PHASE A minimal
      edit, never a rewrite, never a GENERATED marker.
   5. Restamp every owned skill the step 2 edits staled but no change concerns — they link
      the docs, so a fact they do not mention cannot have made them wrong:

      ```bash
      ck-team restamp .claude/skills/expert-backend/SKILL.md .claude/skills/guide-sql/SKILL.md
      ```

   `guide-design-system` with its cache gone follows THE MERGE RULE step 4.
6. **Snapshot and verify** — unless the user cancelled:

   ```bash
   ck-team snapshot
   ck-team stale
   ck-team drift
   ```

   `stale` must print nothing, or only a skill the user left out of **Pick**; `drift` must
   print nothing. Then apply the Phase 4.1 size check to the rewritten files.
7. **Report** refreshed, created, restamped, deleted and kept paths, one line each, and the
   doc lines changed. Name `/ck-code:ship` to commit them when the run did not come from
   `ship`. Then STOP — no hand-off to `plan`.

## PHASE C: CONVENTIONS CAPTURE

**Goal:** produce or refresh `guide-conventions/SKILL.md` from the project's real house
rules — the conventions research cannot supply. This file is PROTECTED: it never carries the
GENERATED marker, so `--refresh` and `--regenerate` never touch it.

**Two entry points, never both in one run.** *Standalone* (`--conventions`) runs steps 1–4 in
full, then STOPs. *Inline* (from [2.5](#25-capture-house-conventions-inline)) applies the two
deltas marked below and continues to Phase 3.

1. **Infer from the code first** (so questions are concrete): sample 3–6 representative
   files per primary language (naming case, file/folder layout, import ordering, error
   style, comment density); read lint/format configs (`.eslintrc`, `rustfmt.toml`,
   `.prettierrc`, `ruff.toml`, `.editorconfig`) and any `CONVENTIONS.md`/`STYLE.md`/`CLAUDE.md`/`AGENTS.md`;
   note the architectural shape (layering, module boundaries).
   **Inline delta:** Phase 1.3 already located the source files, test layout, and lint/format
   configs — open only the sampled files and convention docs not yet read. Never re-scan.
2. **Confirm and fill gaps with the user.** Present what you inferred as a draft, then have
   the user confirm/correct and add rules the code cannot reveal. Cover: naming; file &
   folder structure; code style/formatting; architectural rules (layering, allowed/forbidden
   deps); preferred & banned libraries/patterns; project-specific must/never rules. **Capture
   only rules the user actually has** — never invent house rules to fill the template.
3. **Write** `guide-conventions/SKILL.md` from the
   [conventions template](references/guide-templates.md#guide-conventions-template):
   `user-invocable: false`, `paths: ["**/*"]`, **no GENERATED marker**. If it already exists,
   MERGE — keep sections the user did not change, update the rest. Every rule concrete, paired
   with a short correct/incorrect example where useful.
4. Report the rule areas covered; remind the user it auto-loads in `build`/`fix`, is read by
   every expert, and is safe from `--refresh` and `--regenerate`.
   **Inline delta:** skip this report — Phase 4.2 states the outcome once.

## PHASE N: NEW CUSTOM SKILL

**Goal:** scaffold a custom skill `team` would not derive, in the namespaces `build`/`fix`
already scan. Its output is PROTECTED (no GENERATED marker).

1. Confirm slug, prefix (`expert-` or `guide-`), and a one-sentence purpose.
2. **Expert** → write `expert-<slug>/SKILL.md` from the
   [base template](references/expert-templates.md#the-base-expert-template): frontmatter
   (`name: expert-<slug>`, `description`), the resolved **Project context** links, and the
   standard sections; the standards section must reference `/guide-conventions`.
3. **Guide** → write `guide-<slug>/SKILL.md` with `user-invocable: false` and the
   conventions/patterns/anti-patterns the user dictates.
4. **`paths`/`keywords` — decided once, here, for both kinds.** Ask the user whether the
   skill should auto-load. Auto-load → set `paths` (a real glob into the code it governs)
   and `keywords`, which is what makes `build`/`fix` pick it up
   ([`skill-detection.md`](../../references/skill-detection.md) Step 2). Invoke-only
   (`/expert-<slug>`) → omit both keys. A guide with neither key never loads at all, so
   confirm the choice rather than defaulting silently.
5. Do **not** write the GENERATED or SOURCES marker — this file is hand-authored and permanent.

## PHASE A: ADJUST

**Goal:** refine one existing generated skill without a full regenerate.

1. Read the target (`expert-<slug>/SKILL.md` or `guide-<slug>/SKILL.md`) fully. If absent →
   report and STOP.
2. Confirm the exact change with the user (add a rule, revise a section, add an example). Make
   the **minimal targeted edit** — never rewrite the whole file. Preserve the marker lines, the
   Project context section and the frontmatter.
3. If the file is team-owned (GENERATED marker present) and the user wants the edit to survive
   `--refresh`/`--regenerate`, wrap it in a `<!-- ck-code:team MANUAL START/END -->` fence — or move a
   durable house rule into `guide-conventions` (`--conventions`) instead.

---

## NEXT

Hand off to `/ck-code:plan` per
[`skill-invocation.md`](../../references/skill-invocation.md) — one question — to break the
architecture into epics, stories, and a roadmap. Ask **only** when no `_ck-code/tasks/*/` plan folder
exists yet; on a refresh run, name the command in prose and ask nothing.

Hand off **`/ck-code:plan` with no argument** — `plan` finds the pending feature docs
itself. Never pass a placeholder or a phrase like "the spec these docs were built from".

- `/ck-code:team --conventions` — **only if 2.4 skipped it** — capture your project's own code
  structure, naming, style, and architectural rules into `guide-conventions`. Recommend in
  prose; never hand off to yourself.

---

## RULES

- **Never generate a skill without Phase 1.6 research** — no stale or generic knowledge.
- **Never write the skill set inline when the 3.0 write set holds ≥3 files** — experts and guides share one dispatch decision (3.1), taken before the first file is written, never after the experts are already done.
- **Never overwrite a PROTECTED file** — one lacking the team GENERATED marker (`guide-conventions`, every `--new` skill, any file the user un-marked) is off-limits, even on `--refresh` or `--regenerate`.
- **Regeneration is merge-safe** — `--refresh` and `--regenerate` refresh only team-owned files, and re-insert every `MANUAL` fence verbatim. Never clobber user edits.
- **Never refresh a skill on `--refresh` that neither `ck-team stale` listed before this run's doc edits nor a `ck-team drift --relevant` line concerns** — a skill staled only by those edits is restamped (`ck-team restamp`), never regenerated; and never write an owned skill without both marker lines carrying the current `ck-team digest` output.
- **Never write anything in PHASE R before its plan question is answered** — no doc edit, no skill, no snapshot. A new dependency, a minor bump or an undocumented library never earns research or a rewrite; it is recorded by the snapshot only.
- **Never mark a `--conventions` or `--new` file GENERATED** — those outputs are permanent.
- **Never invent conventions** — CAPTURE records only rules the user states or the code demonstrably follows; an empty area stays empty.
- **Never enter PHASE C twice in one run** — inline (2.5) and standalone (`--conventions`) are mutually exclusive entry points; inline never re-scans what Phase 1.3 already read, and no skill file is written until the 2.4 gate and 2.5 have both resolved.
- **Never ship a skill whose detection signal is absent**, whatever the tier: tier gates breadth, detection gates relevance.
- **Never exceed the size budget** — guides ≤ 150 lines, experts ≤ 120 (3.3); `guide-design-system` is exempt because its tables are verbatim data (3.4). Phase 4.1 checks the real counts and re-tightens any file over budget **inline**, whichever path wrote it. Never generate overlapping guides for one surface (2.2), and never declare a generated skill always-on beyond `expert-qa`/`expert-qa-project`/`expert-analyst`/`guide-conventions` (2.3).
- **Never delete a generated skill except `guide-design-system` with its cache gone** (THE MERGE RULE step 4), **or an owned `guide-<tech>` the user picked in PHASE R step 4** — a retired technology's guide is otherwise reported as `? extra` and left in place.
- **Never leave a `[bracketed placeholder]`** in a generated skill, and never copy the stack table or folder tree into one — link the architecture docs (1.5).
- **Never run a `Workflow` without the full opt-in gate** — tool present, explicit `--workflow` signal, and the phase's threshold met. Missing any one → the `Agent` path. The workflow path is never the only way a phase can execute.
- **Never pass a ck-code workflow as an inline `script`** — always `Workflow({ name: "team-research" | "team-generate", args })`. Only a named workflow has the stable identity `resumeFromRunId` needs; the `.workflow.md` next to this skill is the `args`/return contract, never a script to paste.
- **Never send an already-existing SKILL.md to the `Workflow` path** — a file being refreshed is regenerated inline so its MANUAL fences survive. `args.skills` holds net-new paths only.
- **Always keep this generator project-agnostic** — it reads project context dynamically; generated skills link it rather than freezing it.
- **Always output in English.**
