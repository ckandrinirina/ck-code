# Team — PHASE R, C, N, A

Read only for `--refresh` (R), `--conventions` or the inline *Capture now* answer at 2.4 (C), `--new` (N) and `--adjust` (A); the SKILL.md MODE ROUTING sent you here. A plain generation run never reads this file unless it takes *Capture now*.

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
full, then STOPs. *Inline* (from [2.5](../SKILL.md#25-capture-house-conventions-inline)) applies the two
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
   [conventions template](guide-templates.md#guide-conventions-template):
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
   [base template](expert-templates.md#the-base-expert-template): frontmatter
   (`name: expert-<slug>`, `description`), the resolved **Project context** links, and the
   standard sections; the standards section must reference `/guide-conventions`.
3. **Guide** → write `guide-<slug>/SKILL.md` with `user-invocable: false` and the
   conventions/patterns/anti-patterns the user dictates.
4. **`paths`/`keywords` — decided once, here, for both kinds.** Ask the user whether the
   skill should auto-load. Auto-load → set `paths` (a real glob into the code it governs)
   and `keywords`, which is what makes `build`/`fix` pick it up
   ([`skill-detection.md`](../../../references/skill-detection.md) Step 2). Invoke-only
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
