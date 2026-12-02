# Renumber colliding epics (Phase R)

Read by `migrate` when the probe's `LEGACY` marker fires (one epic number used by more than one plan), also on a v8 project.

An epic number, and therefore a story `id`, must be unique across every plan
([`data-model.md`](../../../references/data-model.md#epic-and-story-numbers-are-globally-unique)).
A no-op when no number is used by more than one plan.

**Dry run:** R1, R2, R3 and R5's grep are read-only. Run them and print the full old → new
map, the R3 result and the R4 rewrite table. No `git mv`, no frontmatter or prose edit, no
branch rename.

### R1 — Detect (read-only)

List the plans, sorted by folder name (plan folders are dated, so the sort is
chronological), and every epic folder:

```bash
find _ck-code/tasks -mindepth 2 -maxdepth 2 -name OVERVIEW.md \
  | sed 's|/[^/]*$||' | sort -u
find _ck-code/tasks -mindepth 3 -maxdepth 3 -type d -path '_ck-code/tasks/*/epics/*' | sort
```

`find`, never a `_ck-code/tasks/*/…` glob: an unmatched glob aborts under zsh and would report no
epics on a project that has some. A plan with no numbered epic folders is skipped: it
takes no offset.

**Divergence guard (hard).** A directory holding `epics/` but no overview file is
invisible to the plan list while still contributing story ids. If one exists, stop and
list it. The user adds the overview file or moves the folder, then re-runs.

### R2 — Compute offsets

Walk the plans in sorted order with `running_max` starting at 0:

```
offset(plan) = max(0, running_max + 1 - min(epic numbers of plan))
new(NN)      = NN + offset
running_max  = max(running_max, largest new(NN) in this plan)
```

- The oldest plan never renumbers, so its merged branches and published issues stay valid.
- A plan already above the running max keeps its numbers (offset 0).
- Gaps are kept, not densified: `01, 03` becomes `05, 07`.
- Idempotent: after one pass every offset is 0.

| Plan (sorted) | min | running_max in | offset | result | running_max out |
|---|---|---|---|---|---|
| `2026-01-10_project` | 1 | 0 | 0 | `01–04` unchanged | 4 |
| `2026-03-05_feature-billing` | 1 | 4 | 4 | `01–03` → `05–07` | 7 |

Present the full old → new id map, grouped by plan, before writing anything.

### R3 — Open-PR gate (hard)

```bash
git branch --list "epic/<oldNN>-*" "story/<oldEE>-*" "fix/<oldEE>-*"
gh pr list --head <branch> --state open --json number 2>/dev/null
```

If any affected branch has an open PR, stop and list them. The user merges or closes them
first, then re-runs. Never rename a branch out from under an open PR.

### R4 — Rewrite (mechanical)

| Artifact | Change |
|---|---|
| `epics/NN_<slug>/` | `git mv` to `epics/<new>_<slug>/` |
| `EPIC.md` frontmatter | `epic: NN` → `epic: <new>` |
| Story frontmatter | `id: NN-SS` → `<new>-SS`, `epic: NN` → `<new>` |
| Story `blocked_by:` | every entry rewritten with **that same plan's** offset |

Each `blocked_by` entry takes the offset of the plan that owns the story it names. `issue:` numbers are never touched.

Apply the whole map at once. Old and new ranges can overlap (`01→03` beside `03→05`), so
a sequence of substitutions re-hits values it just wrote:

- **Folders** move in two passes through a temporary prefix
  (`NN_slug` → `TMPnew_slug` → `new_slug`).
- **Frontmatter** is rewritten in one pass per file, each `epic:`, `id:` and `blocked_by:`
  number matched against the complete map once. Never one `sed` per number.

### R5 — Ids in prose (confirm, never blind-rewrite)

`ROADMAP.md`, the overviews and story bodies mention ids in free text, where `\d\d-\d\d`
also matches dates and versions. Grep the affected plans, present each candidate with its
suggested replacement, and apply only what the user confirms.

### R6 — Branch renames (offer)

For affected local branches that cleared R3, offer `git branch -m <old> <new>`. Declining
leaves an orphan branch, which `ck-doctor` reports.

### R7 — Carry into the report

The full id map, plans left unchanged, branches renamed or skipped, prose edits applied
or declined, and every story whose `issue:` is set: its published issue title still
carries the old `[EE-SS]` token. That is cosmetic, because `ship` resolves an issue by
its number, never its title. Nothing is written to GitHub.

## Report and rules

Report the R7 items, or "epic numbers were already unique". Commit the change on its own:
`git add -A && git commit -m "chore(ck-code): renumber colliding epics"`.

- **Never renumber the oldest plan**, and never renumber around a plan folder with no overview file.
- **Never rename a branch that has an open PR** (R3).
- **Never rewrite an id in prose without asking** (R5).

