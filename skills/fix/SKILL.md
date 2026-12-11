---
name: fix
description: Use when the user reports a bug in already-built behavior tied to existing stories, or asks to diagnose, reproduce or triage a defect and record it for fixing. Not for new functionality (use plan). Runs only on an explicit bug report or a hand-off.
argument-hint: "[path-to-story.md] [--report \"<what the tester saw>\"] [--auto --onto <branch>]"
effort: high
allowed-tools: Bash(ck-stamp*) Bash(ck-story*) Bash(ck-browse*) Bash(ck-index*) Bash(ck-project*) Bash(ck-bootstrap*) Bash(git status*) Bash(git diff*) Bash(git log*) Bash(git show*) Bash(git blame*) Bash(git branch*) Bash(git add*) Bash(git commit*) Bash(git ls-files*) Bash(ls*) Bash(find*) Bash(grep*) Bash(awk*) Bash(sed*) Skill
hooks:
  PreToolUse:
    - matcher: Bash
      hooks:
        - type: command
          command: "\"${CLAUDE_PLUGIN_ROOT}\"/scripts/no-ai-guard.sh"
---

# Fix — Bug Triage & Routing Orchestrator

Diagnoses a story-linked bug, records the diagnosis + a FAILING reproduction test + a Fix Plan into the story, flips the story's frontmatter to `status: bug` (recording `prior_status`), and routes the fix. `fix` does NOT implement the fix — `build` does (Bug-Fix Mode). An easy single-story fix auto-invokes `build`; a complex one stops for a manual `build` run. Always confirms scope (Phase 2.5) before writing.

References, each read only at the step that needs it, never up front: [examples.md](references/examples.md) (worked triage walkthroughs) · [qa-dialogue.md](references/qa-dialogue.md) (user-facing prompt scripts) · [bug-section-template.md](references/bug-section-template.md) (story-file bug sections — the fix→build contract) · [`data-model.md`](../../references/data-model.md) (frontmatter source of truth) · [`stories-index.md`](../../references/stories-index.md), [`epics-index.md`](../../references/epics-index.md) (generated views — gitignored, never committed).

## ROUTING CHECK (do first)

This skill **diagnoses a bug** tied to an existing story and hands the fix to `build`.
If the request is actually something else, STOP and recommend the better skill:

- New functionality / new acceptance criteria (not a bug) → `/ck-code:plan --quick "<brief>"` then `/ck-code:build`
- Just committing a finished change → `/ck-code:ship`

Full matrix: [`workflow-map.md`](../../references/workflow-map.md#misuse-redirects--am-i-the-right-skill).
**Next step after this skill:** `/ck-code:build <story-path>` (auto-invoked when the fix is easy).

## INPUT

`$ARGUMENTS` is an optional path to the story file. If provided, it is the starting candidate — no confirmation (Phase 2.5 may still expand scope). If empty, enter interactive story selection (Phase 1.2) with `AUTO` as a supported answer.

A trailing `--report "<text>"` (passed by `/ck-code:verify` when a manual test fails) is the tester's own description of the bug. Keep it verbatim for Phase 2.1.

`--auto --onto <branch>` (passed by `/ck-code:verify --auto`): no question is asked and the fix lands on `<branch>`. `Read` [auto-mode.md](references/auto-mode.md) first: its table replaces every confirmation gate below. Without `--auto`, never read it.

## PROGRESS TRACKING

Open a task list as the **first action of Phase 0** — one task per phase (`TaskCreate`;
`TodoWrite` only where the session has no `TaskCreate`) this run will
actually execute — then flip each to `in_progress` when it starts and `completed` when its
gate passes. Drop a phase that mode routing skips; never leave it pending. A long run's only
view into where it is comes from this list, so update it as you go and never batch the
updates to the end.

## PHASE 0: VERSION GATE (hard gate)

The stamp is injected at skill-load time — **do not spend a `Read` on it**:

Layout stamp: !`ck-stamp`

Reads `layout: v8` → **PASS**, proceed. Anything else (including `ABSENT`) → run the
shared [version gate](../../references/version-gate.md) (HARD GATE) — it detects an older
or newer layout, offers `/ck-code:migrate` for an older one, or a plugin update for a newer
one (never migrate a newer layout), and stamps. Never read or write project state before
this PASSes.

`LITE — …PLAN.md` → a ck-code-lite project, so the wrong plugin, not an old layout:
[redirect to ck-code-lite](../../references/version-gate.md#lite--redirect-to-ck-code-lite) —
print its `↪` line, run `ck-code-lite:start` with the bug quoted (it records it as a task), and **stop**. Never offer to run `/ck-code:migrate` for it.

## PHASE 1: CANDIDATE STORY SELECTION

**Goal:** Pick the initial candidate story (the scope analyzer in Phase 2.5 may add more).

### 1.1 If Story Path Provided

Read `$ARGUMENTS` and validate it exists and has the expected frontmatter (`id`, `status`, …). It is the candidate — **ask no confirmation**; the user just named it. Say in one line `Candidate: [EE-SS] [Title] — scope analysis may add stories.` and go to 1.3. Only a missing file or unparseable frontmatter stops here: say which, and fall back to 1.2.

### 1.2 If No Story Path (Interactive)

Read `_ck-code/tasks/<slug>/STORIES_INDEX.md` (regenerate if missing/stale — see [`stories-index.md`](../../references/stories-index.md) Read Protocol). Filter to `done`, `in-progress`, or `bug` rows, then present the selection table from `references/qa-dialogue.md` (Phase 1.2). Supported answers:

- A row number / story path → use as candidate.
- `AUTO` → skip manual pick; Phase 2.5 will score every candidate after the bug description.
- `NONE` → ask for a free-form bug description and component; map to a story by file path. If no match, create a standalone bug report (no story linkage) and proceed.

### 1.3 Load Story Context

Once a candidate is selected (or `AUTO`):

**Batch 1 (parallel tool-call message):** read the candidate story file. From its frontmatter extract `status`, `epic`, `files`; from its body extract acceptance criteria, technical notes, and the Implementation Summary (from `/ck-code:build`).

**Batch 2 (parallel tool-call message, after parsing Batch 1):** read this bug's **feature doc** — `_ck-code/docs/architecture/features/<slug>/index.md`, the path in the affected epic's `Docs` column of `_ck-code/tasks/EPICS_INDEX.md`. If the `Docs` cell is `—`/missing, note it and suggest `/ck-code:design` to author the feature doc, then continue on the story context alone.

For `AUTO`, defer both batches until Phase 2.5 narrows the candidate set.

## PHASE 2: BUG DESCRIPTION

**Goal:** Get a clear bug description from the user.

### 2.1 Ask About the Bug

Present the questionnaire from `references/qa-dialogue.md` (Phase 2.1). With a `--report`, pre-fill the answers it already gives (its `expected` part as expected behavior, its `saw` part as actual behavior, and the checklist item's steps) and ask only the questions it leaves open. Never ask the tester to repeat what the report says.

### 2.2 Targeted Follow-ups

Ask at most 1-2 follow-ups (intermittent vs. consistent, trigger input, recent regression). See `references/qa-dialogue.md`.

## PHASE 2.5: SCOPE ANALYSIS (mandatory)

**Goal:** Determine whether the bug is single-story, multi-story, a missing feature, or mixed — and confirm with the user before any story write.

### 2.5.1 Score Candidate Stories

Read `_ck-code/tasks/<slug>/STORIES_INDEX.md`. Compute relevance scores in **two passes** using the
same three signals. A story's score is the **sum of the weights of the signals it matches**
(0 to 1.0):

- **File overlap (weight 0.5)** — the bug area (paths inferred from the description, error messages, or stack trace) intersects the story's `files` frontmatter (any status) or technical-notes file list (`todo`).
- **Criterion match (weight 0.3)** — an acceptance criterion mentions the broken behavior.
- **Component / epic match (weight 0.2)** — the bug component matches the parent epic's scope.

**Pass 1 — `active_scores`:** every `done` / `in-progress` / `bug` row.
**Pass 2 — `todo_scores`:** every `todo` row. Collect rows scoring ≥ 0.7 into `future_coverage_matches` — these mean the fix is already planned in a future story.

Pick the verdict:
| Verdict | Trigger |
|---|---|
| **A) SINGLE-STORY** | One story scores ≥ 0.7 and no other ≥ 0.5 (in `active_scores`) |
| **B) MULTI-STORY** | Two or more existing stories score ≥ 0.5 (in `active_scores`) |
| **C) NEW-FEATURE** | No story scores ≥ 0.5 AND the symptom describes behavior never built (no matching code path exists) |
| **D) MIXED** | At least one existing story scores ≥ 0.5 AND the bug also requires functionality in an epic where no story covers it |
| **E) PLANNED-IN-FUTURE** | `future_coverage_matches` is non-empty. **Takes precedence** over A / B / D when a `todo` story matches — present E first; the user may `PROCEED ANYWAY` to fall through to the underlying A / B / D verdict. |

### 2.5.2 Present Scope Report

Present the report body in `references/qa-dialogue.md` (Phase 2.5) and confirm via `AskUserQuestion` (options: `Confirm verdict` / `Adjust` / `Abort`). On `Adjust`, re-score with the user's overrides and re-present.

**Verdict A fast-path:** when the verdict is A (single-story, no new stories to create), use the verdict-A combined prompt — one `AskUserQuestion` gate covers both the verdict and the (trivial) story set. **Skip Phase 2.5.5 entirely and proceed to Phase 3 on `Proceed`.** Verdicts B / D still flow through Phase 2.5.5 separately because the story set adds real information (new stories).

### 2.5.3 Verdict C (NEW-FEATURE) — Defer to /ck-code:design

A new feature (no epic covers it) must enter the **normal flow** — `design` → `team` → `plan` — not jump straight to story planning. Print the deferral prompt from `references/qa-dialogue.md` (Phase 2.5b), which recommends `/ck-code:design <spec-or-feature-description>` first (it produces the architecture docs that `plan` later consumes). **STOP** unless the user explicitly forces the fix flow (which falls through to verdict D handling). Do NOT create stories under verdict C — `design` then `plan` handle that with full architecture context.

### 2.5.4 Verdict E (PLANNED-IN-FUTURE) — Defer to /ck-code:build

Print the deferral prompt from `references/qa-dialogue.md` (Phase 2.5e). Default action is to **STOP** and recommend `/ck-code:build <future-story-path>` for the highest-scoring `todo` story in `future_coverage_matches`. The user may choose `PROCEED ANYWAY` to force the fix flow — in that case fall through to the original verdict (A / B / D) computed from `active_scores` and continue. Do NOT create stories under verdict E — the planned story already exists.

### 2.5.5 Verdicts B / D only — Confirm Story Set

_(Skipped for Verdict A — the combined prompt in Phase 2.5.2 already covers it.)_

Present the story-set confirmation from `references/qa-dialogue.md` (Phase 2.5c) listing every story to UPDATE (flip to `bug`) and, for verdict D, every missing-functionality story to CREATE **via `/ck-code:plan --quick`**. Confirm via `AskUserQuestion` (`Proceed` / `Adjust` / `Abort`).

## PHASE 2.6: CREATE MISSING STORIES (verdict D only)

**Goal:** Scaffold the missing-functionality stories through the purpose-built skill, not inline.

For each missing-functionality slot identified in 2.5.1, invoke `/ck-code:plan --quick "<one-line brief distilled from the bug>" --epic NN` (target epic from the scope analysis). `plan --quick` (its single-story mode) writes the story file's frontmatter and regenerates the views — `fix` never writes stub story files or index rows itself. The created story stays `todo` (real feature work planned later); it is NOT part of this bug's `bug`-status set. If `plan --quick` fails, tell the user the scaffold failed and continue triaging the real bug on the existing story only.

## PHASE 3: SKILL DETECTION & CONTEXT LOADING

**Goal:** Load the right expert and guide skills for the affected code.

### 3.1 Detect & Load Skills

Follow the shared procedure in [`skill-detection.md`](../../references/skill-detection.md). Experts/guides are matched by each present skill's `paths`/`keywords` frontmatter — the slug set is project-derived, not fixed. For bug-fix flows, **`expert-qa`, `expert-qa-project`, AND `expert-analyst` are always loaded** (analyst drives root-cause analysis), and `guide-conventions` always loads when present. When no project skill exists, the shared **team gate** ([`team-gate.md`](../../references/team-gate.md)) offers `Run /ck-code:team first` / `Continue without experts this time` / `Never ask in this project`; the last writes `experts: none` to `_ck-code/tasks/SETTINGS.md`, after which the gate never fires. Architecture-doc reads (Step 1) and skill loads (Step 4b) must each be issued as a single parallel tool-call message — see the batching notes in `skill-detection.md`.

### 3.2 Prepare Systematic Debugging Approach

Before any diagnosis, form a structured investigation plan:

1. Read the failing code path from entry point to point of failure.
2. List all assumptions the code makes at each step.
3. For each assumption, identify how it could be violated.
4. Form a hypothesis for the root cause **before** reading more code.
5. Only then read deeper to confirm or disprove the hypothesis.

This prevents "grep-driven debugging" — reasoning about a fix without understanding why it broke.

## PHASE 4: QA REPRODUCTION & DIAGNOSIS

**Goal:** QA expert reproduces the bug and confirms diagnosis. This is the heart of `fix`.

**Always delegate reproduction to `ck-code:qa-validator`** (Haiku) — it writes the minimal
failing test and returns a root-cause hypothesis, keeping verbose test output off the
orchestrator. The dispatch call is
[agent-prompts.md § Reviewer](../build/references/agent-prompts.md#reviewer-s5-and-p7)
(its `fix` variant: bug description instead of a review, one failing test, no verdict
line). Do the steps below inline **only** when that subagent_type is unregistered.

### 4.1 Locate the Buggy Code

Dispatch `ck-code:context-scout` with the bug symptom and the story's `files` list as hints; it returns the suspect files, the execution path and the existing tests as `file:line` citations ([cheap delegates](../../references/subagent-fanout.md#cheap-delegates--the-main-agent-never-explores-or-researches)). Read only the line ranges it cites — never grep or trace the codebase in this context.

### 4.1.5 Parallel hypothesis investigation (fan-out decision — take it before tracing)

Decide and announce this branch in one line before tracing any suspect path. When diagnosis spans multiple subsystems (Phase 2.5 verdict **B**/MULTI-STORY or **D**/MIXED) or Phase 3.2 produced **≥2 plausible competing root causes**, dispatch one **read-only** investigator per hypothesis (cap 2–4) following the investigation variant in [subagent-fanout.md](../../references/subagent-fanout.md) — `model: haiku`, since tracing a suspect path is mechanical. Each agent traces ONE suspect path and returns `{hypothesis, confidence, file:line evidence, confirm/refute}` — no edits. The orchestrator converges the reports to the **single** highest-confidence root cause before 4.2 (never carry two forward). Skip entirely for verdict A or any obvious single-cause bug — go straight to 4.2. **A leftover competing root cause is a complexity signal** — it forces the manual hand-off at Phase 6.2.

### 4.2 Reproduce the Bug — write a FAILING test (the fix→build contract)

1. **Check existing tests** for this scenario: passes → test is wrong/insufficient; fails → confirms the bug; no coverage → gap identified.
2. **Write a reproduction test that FAILS because of the bug.** Format: `Test: "should [expected behavior] when [trigger condition]" → Currently FAILS with: [actual behavior]`.
3. **Run the reproduction test** — confirm it fails.

This failing test is the concrete **RED target `build` takes to GREEN** — it stays in the working tree and its name is recorded in the Bug Report. **The diagnosis is not complete without it.** `fix` writes this test but never writes the source fix — that is `build`'s job.

### 4.3 Root Cause Analysis

Produce a diagnosis block with: Symptom, Reproduction (test), Root cause, Location (file:line), Why it happened (logic error / missing check / wrong assumption / etc.), Impact scope.

### 4.4 Check for Related Issues

Grep for similar patterns that might share the bug; check whether the root cause affects other acceptance criteria; list related issues by `file:line` flagged as "same pattern" or "similar but not identical". **Do NOT open those as separate work here** — document them and tell the user to run `/ck-code:fix` on those separately.

### 4.5 Record Bug Details into Story Files

Immediately after diagnosis, append the Bug Report section to **every story file in scope** (single story for verdict A; all stories in the confirmed set for B / D). Use the same `Bug ID` (`BUG-YYYYMMDD-NN`) across all of them. The story's pre-bug status becomes the frontmatter `prior_status` at the Phase 6.1 flip. **The frontmatter `prior_status` is authoritative** — it is the only value `build` restores from; the Bug Report's `Prior status:` line is an informational copy for human readers and is never read back. Bug Report status: `DIAGNOSED`. Templates: `references/bug-section-template.md` (Phase 4.5 single-story / Phase 4.5b multi-story). This creates a permanent record of the bug and its diagnosis before any fix begins.

### 4.6 Present Diagnosis to User

Present the diagnosis report from `references/qa-dialogue.md` (Phase 4.6) and confirm via `AskUserQuestion` (`Confirm & continue` / `Investigate more`). On `Investigate more`: ask which aspect to investigate, run more analysis, re-present.

## PHASE 5: FIX PLAN (the build contract)

**Goal:** Write a concrete, build-consumable Fix Plan into the story. `fix` plans; `build` implements.

### 5.1 Design the Minimal Fix

The plan must describe the **smallest possible change** that resolves the root cause — no refactoring, no features, no "improvements" to unrelated code. Produce a Fix Plan stating: **Strategy** (what to change and why it fixes the root cause), **Files to modify** (exact paths, minimal), **Test target** (the Phase 4.2 reproduction test that must go GREEN), **Risk** (`LOW` / `MEDIUM` / `HIGH`), and any **SOLID note** (if the minimal fix must bend a principle, name the smallest abstraction that avoids it — `build` verifies SOLID against the diff).

This plan is the contract `build` (Bug-Fix Mode) executes verbatim. Vague plans force `build` to re-diagnose — be specific enough that another skill can implement it without guessing.

### 5.2 Record the Fix Plan in Story Files

Append the Fix Plan subsection to the Bug Report section created in Phase 4.5 — in **every** story file in scope. Bug Report status stays `DIAGNOSED` (fix does not apply the fix). Template: `references/bug-section-template.md` (Phase 5.2).

### 5.3 Confirm Fix Plan

Present the proposed-fix prompt in `references/qa-dialogue.md` (Phase 5.3) and confirm via `AskUserQuestion` (`Record & route` / `Adjust` / `Abort`).

## PHASE 6: FLIP TO BUG & ROUTE

**Goal:** Flip the story frontmatter to `bug` (the views regenerate themselves), then route the fix — auto-build when easy, hand off when complex.

### 6.1 Flip status to bug (frontmatter + regenerate)

For **every existing story in scope** (verdict A: one; B / D: all matched existing stories — never the `todo` stories created in Phase 2.6):

1. Flip the frontmatter and regenerate in one call (every story in scope may be listed at once):

   ```bash
   ck-story set <story-path> [<story-path>…] status=bug prior_status=<the status before this bug>
   ```

   `prior_status` is `done` or `in-progress` — the status the story held **before this bug**.

   **A story already at `status: bug`** (a second defect, or a re-triage of the same one)
   keeps the `prior_status` it already carries: pass `status=bug` alone and leave that field
   untouched. **Never write `prior_status=bug`** — `build` restores from it at Phase 8.6, and
   `bug` there strands the story in the state it just left. If such a story carries an
   **empty** `prior_status`, do not guess: ask (`AskUserQuestion`, `done` / `in-progress`)
   which status the fix should restore, and write the answer.

   The story frontmatter is the single source of truth for the flip — do NOT hand-edit `STORIES_INDEX.md`, `EPICS_INDEX.md`, or any epic file, and never stage or commit a view — they are gitignored. **Leave `pr:` and `delivery:` exactly as they are** — a bug does not un-merge anything, and a defect found in shipped code is `status: bug` + `delivery: merged`. There is no `prior_delivery`, because the axes are independent; `ck-story` refuses any field outside the state set, so a stray `delivery=` is caught rather than written.
2. `ck-story` runs `ck-index` and `ck-project sync` for the plan itself — there is no separate regenerate step to remember.

   The generator rolls both views forward from the frontmatter — a `bug` story counts as not-done, so its epic rolls to `IN PROGRESS` automatically (see [`data-model.md`](../../references/data-model.md)). The views are disposable: a pure function of the frontmatter, regenerated on the next read if stale. The story files are the state; `fix` leaves them in the working tree with the test and the Bug Report for `build` to commit with the fix. The board is one more such view: the sync moves the card to the **Bugs** column — its own column, because a diagnosed bug is actionable work, not something waiting on a dependency — and a board failure is reported without blocking the triage ([`github-projects.md`](../../references/github-projects.md)).

### 6.2 Auto-Build Eligibility Gate

Decide AUTO-BUILD vs MANUAL hand-off. **AUTO-BUILD only when ALL hold:**

- [ ] Verdict **A** (exactly one existing story in scope).
- [ ] **Single confirmed root cause** — no leftover competing hypothesis from 4.1.5.
- [ ] Fix Plan **Files to modify ≤ 3** (small blast radius).
- [ ] Fix Plan **Risk = LOW**.
- [ ] No new story (Phase 2.6) and no `design` were needed.

If **any** box is unchecked, it is a **MANUAL hand-off** (complex). Multi-story (B / D), high-risk, large-diff, or uncertain-cause fixes always stop for a manual build.

### 6.3 Route

- **AUTO-BUILD** → announce with the Phase 6 auto-build prompt in `references/qa-dialogue.md`, then hand off to `/ck-code:build <story-path>` per [`skill-invocation.md`](../../references/skill-invocation.md) — one question, the story path already resolved. On **Run it**, `build` detects the `bug` status, enters **Bug-Fix Mode**, takes the reproduction test RED → GREEN per the Fix Plan, runs SOLID + QA + manual-test, ships, and restores the story's `prior_status`. On **Skip**, the story stays at `status: bug` and everything is recorded. `fix` ends here either way.
- **MANUAL hand-off** → print the manual-build prompt in `references/qa-dialogue.md` (Phase 6 manual). Recommend `/ck-code:build <primary-story>` (the highest-scored story) and **one run per remaining story**; a multi-story bug is not one build. Only when every story of the set sits in the **same epic** may they go as one `/ck-code:build <ids>` batch — PARALLEL MODE is scoped to a single epic and refuses a cross-epic set at P1. **STOP** — everything is recorded; the user runs `build` when ready. Do NOT implement the fix inside `fix`.

## HARD GATES (cross-phase contract)

Each gate is enforced inside its phase; this is the checklist.

- [Version gate](../../references/version-gate.md) — inlined in Phase 0. BLOCK halts the skill.
- **Phase 2.5** — scope analysis mandatory, even with an explicit story path.
- **Phase 4.1.5** — the hypothesis fan-out decision is announced before tracing any suspect path ([subagent-fanout.md](../../references/subagent-fanout.md)); investigators are read-only, `model: haiku`.
- **Phase 2.5.1** — score `todo` rows too; a `todo` match triggers verdict E.
- **Phase 2.5.2 / 2.5.5 / 4.6 / 5.3** — `AskUserQuestion` confirmation gates; never write without an explicit confirm. Under `--auto`, [auto-mode.md](references/auto-mode.md) decides each one.
- **Phase 2.6** — missing stories are created by `/ck-code:plan --quick`, never inline.
- **Phase 4.2** — a failing reproduction test is mandatory before Phase 5; it is the RED target `build` inherits.
- **Phase 6.1** — the flip is one `ck-story set <story…> status=bug prior_status=<prev>` call, which writes the frontmatter and regenerates; never hand-edit, stage or commit a generated view.
- **Phase 6.2 / 6.3** — the Auto-Build Eligibility Gate is deterministic; a single unchecked box forces MANUAL hand-off (`--auto`: `NEEDS YOU`, per its table).

### Scope discipline (cross-cutting)

- **`fix` never writes the source fix** — it diagnoses, writes the failing test + Fix Plan, and hands implementation to `build` (Bug-Fix Mode). It writes test files, story bodies, and story frontmatter only — never a generated index cell.
- **Never diagnose a bug from another story inline** — document it in the Phase 4.4 related-issues note for a separate `/ck-code:fix` run.
- **Never create stories inline** — verdict D missing functionality goes through `/ck-code:plan --quick` (existing epic); verdict C (no epic) goes through `/ck-code:design`.
- **Verdict E (PLANNED-IN-FUTURE)** → defer to `/ck-code:build <future-story>`; `PROCEED ANYWAY` bypasses no other gate.

### Universal

- **Never reference AI, Claude, or generated-by notes** in any git or GitHub artefact — [full rule](../../references/no-ai-references.md).
- **Always use the same `Bug ID`** (`BUG-YYYYMMDD-NN`) across every in-scope story.
- **Always record `prior_status`** in the story frontmatter so `build` can restore it — never
  as `bug`, and never overwritten on a story that is already `bug` (§ 6.1).
- **Always relay `ck-index: WARN` lines** printed by `ck-index` — a skipped story is invisible in every generated view while its file still exists ([stories-index.md](../../references/stories-index.md)).
- **Always change frontmatter through `ck-story set`** — it regenerates the local views (`ck-index`) and syncs the board (`ck-project sync`) in the one call ([`github-projects.md`](../../references/github-projects.md)). Never commit a view.
- **Always treat the frontmatter `prior_status` as authoritative** — the Bug Report's `Prior status:` line is informational only.
- **Always output in English.**
- **Never search the codebase or research a technology in this context** — `ck-code:context-scout` and `ck-code:researcher` (haiku, low effort) do it and return a compact brief ([cheap delegates](../../references/subagent-fanout.md#cheap-delegates--the-main-agent-never-explores-or-researches)).

---

## NEXT

- **Easy fix** → `fix` already invoked `/ck-code:build <story>`; follow `build` through to `/ck-code:ship`.
- **Complex fix** → run `/ck-code:build <primary-story>` (or `/ck-code:build <ids>` for several at once) when ready; `build` enters Bug-Fix Mode, implements the recorded Fix Plan, and restores the story's `prior_status`.

To drive an auto-build regression loop autonomously, the user can set `/goal "the new regression test passes and the full suite stays green"` (cheap verifier model). See [native-commands.md](../../references/native-commands.md).
