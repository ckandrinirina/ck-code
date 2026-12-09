# Doctor — What Each Finding Means

Read by `doctor` only when it reaches this part of the run. Links to `#…` anchors not
defined here point into the skill's own SKILL.md.

## Findings

| Row | Means | Fix |
|---|---|---|
| `layout` (ERROR) | the stamp is missing or older than v8 — every change-producing skill blocks | `/ck-code:migrate` |
| `layout` (ERROR, newer) | the stamp is newer than this plugin, or its `requires:` names a later ck-code — a newer layout can never be converted down | update the plugin: `/plugin update ck-code@ck-marketplace`. Never migrate |
| `stories` (ERROR) | a story's frontmatter will not parse, or its status/size/delivery is outside the vocabulary. `delivery: pr`/`merged` with no `pr:` is the common one — nothing anchors it, so reconciliation can never re-check whether it merged. `delivery: direct` is the opposite case and legal with no `pr:` (it means no PR ever existed), but an ERROR *with* one | fix the frontmatter; `/ck-code:doctor --fix` recovers a missing `pr:` from the linked issue |
| `views` (ERROR, committed) | `STORIES_INDEX.md`/`EPICS_INDEX.md` is tracked by git: every state change dirties the tree and parallel worktrees conflict on it | `/ck-code:migrate` |
| `views` (WARN) | `_ck-code/tasks/.gitignore` does not exclude the views, or a view is stale or missing. Stale is harmless — every reader regenerates it | `ck-index` |
| `epic ids` (ERROR) | the same epic number is used by more than one plan; branches and `blocked_by` are ambiguous | `/ck-code:migrate` (it renumbers) |
| `story ids` (ERROR) | one story id names two stories across plans — breaks `build EE-SS`, `blocked_by`, and branch names | `/ck-code:migrate` (it renumbers) |
| `ids in flight` (WARN) | an epic or story number this checkout uses is also used by a plan on another branch — an open PR, a teammate's pushed plan. Read from the last fetch, offline. It becomes an `epic ids` ERROR the moment both meet | none by hand — `plan`, `build` and `doctor --fix` run `ck-epic resolve`, which renumbers the losing side when its epic has not started. A started loser stays a WARN: `/ck-code:migrate` once both plans sit on one branch |
| `plan overview` (ERROR) | an `epics/` dir has no `OVERVIEW.md`, so the plan is invisible to `ck-index` and `migrate` yet still feeds dependency checks | add the plan record |
| `plan naming` (WARN) | a hand-made plan folder name contains whitespace — `ck-issues`/`ck-project` silently skip spaced paths | rename to a hyphenated slug |
| `settings` (WARN) | `_ck-code/tasks/SETTINGS.md` has no frontmatter fence, issue tracking is on with no project configured, or the mapped board/columns are gone or unreachable | `/ck-code:config board` |
| `dependencies` (ERROR) | a `blocked_by` id resolves to nothing, a story blocks itself, there is a cycle, or a `done` story still depends on open work | fix `blocked_by` in the frontmatter |
| `feature docs` (WARN) | an epic slug has no `features/<slug>/index.md`, so its `EPICS_INDEX` `Docs` cell is `—` and `build` has no doc to read | `/ck-code:design sync` |
| `team skills` (ERROR) | a generated skill is invalid — folder and `name:` disagree, or its description holds a `: ` that silently drops all frontmatter | `/ck-code:team --refresh`, or fix the frontmatter |
| `team stack` (WARN) | a dependency a guide, `tech-stack.md` or `guide-conventions` covers was removed or moved a major version since the team snapshot — or owned skills exist with no snapshot yet | `/ck-code:team --refresh` (proposes the doc and skill updates for those only, and asks first) |
| `team skills` (WARN) | none generated (OK when `_ck-code/tasks/SETTINGS.md` reads `experts: none`), or some were written against an older tech stack than `_ck-code/docs/architecture/` now describes | `/ck-code:team` (none) or `/ck-code:team --refresh` (stale — it regenerates only those, keeping MANUAL blocks) |
| `branches` (WARN) | an `epic/NN-*` branch has no matching epic folder, usually left by a rename | delete it once merged |
| `design system` (WARN) | a cached design-system card is missing or its content no longer matches the manifest digest, so `build` would copy markup that drifted from its source ([`design-system.md`](../../../references/design-system.md)) | `/ck-code:design ds` |
| `spec metadata` (WARN) | a `_ck-code/docs/specs/*/.metadata.json` is not valid JSON, is missing a canonical key, carries a key no ck-code version writes, or has a `status` outside its enum — every reader of that file assumes one fixed shape | `/ck-code:spec <slug>` (its ADJUST pass rewrites the file canonically) |
| `design link` (WARN) | a Claude Design brief was handed out and never linked back, so UI stories are still building from improvised components | `/ck-code:design ds <url>` |
| `board` (WARN) | a Projects card sits in a column the story's `status:` + `delivery:` do not call for — someone dragged a card by hand, or a PR merged since the last reconcile ([`github-projects.md`](../../../references/github-projects.md)) | `/ck-code:doctor --fix` |
| `bootstrap` (WARN) | `.claude/ck-code-required.sh` is missing, stale, or not wired into `.claude/settings.json` — so a clone of this repo on a machine without ck-code starts work with none of the `/ck-code:*` commands and no warning that they are gone | `ck-bootstrap install` |
| `bootstrap git` (WARN) | the guard is gitignored or uncommitted, so it protects only this machine — the one that already has the plugin | commit it; for a bare `.claude/` ignore rule the row prints the per-child replacement |
| `worktree` (WARN) | a gitignored `.env` exists but the project has no `.worktreeinclude`, so every `build` PARALLEL MODE worktree starts without it and its per-story QA fails for a reason unrelated to the story | list the file in `.worktreeinclude` (gitignore syntax; Claude Code copies it into each new worktree) |
| `disk` (WARN) | linked git worktrees hold ≥ 1 GB — each carries its own build output, so a few left standing fill the disk | merged: `ck-reclaim <path>` then `git worktree remove --force <path>`; kept: `ck-reclaim <path>` (frees build output and Docker containers, keeps source) |
| `docker` (WARN) | Docker containers whose `.claude/worktrees/` directory is gone — their volumes stay in the Docker VM's disk, which never shrinks | the next `ck-qa` run removes the stopped ones; `docker rm -f -v <name>…` for the rest |
| `qa logs` (WARN) | `ck-qa` logs and records in `$TMPDIR` total ≥ 1 GB | every run prunes those older than `CK_QA_KEEP_DAYS` (default 7); lower it |
| `build output` (WARN) | gitignored build directories in this checkout total ≥ 10 GB (a Rust/Tauri `target/` grows with every incremental build) | rebuildable — e.g. `cargo clean` in the crate dir; doctor never deletes it |
| `rtk` | never an ERROR. `OK` covers both "wired" and "not installed" — [RTK](../../../references/rtk.md) is optional and a project without it is healthy, just chattier. `WARN` means either RTK is installed with no `PreToolUse` hook (paid for, doing nothing) or a different tool named `rtk` is shadowing it on `PATH` | `rtk init` |
