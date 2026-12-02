# Plan — PHASE Q: quick single-story mode

Read when `$ARGUMENTS` contains `--quick`; the SKILL.md routing (1.1) sent you here. Phase 0 already gated.

## PHASE Q: QUICK SINGLE-STORY MODE

Adds one small story to an **existing epic**, no full cycle. (Phase 0 already gated.)

### Q.1 Locate plan & target epic

1. **`--epic NN` given** — resolve the plan **from the number**; it is unique
   project-wide, so exactly one folder can match and there is nothing to ask:

   ```bash
   find _ck-code/tasks -mindepth 3 -maxdepth 3 -type d -path '*/epics/NN_*'
   ```

   No match → show every epic with its plan and re-prompt. More than one match → the
   project has colliding epic numbers; stop and say to run `/ck-code:migrate`.
2. **No `--epic`** — `Glob "_ck-code/tasks/*/OVERVIEW.md"`; take the most recent. **No plan → redirect:**
   "No `_ck-code/tasks/` plan found. Run `/ck-code:plan <spec>` first." Stop. Multiple plans → ask
   which. Then list that plan's epic folders and ask which epic.
3. Take the provisional next story number of the target epic:

   ```bash
   ck-epic next-story NN
   ```

   It reads **story frontmatter `id:`** values — never a filename prefix, which can drift
   from its `id` ([`data-model.md`](../../../references/data-model.md)) — across this working
   tree, every branch, and the story numbers reserved on the remote, so a story a teammate
   added to the same epic on another branch is counted. Q.3 uses it; Q.4 reserves it.
   **No epic exists anywhere → redirect to full plan** — there is nothing to add to.

### Q.2 Capture intent

- **Brief** — a non-flag positional argument is the brief seed; else ask "What should
  this story do? (one or two sentences)". Reject empty.
- **Size** — S or M only. Default **S**. If the work is larger than M, stop and recommend
  `/ck-code:plan` — quick stories are by definition small.

### Q.3 Draft & confirm

Compute the ID: `EE-SS` where `EE` is the epic number and `SS` is the Q.1 step 3 value
(already the next free number, zero-padded). Slug = kebab-case of the brief, ≤ 5 words.

Draft the full story from [templates.md#story-template](templates.md#story-template):
title (title-case one-liner), description (1–2 sentences), 1–3 concrete testable
acceptance criteria, an ordered `## Implementation Tasks` list, 1–3 technical notes, and
the `files` frontmatter (best guess; `[]` if unknown — `build` fills it). Show the draft,
then gate with `AskUserQuestion` — "Add this story?" Options: **Confirm** / **Edit** /
**Cancel**. Loop on **Edit** (ask which section) until Confirm or Cancel. Write nothing
before Confirm.

### Q.4 Write the story file

After Confirm, reserve the number, then write — never the other way round:

```bash
ck-epic reserve-story NN _ck-code/tasks/<plan>
```

It prints the `SS` it reserved (`refs/ck-code/stories/<EE>-<SS>` on the remote). When it
differs from the draft's — a teammate took that number meanwhile — use the printed one in
the `id:` and the filename. Relay a `ck-epic: WARN` line and continue; it never blocks.

Path `_ck-code/tasks/<slug>/epics/NN_<epic-slug>/stories/SS_<story-slug>.md`, frontmatter
(`status: todo`, `size` S/M, `blocked_by` `[]` unless a dependency was named, `files`,
`issue:`/`pr:`/`delivery:`/`prior_status:` empty) + body with `## Implementation Tasks`.

### Q.5 Regenerate the views

Never cell-edit a view and never touch `EPIC.md` — the story list is generated:

```bash
ck-index _ck-code/tasks/<slug>
```

Print the created path and confirm the view regenerated (row `EE-SS`).

### Q.6 Hand-off (DIRECT, one ask)

Hand off to `/ck-code:build <the story path Q.4 wrote>` per
[`skill-invocation.md`](../../../references/skill-invocation.md) — one question with the path
already resolved: **Run it** (implement now, TDD + QA) / **Skip** (the story stays `todo`;
`/ck-code:track next` lists it). Never print a command list for the user to retype.

When `plan --quick` was itself invoked by `build` (or by `fix`), skip the question and
return: the caller is already on the chain and resumes with the new story.
