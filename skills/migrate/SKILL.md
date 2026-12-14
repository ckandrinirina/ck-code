---
name: migrate
description: Use when the version gate has blocked an older ck-code project (layout v7) or plan folders share an epic number, when a ck-code-lite project or a stopped /ck-oneshot:shot run should move to ck-code, or when a slow test suite needs trimming (--tests).
argument-hint: "[--tests] [--dry-run]"
effort: medium
allowed-tools: Bash(ck-migrate*) Bash(ck-qa*) Bash(ck-heavy*) Bash(git log*) Bash(ck-bootstrap*) Bash(ck-index*) Bash(ck-doctor*) Bash(git status*) Bash(git add*) Bash(git commit*) Bash(git mv*) Bash(git branch*) Bash(git rev-parse*) Bash(git ls-files*) Bash(gh pr list*) Bash(gh issue list*) Bash(find*) Bash(grep*) Bash(ls*) Bash(awk*) Bash(sed*) Bash(sort*) Bash(wc*) Bash(date*) Bash(mkdir*) Bash(mv*) Bash(rm*) Bash(rmdir*) Skill
hooks:
  PreToolUse:
    - matcher: Bash
      hooks:
        - type: command
          command: "\"${CLAUDE_PLUGIN_ROOT}\"/scripts/no-ai-guard.sh"
---

# Migrate — Upgrade a Project to the v8 Layout

Converts an older ck-code project, a ck-code-lite project or a stopped one-shot run to the
**v8 layout** ([`data-model.md`](../../references/data-model.md)): every ck-code file under
`_ck-code/`, a plan record in each
`_ck-code/tasks/<plan>/OVERVIEW.md`, generated views kept out of git, and a stable
`_ck-code/tasks/VERSION.md` stamp. The [version gate](../../references/version-gate.md) of every
change-producing skill routes older projects here. This skill never gates itself.

Four paths — `--tests` picks TESTS, Phase 1 picks the others:

| Path | Source | How |
|---|---|---|
| **V7** | a v7 project at the root (`tasks/`, `docs/architecture/`) | `ck-migrate v8`, the tested deterministic converter: moves everything into `_ck-code/` |
| **RENUMBER** | one epic number used by more than one plan folder, on any layout | [references/renumber-epics.md](references/renumber-epics.md), then its own commit |
| **TESTS** | `--tests`: any project with a test suite, whatever its layout | [references/test-trim.md](references/test-trim.md) — fewer, faster tests that catch the same bugs; production code untouched |
| **LITE** | a ck-code-lite plan (`_ck-code-lite/tasks/PLAN.md`, or `tasks/PLAN.md` from before lite 1.28.0), or a one-shot run that stopped before its hand-over (`.ck-oneshot/PLAN.md`) | [references/lite-migration.md](references/lite-migration.md), straight to v8 |

Every path ends in **one revertable commit**. Rollback is `git reset --hard <sha>` with
the SHA Phase 0 records. `--dry-run` makes the whole run read-only.

## PROGRESS TRACKING

Open a task list as the first action of Phase 0, one task per phase (`TaskCreate`;
`TodoWrite` only where the session has no `TaskCreate`) this run will
execute. Flip each to `in_progress` when it starts and `completed` when its gate passes,
and drop a phase the routing skips. Never batch the updates to the end.

## PHASE 0: SAFETY GATE (hard)

1. **Resolve `--dry-run` first.** With it, announce `Dry run: reporting only, nothing will
   be written.` and carry the flag into every phase. A dry run needs no clean tree and
   skips steps 2–3.
2. **Clean tree required.** Run `git status --porcelain`. Ignore untracked generated
   views (`EPICS_INDEX.md`, `.gitignore`, `*/STORIES_INDEX.md` under `tasks/` or `_ck-code/tasks/`),
   which a session may have written; `ck-migrate` ignores the same. Anything else → STOP and
   ask the user to commit or stash first.
3. **Record the rollback SHA** with `git rev-parse HEAD` and report it. Nothing is
   committed here. Phase 5 compares `HEAD` against it.

## PHASE T: TRIM THE TEST SUITE (`--tests` only)

Skips Phases 1–4: the layout is not read and nothing is converted. Open
[references/test-trim.md](references/test-trim.md) and follow T1–T5 whole, carrying
`--dry-run`. Its T3 question is this path's confirmation, its commit the one revertable commit,
and its T5 the report; then Phase 5's commit assertion alone.

## PHASE 1: DETECT AND PREVIEW (read-only)

Run the Tier-2 probe of [`version-gate.md`](../../references/version-gate.md#tier-2--full-detection-only-when-the-stamp-is-missing-or-stale)
verbatim, whatever the stamp says: a v8 stamp does not rule out colliding epics or nested
team skills. Also read the stamp's `layout:` line. The first row that matches wins:

| Probe result | Route |
|---|---|
| `NEWER` | **Refuse.** Print the version gate's NEWER message (update the plugin with `/plugin update ck-code@ck-marketplace`, then restart) and stop. Never convert a newer layout down. |
| `LITE` or `ONESHOT` ([lite-migration.md § Detection](references/lite-migration.md#detection-skill-phase-1)), and `find tasks _ck-code/tasks -mindepth 2 -maxdepth 2 -name epics` finds a folder | **Stop.** A half-migrated project: report both, never merge a lite plan into an existing plan. |
| `LITE` or `ONESHOT` | **LITE** path, Phase L. |
| `V6`, or a stamp reading `layout:` v6 or older | **Refuse.** Print `This project uses a ck-code layout older than v7. Install ck-code 7.36.x, run /ck-code:migrate there, then update to ck-code 8.` and stop. |
| `LEGACY` and the stamp is `layout: v8` | **RENUMBER** path, Phase R: open [renumber-epics.md](references/renumber-epics.md), follow it, commit, then Phase 4 and 5. |
| `V7`, or no marker with a stamp other than `layout: v8` | **V7** path, Phase 2. |
| no marker and `layout: v8` | Already v8. Report it, run Phase 4 (the guard), then Phase 5. |

**Preview and confirm.** For the V7 path, run `ck-migrate v8 --dry-run` and show its
output whole: every move into `_ck-code/`, every plan record it writes, every epic that loses `integration:`, the
views it untracks, the spec and design-system moves, and the new stamp. For LITE, name the
source (and, for `ONESHOT`, that the one-shot run ends for good) and the phases that will run.

With `--dry-run`, skip the question and continue in dry-run mode. Otherwise ask once with
`AskUserQuestion`: "Migrate this project to the ck-code v8 layout? It lands as one commit;
rollback is `git reset --hard <sha>`." Options `Migrate` / `Cancel`. Cancel stops the run.

## PHASE 2: V7 → V8

```bash
ck-migrate v8 --commit
```

It commits `chore(ck-code): migrate the project to layout v8`. What it guarantees:

- `tasks/`, `docs/architecture/`, `docs/specs/`, `docs/replica/` and `docs/design-brief.md`
  move into `_ck-code/` with `git mv`, so history follows, and every such path written inside
  the moved Markdown and JSON is rewritten. A target that already exists is refused.
  The run ends there, with the stamp.

- It keeps each file's formatting. Frontmatter and JSON edits are line edits, so the
  diff shows only the keys that moved.
- Each `PROJECT_OVERVIEW.md` / `FEATURE_OVERVIEW.md` becomes `OVERVIEW.md` with the plan
  record. The level is the widest its epics used (`feature` → `plan`), and mixed levels
  are reported as a `note` line.
- An existing `feat/<plan-folder>` branch (local or on origin) is kept in the record's
  `branch:`. Otherwise a plan-level plan records `plan/<slug>`.
- Each `EPIC.md` loses `integration:` and keeps its `## Dependencies` prose, which
  records why one epic waits on another.
- The views leave git, `_ck-code/tasks/.gitignore` is written, and `ck-index` regenerates them.

Relay every `ck-migrate:` and `ck-index: WARN` line. On `ERROR`, relay it and stop: the
tree may hold a partial conversion, so name `git reset --hard <sha>` as the way back.

**Dry run:** the Phase 1 preview was the whole of it. Go to Phase 5.

## PHASE R: RENUMBER COLLIDING EPICS

Open [references/renumber-epics.md](references/renumber-epics.md) and follow it. On a `V7` project that also fired `LEGACY`, run
it after Phase 2 and fold it into that commit (`git commit --amend --no-edit`). On a v8 project it is its own commit.
**Dry run:** the file's read-only steps only.

## PHASE L: LITE → V8

Open [references/lite-migration.md](references/lite-migration.md) before L1; every
mapping, template pointer and banner lives there. Always inline: a lite plan is small by
contract, so nothing fans out.

- **L0 — One place.** `ck-migrate lite` moves an older lite project's files, or a stopped
  one-shot run's, into `_ck-code-lite/` (staged, not committed). Already there → it says so.
- **L1 — Read the source.** `_ck-code-lite/docs/ARCHITECTURE.md` whole (one screen by contract) and every
  area doc its `## Areas` table lists, then the task rows and headers
  (`grep -n '^| T-' _ck-code-lite/tasks/PLAN.md`, `grep -n '^## T-' _ck-code-lite/tasks/PLAN.md`), each task section
  by offset.
- **L2 — Grouping (hard gate).** Propose the epics with the `T-NN → EE-SS` column and ask
  (Accept / Single epic / Adjust). Write nothing before the answer; on Adjust, re-present.
- **L3 — Plan folder.** `OVERVIEW.md` with its record, `ROADMAP.md`, one `EPIC.md` per
  epic, one story per task, bodies verbatim. `blocked` tasks become `todo`.
- **L4 — Architecture docs.** Split `_ck-code-lite/docs/ARCHITECTURE.md` into the global docs and write
  one feature doc per epic — from its area doc when an area seeded the epic, else a stub.
  Never invent detail lite never recorded. A `_ck-code/docs/design-system/` cache is `git mv`ed to
  `_ck-code/docs/architecture/design-system/` unchanged; `_ck-code/docs/design-brief.md` stays.
- **L5 — Views, stamp, retire.** Write `_ck-code/tasks/.gitignore`, run `ck-index` (the views stay
  uncommitted), stamp `layout: v8` with `requires: ck-code >= 7.36.0`, then retire the lite files
  with `ck-migrate lite --retire <plan-folder>`, the L2 ID map on stdin
  ([§ Retiring](references/lite-migration.md#retiring-the-lite-artifacts)), and offer the
  `.claude/settings.json` plugin swap (one `AskUserQuestion`, applied only on Swap).
- **L6 — Commit** after Phase 4:
  `git add -A && git commit -m "chore(ck-code): migrate the ck-code-lite project to layout v8"`.

**Dry run:** L0 runs as `ck-migrate lite --dry-run`; L1 reads the sources where they are now;
L1 and L2 run as written (the grouping map is the point of the preview).
Then print every file L3–L4 would create, and run `ck-migrate lite --retire <plan-folder> --dry-run`
with the map for the renames and banners. Create nothing, and never offer the plugin swap.

## PHASE 4: GUARD

Run `ck-bootstrap check`. When it reports the guard `MISSING` or the hook `NOT wired`,
run `ck-bootstrap install`, then stage `.claude/ck-code-required.sh` and
`.claude/settings.json` into the migration commit: before the L6 commit on the LITE path,
or with `git commit --amend --no-edit` after Phase 2. A present guard stays as it
is. On an already-v8 project with nothing else to do, commit the guard alone as
`chore(ck-code): install the ck-code-required guard`.

`ck-bootstrap install` sets `"ck-code@ck-marketplace": true` whatever the lite Swap
answer was ([lite-migration.md](references/lite-migration.md#plugin-swap)).

**Dry run:** report what `check` found and whether install would run.

## PHASE 5: VERIFY + REPORT

- The path taken and the source layout, and every line `ck-migrate` printed (plan
  records, levels, kept `feat/` branches, untracked views).
- LITE: the report additions of [lite-migration.md](references/lite-migration.md#report-additions).
- Run `ck-doctor` and relay any ERROR row. Epic ids, story ids and dependencies must be
  clean after a renumbering.
- Confirm `_ck-code/tasks/VERSION.md` reads `layout: v8`, no `tasks/` or `docs/architecture/`
  is left at the root, and the guard is committed.
- **Assert the commit landed.** `git rev-parse HEAD` must differ from the Phase 0 SHA, and
  `git status --porcelain` must be empty apart from ignored views. Otherwise print
  `⛔ Migration ran but nothing was committed — the conversion is sitting uncommitted in the working tree.`,
  name the commit command of the path taken, and never report the migration complete.
- Rollback: `git reset --hard <sha recorded in Phase 0>`.
- Nothing was written to GitHub.

**Dry run:** report everything as *would* statements, skip the commit assertion, and end
with `Dry run — no file was written. Re-run /ck-code:migrate without --dry-run to apply.`

## RULES

- **`--dry-run` writes nothing, anywhere**: no file, stamp, `ck-index`, `git mv`, branch rename, settings edit or commit.
- **Never run on a dirty tree** (Phase 0). Untracked generated views do not count.
- **Never commit in Phase 0**; the rollback point is the SHA already at `HEAD`.
- **One revertable commit per migration.**
- **Always assert the commit landed** (Phase 5).
- **Never migrate a `NEWER` layout** — tell the user to update the plugin.
- **Never re-derive what `ck-migrate` does** in prose or by hand; run it, and read its dry-run before the real run.
- **Never write to GitHub during a migration** — stale `[EE-SS]` issue titles are reported, never edited.
- **Never commit a generated view.** `STORIES_INDEX.md` and `EPICS_INDEX.md` stay behind `_ck-code/tasks/.gitignore`.
- **Always relay `ck-index: WARN` lines** — a skipped story is invisible in every view while its file still exists.
- **Never renumber the oldest plan, rename a branch that has an open PR, or rewrite an id in prose without asking** (Phase R).
- **Never merge a lite plan into an existing plan folder**, never write epics before the L2 grouping is confirmed, and never leave `_ck-code-lite/tasks/PLAN.md` live after a lite migration.
- **Never write, truncate or hand-edit a lite file** — `ck-migrate lite --retire` renames and banners them and proves every line stayed; a lite file rewritten to its banner alone loses the plan for good.
- **Never take over a one-shot run that is still `issues` mode** — `.ck-oneshot/mode` reading `issues` belongs to a lite or plain project's issue run, not a plan to convert.
- **`--tests` never edits production code, never removes the only test of a logic behaviour or a regression test, and never commits on a red suite or a coverage drop** — every removal names the test that still covers its path ([test-trim.md](references/test-trim.md#t2--findings-highest-payoff-first)).
- **Never edit `.claude/settings.json` without the Swap confirmation**, and never touch a key other than the two `enabledPlugins` entries and, on Swap, the lite guard's own `SessionStart` entry. `ck-bootstrap install` is exempt, so the report names the final value of both keys.
