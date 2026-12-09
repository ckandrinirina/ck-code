# Team — Generation Phases 1 to 3

Read by `team` only when it reaches this part of the run. Links to `#…` anchors not
defined here point into the skill's own SKILL.md.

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
[examples.md#project-context-section-resolved-in-phase-15](examples.md#project-context-section-resolved-in-phase-15).

### 1.6 Research current best practices (MANDATORY)

**Not optional.** Before generating ANY skill, research current best practices for every
detected technology — scoped to what is **current, version-specific, and project-relevant**,
never padded basics. Full procedure: [references/context7-research.md](context7-research.md).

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
[../../references/subagent-fanout.md](../../../references/subagent-fanout.md) — `model: haiku`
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
[`dynamic-workflows.md`](../../../references/dynamic-workflows.md) passes, run this fan-out with
`Workflow({ name: "team-research", args: { technologies } })` — the registered plugin workflow,
never an inline `script`. Build `args` from
[`references/research.workflow.md`](research.workflow.md), which is the contract for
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
expertise; merge when one person would own both. TIER (see [INPUT](../SKILL.md#input)) sets how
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
[`expert-templates.md` § Anchor-role catalog](expert-templates.md#anchor-role-catalog)
— start there, add project-specific roles as needed. Anchor roles use their per-role
delta; a **derived (project-specific) role** uses the generic
[base template](expert-templates.md#the-base-expert-template) filled from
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

Guide **depth by tier** is defined once in [INPUT](../SKILL.md#input). A library earns **one** guide,
owned by the expert whose code uses it — never a reason to mint a new expert (2.1). All
guide content comes from Phase 1.6 research; template:
[`references/guide-templates.md`](guide-templates.md).

`guide-conventions` is **not** derived here — it is captured at
[2.5](#25-capture-house-conventions-inline) and is a PROTECTED file (THE MERGE RULE).

### 2.3 Self-describing detection metadata (enables dynamic auto-load)

Because the set is derived — not a fixed list `build`/`fix` can hardcode — **every generated
skill describes its own auto-load triggers in frontmatter** so the consumers in
[`../../references/skill-detection.md`](../../../references/skill-detection.md) can load it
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
[examples.md#plan-presentation-phase-24](examples.md#plan-presentation-phase-24).

### 2.5 Capture house conventions (inline)

**Capture now** / **Refresh & merge** → run [PHASE C](modes.md#phase-c-conventions-capture) here, before
any file is written, so every prompt is front-loaded and Phase 3 runs unattended.
**Skip** / **Keep as-is** → straight to Phase 3; record the choice for the 4.2 summary.

---

## PHASE 3: GENERATE ALL SKILLS

Experts and guides are generated in **one** pass — both are independent `SKILL.md` files, so
they share the single dispatch decision at 3.1.

### 3.0 Resolve the merge rule (orchestrator, before any write)

Apply [THE MERGE RULE](../SKILL.md#the-merge-rule) to **every** target path — absent files are written,
PROTECTED files are preserved, team-owned files are refreshed only under `--regenerate`
(preserving MANUAL fences). MISSING-ONLY writes only the planned missing skills. What
survives this filter is the **write set**: every expert from 2.1 plus every guide from 2.2
that the rule cleared.

### 3.1 Dispatch decision (count the write set BEFORE writing anything)

Count the write set from 3.0 and announce the branch in one line
(`Fan-out: 9 skills ≥ 3 → dispatching 9 agents.`):

- **≥3 skills** → dispatch one `general-purpose` Agent per skill per the **artifact** variant
  in [../../references/subagent-fanout.md](../../../references/subagent-fanout.md) —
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
`script`; [`references/generate.workflow.md`](generate.workflow.md) is the contract
for `args` and the return shape. `skills` carries **only net-new paths** the merge rule already
cleared — an existing GENERATED file never enters `skills` (3.1). Necessarily a **second,
separate** `Workflow` call: the 2.4/2.5 block sits between the two and a script can never
prompt. Regenerate every slug in the returned `missing` inline.

### 3.2 Expert content contract

Write `expert-<role>/SKILL.md` from the
[base template](expert-templates.md#the-base-expert-template) filled with the
role's [per-role delta](expert-templates.md#per-role-deltas) (anchor) or from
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
[references/guide-templates.md](guide-templates.md). Every section's content MUST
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
  [THE MERGE RULE](../SKILL.md#the-merge-rule) step 4: **remove** the skill directory and report the
  removal. Never leave a design-system guide standing over a deleted cache.
- **Absent, and `guide-design-system/` exists without the marker** → PROTECTED. Leave it,
  report it as preserved, and say the cache it describes is gone.
- **Present** → generate or refresh it, as below.

When `index.md` exists, read it plus [`design-fidelity.md`](../../../references/design-fidelity.md) and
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
[the numbered steps from design-fidelity.md § Component lookup order, verbatim]

## After GREEN
Run the Design fidelity loop of ck-code's `references/design-fidelity.md` — shoot the card and
the built screen (`--fonts` the app's font folder), diff, fix up to 3 passes, record the
`Design fidelity` line.

## Rules
[the rules from design-fidelity.md § Fidelity rules, verbatim]
```

The tables are copied **verbatim**, never summarized: this guide is what sits in context
during a build, and a paraphrased token value produces wrong UI. It is therefore exempt
from the 150-line guide budget — an inventory is data, not prose, and truncating it
silently drops components. Derive `paths:` from the project's real UI locations (e.g.
`src/components/**`, `src/app/**/*.tsx`, `**/*.css`, `**/*.vue`); a `paths` match is the
authoritative load signal in
[`skill-detection.md`](../../../references/skill-detection.md) Step 2.
