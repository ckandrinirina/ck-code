# QA Validation — report and result (inline fallback only)

Read only by a `build` with no `Agent` tool that runs the review itself, after Steps 0–6 of [qa-validation.md](qa-validation.md). The `ck-code:qa-validator` agent never reads it.

## Step 7 — Present QA report

Emit a QA Report with:

- Per-criterion PASS / FAIL.
- Background run: its id, and its result once it has one.
- Redundancy check (scan ran; findings, if any).
- Test-prune check (scan ran; tests pruned, if any).
- Architecture compliance.
- Edge-case coverage.
- Issues Found table (severity).
- Final **Verdict: PASS / NEEDS FIXES**.

Skill-specific report templates: `build/references/output-blocks.md` (Phase 7)
or `fix/references/qa-dialogue.md` (the fix diagnosis report, Phase 4.6).

## Step 8 — Handle the result

**PASS (no issues):** mark the QA task `completed`, proceed to the
calling skill's completion phase.

**NEEDS FIXES** — track iteration count (max 3):

- **Iteration < 3:** announce `[N]/3`, fix each issue (for a behaviour
  defect, write its failing test first if none exists, then fix code; a quality, lint or
  architecture finding gets no new test), re-run any refactor pass, commit,
  then review again from Step 1 beside a new background run.
- **Iteration = 3:** **escalate to user** with three options:
  - **A) FIX MANUALLY** — apply specific fixes the user suggests.
  - **B) ACCEPT AS-IS** — proceed, recording each remaining issue under the story's
    Implementation Summary `### Notes` (bug-fix flow: under the Bug Report `### Resolution`).
  - **C) ABORT** — stop work and run `ck-story set <story-path> status=todo`, which writes the frontmatter and regenerates the views. A bug-fix flow instead leaves `status: bug` untouched — flipping it to `todo` discards the diagnosis, the Fix Plan and `prior_status`.

Exact wording for the escalation lives in the calling skill's references
(`build/references/output-blocks.md` or `fix/references/qa-dialogue.md`).

- **Iteration cap is 3.** Never silently continue past iteration 3 — always escalate.
