---
name: team
description: Use when a project with architecture docs needs tailored expert skills and technology guides generated, refreshed or audited, its coding conventions captured, or a custom expert or guide created or adjusted. Runs only on an explicit request.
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
- `guide-conventions/SKILL.md` — the project's house-rules guide (offered inline at [2.4](references/generate.md#24-present-the-plan-and-settle-house-conventions); also `--conventions` alone)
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
- `--refresh` → bring the team back in line with the docs **and** the code: regenerate **only** the owned skills `ck-team stale` lists or a documented dependency change affects, after one approval → [PHASE R](references/modes.md#phase-r-refresh). **Merge-safe.** This is what `/ck-code:design` and `/ck-code:ship` hand off to.
- `--regenerate` → refresh **every** team-owned skill with fresh research, stale or not, **merge-safe** (see below).
- `--conventions` → run **only** the house-rules capture → [PHASE C](references/modes.md#phase-c-conventions-capture). Not needed for a normal run: generation and `--regenerate` already offer it inline at [2.4](references/generate.md#24-present-the-plan-and-settle-house-conventions).
- `--new expert <slug>` / `--new guide <slug>` → scaffold a custom skill → [PHASE N](references/modes.md#phase-n-new-custom-skill).
- `--adjust <slug>` → edit one existing generated skill → [PHASE A](references/modes.md#phase-a-adjust).

A depth flag combines with `--check`/`--regenerate` (e.g. `--max --check`). `--refresh`,
`--conventions`, `--new`, and `--adjust` route to their own phase and ignore the depth flag
(`--refresh` keeps the set it finds; it never widens or narrows the tier).

`--workflow` is orthogonal (opt-in): it runs the Phase 1.6a and 3.1 fan-outs as `Workflow` scripts —
enforced schemas, scripted retry, resume — when their ≥8 thresholds and the gate in
[`dynamic-workflows.md`](../../references/dynamic-workflows.md) are met; otherwise ignored.

## MODE ROUTING

For the four modes below, `Read` [references/modes.md](references/modes.md) first (the phase text lives there).

- `--refresh` → [PHASE R](references/modes.md#phase-r-refresh), then STOP.
- `--conventions` → [PHASE C](references/modes.md#phase-c-conventions-capture), then STOP.
- `--new …` → [PHASE N](references/modes.md#phase-n-new-custom-skill), then STOP.
- `--adjust …` → [PHASE A](references/modes.md#phase-a-adjust), then STOP.
- otherwise → the generation pipeline (Phase 0.5 → Phase 4), which settles house conventions
  inline at [2.4](references/generate.md#24-present-the-plan-and-settle-house-conventions)/[2.5](references/generate.md#25-capture-house-conventions-inline).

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
   deleted only when the user picks it in [PHASE R](references/modes.md#phase-r-refresh) step 4. A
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

## PHASES 1–3: READ CONTEXT, DERIVE, GENERATE (generation pipeline)

`Read` [references/generate.md](references/generate.md) now and run its Phases 1 to 3 in
order: read the project context (1), derive which skills to generate and settle the plan
(2), generate them (3). Every `1.x`, `2.x` and `3.x` step named in this file or in
[modes.md](references/modes.md) lives there. `--conventions`, `--new` and `--adjust` runs
read it only when their phase sends them to one of those steps. [THE MERGE RULE](#the-merge-rule),
the [HARD GATES](#hard-gates) and [RULES](#rules) of this file bind those phases.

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

## PHASE R, C, N, A (mode-specific)

`Read` [references/modes.md](references/modes.md) before any of them: PHASE R (refresh),
PHASE C (conventions capture), PHASE N (new custom skill), PHASE A (adjust).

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
