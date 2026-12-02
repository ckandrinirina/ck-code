# `--publish` — what `ck-issues` publishes

Reference for PUBLISH MODE (PHASE P below, P2–P5). **You do not build these bodies** —
`ck-issues` assembles them from the plan files and posts them. This file documents what
it emits, so you can describe it before the run and verify it after, plus the summary
shape for P5.

Every section is copied verbatim from the plan file; a section that is empty or absent
is omitted rather than emitted blank.

## Write-back — linkage by number

After creating an issue the script writes its number into the matching frontmatter, so
`/ck-code:ship` resolves issues by number instead of by title:

- the **plan** issue → the plan record `OVERVIEW.md` `issue:`;
- an **epic** issue → that epic's `EPIC.md` `issue:` (the line is added if absent);
- a **story** issue → that story file's `issue:`.

`ck-index _ck-code/tasks/<plan>` then runs automatically, since frontmatter changed. A file that
already carries an `issue:` is **reused, never republished** — this is what makes a
re-run the correct way to finish an interrupted publish.

## Mode `plan` — 1 issue

Title `Plan: <title>` (the `OVERVIEW.md` frontmatter `title:`, else its `# ` heading, else
the folder name), label `plan`. The number is written to `OVERVIEW.md` `issue:`; no epic or
story issue is created.

| Section | Source |
|---|---|
| `## Overview` | `OVERVIEW.md` `## Vision`, else `## Overview`, else `## Description` |
| `## Epic NN: Title` (one per epic) | `EPIC.md` frontmatter `description`, then its stories as `- [ ] [EE-SS] Title (SIZE)` |
| `## Acceptance Criteria` | `OVERVIEW.md` `## Acceptance Criteria` |

## Mode `epics` — 1 issue per epic

Title `Epic NN: Title`, label `epic`. Stories are an in-body checklist only; **no story
issues are created**. The padded `[EE-SS]` token lets `/ck-code:ship` (its Phase 6.3) flip the
exact item without collisions (`[02-01]` ≠ `[02-10]`).

| Section | Source |
|---|---|
| `## Description` · `## Goals` | same-named `EPIC.md` sections |
| `## Stories` | `- [ ] [EE-SS] Title (SIZE)` per story |
| `## Acceptance Criteria` · `## Technical Notes` | same-named `EPIC.md` sections |

## Mode `stories` — full hierarchy

Epic issues are created **first** (story bodies cross-reference the epic number), each
with `- [ ] #TBD - Title` placeholders. Story issues follow in epic order, then story
order. A final pass rewrites every epic body with the real numbers:

```
## Stories
- [ ] #42 - Set up project scaffolding
- [ ] #43 - Implement WebSocket gateway
```

The same run attaches each story issue to its epic as a native **sub-issue**, which gives
the epic a progress bar and lets the board roll story cards up. That relink runs on
**every** invocation from the numbers currently in frontmatter, so a
run that died between the story issues and the relink is repaired by re-running.

Story issue — title `[EE-SS] Story Title`, labels `story` and `size/<S|M>`:

| Section | Source |
|---|---|
| `## Parent Epic` | `Belongs to #<epic issue> - <Epic Title>` |
| `## Description` · `## Acceptance Criteria` · `## Technical Notes` | same-named story sections |
| `## Files` · `## Dependencies` | frontmatter `files:` / `blocked_by:`, one bullet per entry |
| `## Size: S\|M` | frontmatter `size:` |

## P5 summary shape

Build it from the script's own output lines — never by re-reading the plan.

```
## Published to GitHub Issues

**Repository:** [owner/repo]
**Mode:** [plan | epics | stories]

[plan]  #[num] - Plan: [Title]   → OVERVIEW.md issue: [num]

[epics]
- #[num] - Epic 01: [Title]   → EPIC.md issue: [num]

[stories]
### Epic Issues
- #[num] - Epic 01: [Title]   → EPIC.md issue: [num]
### Story Issues
- #[num] - [01-01] [Title] (S) -> Epic #[num]   → story issue: [num]

### Quick Links
- All issues: [repo URL]/issues
- Plans:    [repo URL]/issues?q=label:plan
- Epics:    [repo URL]/issues?q=label:epic
- Stories:  [repo URL]/issues?q=label:story

**Total:** [count] issues created; [k] frontmatter `issue:` fields written; views regenerated.
```

When the script exited `1`, add the failing titles from its stderr and the exact re-run
command underneath — a partial publish is finished by re-running, not by hand-creating
the missing issues.

---

# Procedure — PHASE P

Read when `$ARGUMENTS` contains `--publish`; the SKILL.md routing (1.1) sent you here.

## PHASE P: PUBLISH MODE (`--publish`)

Publishes an existing `_ck-code/tasks/<plan>/` to GitHub Issues at the chosen granularity, then
**writes each new issue number back into frontmatter** (`issue:`) so `/ck-code:ship` later
resolves issues by number. (Phase 0 already gated.) What each mode's issues contain, and
the P5 summary shape: [issue-bodies.md](issue-bodies.md).

**Resolve the plan path.** A `_ck-code/tasks/<plan>/` path given → use it. Else the plan this run
just wrote (the NEXT hand-off passes it). Else `find _ck-code/tasks -mindepth 2 -maxdepth 2 -name
OVERVIEW.md`: one → use it and say so; several → ask which; none → tell the user to run
`/ck-code:plan` first.

| Mode | Issues created | Frontmatter write-back |
|---|---|---|
| `plan` | **1** issue for the whole plan (epics + stories as nested checklists) | plan issue → `OVERVIEW.md` `issue:` |
| `epics` | **1 per epic** (stories are an in-body checklist) | epic issue → each `EPIC.md` `issue:` |
| `stories` | epic issues **+** 1 per story, linked as native sub-issues | epic issue → `EPIC.md` `issue:`; story issue → story `issue:` |

### P1. Validate environment

```bash
gh auth status
gh repo view --json nameWithOwner -q .nameWithOwner
```

If either fails, stop and tell the user what to fix. The publish needs no `project` scope:
the board is `/ck-code:config board`'s job, never this mode's.

### P2. Preview the plan

`ck-issues` parses the plan — **never read the epic and story files yourself**. One dry run
reports everything the confirm prompt needs and creates nothing:

```bash
ck-issues _ck-code/tasks/<plan> --mode stories --dry-run
```

- the header line gives `N epics / M stories`, which is the issue count for **every**
  mode (`plan`=1, `epics`=N, `stories`=N+M);
- each `would create:` line is the exact title and label set;
- each `reused` line is a plan file whose frontmatter already carries an `issue:` — it
  will never be published twice, so a re-run after a partial publish is safe.

Only when `reused` lines are absent but the repo already holds `plan`/`epic`/`story` issues
(a publish whose write-back was lost) check for strays:
`gh issue list --state all --limit 200 --json number,title,labels`.

### P3. Select mode & confirm (ONE call)

Ask in a **single** `AskUserQuestion` call:

1. **Mode** — only when `--mode` was not passed: "How to publish this plan?" **plan**
   (1 issue), **epics** (1 per epic), **stories** (epics + one per story), each labelled
   with its count from P2.
2. **Confirm** — the repo, the plan, and the issue count: **Create** / **Abort**. Fold a
   **Skip duplicates / Proceed anyway** choice into this same call when P2 found strays.

Never a second round-trip.

### P4. Publish

One call does labels, issue creation, `issue:` write-back, the epic→story relink, native
sub-issue links and the `ck-index` regeneration:

```bash
ck-issues _ck-code/tasks/<plan> --mode <mode>
```

Options: `--repo OWNER/REPO` (default: current repo), `--pace N` (seconds between `gh`
calls, default `1`), `--no-index`.

Exit `0` = every issue created. Exit `1` = at least one `gh` call failed; the failing
titles are on stderr and everything else still published. **Re-run the identical command
to finish a partial publish** — entries with an `issue:` are reused, and epic bodies are
relinked from the current numbers on every run, so an interrupted run repairs itself.

Relay any `ck-issues: WARN` or `ck-index: WARN` line to the user — a warned story is
skipped by the publisher *and* invisible in every generated view.

### P4.1 Turn issue tracking on

The plan now has issues, so the project tracks them. When `_ck-code/tasks/SETTINGS.md` is absent or
does not read `github_issues: true`, write it: create the file with a frontmatter fence if
it is absent, else edit only that key. Every other key stays as it is. This is what lets
`ship` and `ck-project reconcile` close and tick these issues as work is delivered.

The published files (`OVERVIEW.md`, `EPIC.md`, story files, `_ck-code/tasks/SETTINGS.md`) are real
state: they travel with the next commit — `ship`'s, or a plain `chore(plan): record issue
numbers` commit when the user asks for one. The views `ck-issues` regenerated are never
staged.

### P4.2 Board

No board here. When `ck-project show` names no configured project, close with one line:
`Track these issues on a GitHub Projects board with /ck-code:config board.` — never a
question, never a board call. With a board already configured, run `ck-project sync
_ck-code/tasks/<plan>` once so the new cards land in the column each story's `status:` calls for;
a board failure never fails the publish.

### P5. Summary

Fill the summary shape from [issue-bodies.md](issue-bodies.md) for the mode
that ran, using the script's own output lines (`plan #X created → path`, `epic NN #X
created → path`, `story EE-SS #X created → path`) — they already name every issue number
and every file that received an `issue:`. Never re-read the plan to build the summary.
