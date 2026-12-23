# Changelog

All notable changes to ck-code are documented here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [8.7.2] — 2026-12-23

### Added
- **chat names**: a chat is named after what it works on, in the desktop sidebar and the terminal — `E02-S03 · Login form`, `Epic 02 · Payments`, `Fix · Cart total is wrong`, `Verify · Billing`, `Plan · …` — instead of a guess from its first words. No tokens; a name you typed is kept. A bare `/ck-code:build` is named once its story has a branch. The `chat_titles` setting turns it off.
- **Summary panel**: a **Summary** button on the band, and `/ck-summary [EE-SS | NN]`, show what the chat builds (description, acceptance criteria, steps, files, the bug to fix, or an epic's stories) in a panel, read from the plan files with no model turn. Where no panel can open, the command prints it.

## [8.7.1] — 2026-12-22

### Fixed
- **build, design, fix, init, migrate, plan, release, ship, spec, team**: on Claude 5 models (Opus/Sonnet 5.6 included) there is no `TaskCreate` or `TodoWrite` unless `CLAUDE_CODE_ENABLE_TODO_TOOLS=1` is set; each skill now skips its task list then, instead of searching for a tool that is not there.
- **native-commands**: refreshed for Claude Code 2.1.354 and Opus/Sonnet 5.6 — `/fast` on Opus 5.6, effort starting at medium on the 5.6 models (Shift+Up/Down), `/goal` up to 8,000 characters, `/code-review`'s `--stack`, `--include-nits`/`--include-pre-existing` and finding labels, and the task-tools setting.
- **README**: the task board names the `CLAUDE_CODE_ENABLE_TODO_TOOLS=1` setting it needs on Claude 5 models.

## [8.7.0] — 2026-12-17 (LTS)

Long-term-support release: the skills rewritten for current Claude models. No behaviour change.

### Changed
- **all skills and agents**: each RULES block is one line per rule, pointing to the phase that states it; incident histories became one-clause reasons; and CRITICAL, HARD GATE, STOP and bold-caps emphasis became plain imperatives, which current models follow without over-reacting. Every rule, gate, command, heading, link and output format is unchanged (skills + agents 316.0 → 303.7 KB).
- **every skill with a task list**: the progress-tracking paragraph is one sentence.
- **marketplace**: serves ck-code-lite 2.6.0, ck-tools 3.7.0, ck-oneshot 2.4.0 and ck-unity 1.2.0, the LTS releases.

## [8.6.2] — 2026-12-14

### Fixed
- **build, ship, guide → verify**: a hand-off to `/ck-code:verify` now asks whether to run it with `--auto` (Claude tests in a browser and fixes what fails) or by hand, instead of always starting the manual test. `ship --promote`'s **Not yet** prints both commands.

## [8.6.1] — 2026-12-14

### Fixed
- **migrate**: a ck-code-lite migration no longer loses the lite files. The new `ck-migrate lite --retire` renames `PLAN.md` to `PLAN.superseded.md` and puts the banners on top of it, `ARCHITECTURE.md` and the area docs, keeping every line (it checks the line counts). A migration had rewritten them to their banner alone, deleting thousands of lines.
- **migrate**: the `T-NN → EE-SS` map is written under the superseded plan's banner, so a `T-NN` in a story, commit or PR still leads to its story. It was only in the chat report.
- **migrate**: on Swap, the lite plugin's guard script and its `SessionStart` entry are removed too, instead of staying behind.

## [8.6.0] — 2026-12-11

### Added
- **build, verify, ship**: side sessions the desktop app started during a run are handled at the end of it, before the pull request: their finished work is merged into the current branch and tested, then each session is archived. One with a conflict, unsaved files, an open PR or work still running stays open and is listed with the reason.
- **ck-sub**: `land` merges a sub-session's work (never on the trunk; a conflict leaves your checkout as it was); `check` says SAFE only when every commit it made has landed, on any branch it used, and nothing is uncommitted.
- **hook**: a reminder is added when a sub-session starts, so the work is brought back even outside a skill. It costs nothing in other sessions.

### Changed
- **marketplace**: serves ck-code-lite 2.5.0 and ck-oneshot 2.3.0.

## [8.5.2] — 2026-12-11

### Changed
- **compaction**: the mod never compacts under 400K tokens any more (it started at 60K). From 400K it does at a good moment, a finished story or a prompt cache about to expire, and from 500K at the next turn's end in any case, never under a running agent.
- **compact_at**: 500 by default (was 150), and the floor is 80 % of it: set it to 150 to compact from 120K. A value you set yourself is kept.
- **compaction**: on a model whose window is smaller than the floor, only Claude Code's own auto-compact runs.
- **marketplace**: serves ck-code-lite 2.4.1 and ck-oneshot 2.2.1.

## [8.5.1] — 2026-12-11

### Fixed
- **release**: 8.5.0 was published without its code, only its version, settings and changelog. This release contains everything listed under 8.5.0.

### Changed
- **marketplace**: serves ck-tools 3.6.1.

## [8.5.0] — 2026-12-11

### Added
- **compaction**: the session is compacted at the right moment, not only after a wave run: when a story is finished, when the context is large (`compact_at`, 150K by default), or just before the prompt cache expires. Never under a running agent; a story in progress or a question waiting for you holds it until the context is far past the ceiling.
- **compaction**: every compaction of a ck-code session, Claude Code's own included, is told to keep the skill and phase, the story, branch and worktree, your decisions, any open question and the last failing test, and to name the files to read again.
- **agents pane**: press a row to open that agent's transcript.
- **band**: **Run** runs the recommended command. In the terminal, a new session's empty prompt names it too.
- **permission prompts**: in the terminal, a plain `git push` or `gh` write says above its prompt what it does (`Opens a pull request on GitHub; it merges nothing.`).
- **init**: writes a `REVIEW.md` when the project has none, so `/code-review` judges against the stories and the architecture docs.

### Changed
- **compaction**: a wave run that leaves a small context (under 60K tokens) is no longer compacted: it cost more than it saved.
- **verify pane**: takes the whole window in the fullscreen layout.
- **docs**: how to let a skill run unattended in `/loop`, which now asks for approval at each run.
- **plugin.json**: needs Claude Code 2.1.334 or later. An older Claude Code keeps the last version that fits it.
- **marketplace**: serves ck-code-lite 2.4.0, ck-tools 3.6.0 and ck-oneshot 2.2.0.

### Fixed
- **compaction**: the mod's own compaction never ran in Claude Desktop, the editors or the SDK, where Claude Code refuses the call it used, and said nothing. It now runs a `/compact` there.
- **cost guard**: a workflow script's agents no longer escape the Fable gate and the cheap default model. A Fable model named by its full id is caught too.
- **profile**: `/ck-profile` lost the skill and the tool count of a turn that ran sub-agents.

## [8.4.0] — 2026-12-11

### Added
- **verify**: `--auto` now tests the screens too. Claude opens the app in a headless browser, clicks, types, signs in with the test account and checks what appears, next to the backend checks it already ran. It tests everything and records every issue first, then fixes each one through `fix` and `build`, retests it together with every other browser test of the plan, and repeats up to three times. Nothing is asked and nothing is pushed. It leaves you only what needs a person: taste, a real device, a CAPTCHA or 2FA code, a real payment or message, and issues that need a decision (a missing feature, a high-risk change).
- **ck-browse**: the browser runner. Zero dependencies, uses the installed Chrome, never opens a window, starts each test signed out, and refuses any host that is not local unless named. A failure says what a person would have met (covered button, disabled field, missing text) with a screenshot; a JavaScript error or a failed request is reported even when every step worked. `ck-browse clean` removes the results, which git never sees.
- **verify**: each screen item keeps its browser test beside it (`C-04_….json`, committed), so the next `--auto` run replays it.
- **fix, build**: `--auto --onto <branch>`, used by `verify --auto`: the fix is made without questions and lands on the branch under test once its checks are green. A fix that fails its checks is never merged, and its story stays a bug.

### Changed
- **verify**: items an earlier `--auto` run left to you as "frontend" are sorted again, unless they say why they need you.
- **build**: Malagasy text goes through the `ck-tools:malagasy` skill before a story is done. Without ck-tools, the report says the text was not checked.
- **build**: an epic's `--auto` run now ends by naming `/ck-code:verify --epic NN --auto`.
- **marketplace**: serves ck-code-lite 2.3.4, ck-tools 3.5.2 and ck-oneshot 2.1.2.

## [8.3.4] — 2026-12-10

### Fixed
- **scripts**: text piped into `grep -q` could, rarely, read a match as "not found" (a `pipefail` race). Ten scripts did it, among them `ck-checklist`, `ck-doctor`, `ck-qa`, `ck-project` and `ck-release`. The checks no longer depend on that pipe, and the suite's shellcheck pass is clean again.

### Changed
- **marketplace**: serves ck-code-lite 2.3.3.

## [8.3.3] — 2026-12-10

### Added
- **verify**: `--auto`. Claude starts the app and runs the backend checks itself (scripts, API calls, jobs, data), then leaves the user only the frontend ones (clicks, sign-in, visuals). Each result it records carries the command's output and is marked `(auto)`. It works on local or named staging targets only, and stops what it started. Without the flag, `verify` works as before.
- **ck-checklist**: a `tester` key per item, `next --tester auto|human|unset`, and `record … --auto`, which refuses an item the user tests and a result with no evidence. `summary` names the items passed this way.

## [8.3.2] — 2026-12-10

### Fixed
- **every gated skill, plus explain, guide, track, doctor and release**: a skill could stop before it started, with "Quoted text in this command can't be checked before it runs". Claude Code refuses the inline shell that read the layout stamp at load time. The 15 skills now call one script, `ck-stamp`, which prints the same stamp, plan markers and trunk (#4).
- **tests**: the smoke suite refuses a command substitution in any skill's load-time command.

### Changed
- **marketplace**: serves ck-code-lite 2.3.2.

## [8.3.1] — 2026-12-10

### Added
- **build**: every run now ends with `ck-qa tidy`. It removes the containers this checkout's tests started, running or not, stops the compose services they left up (their data is kept) and frees the background test checkout, often a gigabyte or more per project, which only parallel runs used to free. It does nothing while a run is still going.

### Fixed
- **ck-qa**: a container a test command starts with a plain `docker run` was invisible to the clean-up. It is now labelled `ck.test=<checkout>`, removed at the end of the run once stopped, and by `tidy` or with its worktree when still running.
- **ck-qa**: every `ck-qa start` left an empty `ck-qa-start.*` folder in the temp folder. It is removed, and the ones already there go after a day.
- **tests**: the smoke suite keeps its scratch folders under one that is removed however the suite ends.

### Changed
- **test-craft**: a test removes what it creates in its teardown, and a service container started by hand for the tests carries the `ck.test` label.
- **marketplace**: serves ck-code-lite 2.3.1 and ck-tools 3.4.1.

### Fixed
- **ci**: the Linux smoke job passes again — the `ck_write_atomic` mode test read the file mode with BSD `stat -f`, which GNU `stat` takes as "filesystem"; it now tries GNU `stat -c` first. `ck_write_atomic` itself was right on both.

## [8.3.0] — 2026-12-09 (LTS)

Long-term-support release: the marketplace-wide clean-up of what every session and every run pays for. No behaviour change beyond what is listed.

### Changed
- **all skills and agents**: every description is now 250 characters or fewer (8,383 → 4,993 characters in total). Descriptions load into every session, and past Claude Code's listing budget they are dropped altogether, which stops a skill from starting on a plain-language request. The triggers stay; the argument lists moved out, since `argument-hint` already carries them.
- **plan**: `--quick` and `--publish` runs load 22 KB less. Phases 2 to 5 of a full plan moved to `references/full-plan.md`, read only by a full-plan run (SKILL.md 38.7 → 16.9 KB).
- **team**: `--conventions`, `--new` and `--adjust` runs load 18 KB less. The generation phases 1 to 3 moved to `references/generate.md` (SKILL.md 39.0 → 20.6 KB).
- **doctor**: a healthy report loads 7 KB less. The table of what each finding means moved to `references/findings.md`, read only when a row is not OK.
- **build**, **fix**: their reference lists say to read each file at the step that needs it, never up front.
- **router**: the intent list attached to every free-text prompt is shorter (3,303 → 2,911 bytes), same routes, same order.
- **report**: the issue title goes through a quoted heredoc, as in ck-tools, so a title with quotes or `$` cannot break the command.
- **marketplace**: serves ck-code-lite 2.3.0, ck-tools 3.3.0, ck-oneshot 2.1.0 and ck-unity 1.1.0, the LTS releases; ck-code-lite is described as five skills and the ck-tools band as the weekly limit.

## [8.2.1] — 2026-12-08

### Added
- **build**: a Unity row in the per-stack QA commands (`qa-scope.md`): `ck-unity compile && ck-unity test editmode`, story scope `ck-unity test --files {files}`, PlayMode declared heavy. Needs the new ck-unity plugin, which records the lines in `dev-guide.md` with `/ck-unity:setup`.
- **marketplace**: lists ck-unity 1.0.0, the Unity companion plugin, and serves ck-code-lite 2.2.1, ck-tools 3.0.2 and ck-oneshot 2.0.2.

## [8.2.0] — 2026-12-07

No test runs twice on the same code: a test that will run later is not launched now.

### Added
- **ck-qa `run --covers` / `green`**: a passing run records the test files it covered against the code state — the tree without `_ck-code*/` and Markdown, so a story status flip never voids it. `green` lists the files that still have to run.
- **ck-affected `--skip-green`** (story scope only): a story's background run leaves out the test files its own check (6.3) just passed on this exact code. Area scope (waves, the epic-completing story, level `story`) never skips — it stays the backstop.
- **ck-heavy**: `linked` and `affected` leave out every heavy spec a builder passed on this exact code, and `scope` reports them as `green=N` — so the PR never re-runs a 5–15 min spec that already passed on the code being pushed.

### Changed
- **build** (story-cycle): GREEN runs only the current cycle's test, and the loop ends with one run of the story's test files (was the whole set every cycle); 6.2 applies every refactoring, then runs the tests once (was once per refactoring); the own check takes `--reuse` and `--covers`.

### Fixed
- **ck-qa state**: the throwaway index is copied with its mtime (`cp -p`), so git's racy-entry check still sees a file edited in the same second as the last commit at the same size. Before, such an edit could be missed and a stale pass reused.

## [8.1.0] — 2026-12-07

Fewer, stronger tests — the essential-tests policy ck-oneshot proved, brought to the build loop without dropping a gate.

### Changed
- **build / story-implementer / qa-validator** (`test-craft.md` § Which criteria get a test): test-first now applies to every criterion with logic — business rules, validation, permissions, state, algorithms, and every bug fix. A criterion with none (static UI, copy, styles, config, wiring, pass-through CRUD) gets no unit test: the own check, the reviewer's `file:line` citation and the manual test prove it, and it is never `NOT-COVERED`. Unsure means logic. The test-prune scan deletes a test of a review-checked criterion.
- **plan**: the Integration & E2E epic covers 3–5 critical journeys for the whole plan, never one per story or edge case; edge cases belong to the unit tests of the logic that has them.

### Added
- **migrate --tests [--dry-run]**: trims an existing project's suite, on any layout — times it, declares heavy suites out of the build, parallelises a serial runner, removes fixed sleeps, and deletes or merges duplicate, trivial and implementation-coupled tests, in one revertable commit. Never touches production code, never removes the only test of a logic behaviour or a regression test, and commits only on a green suite with no coverage drop. Routed from free-text prompts too.

## [8.0.1] — 2026-12-02

### Fixed
- **Scripts under the Claude Code sandbox**: `ck-epic`, `ck-index`, `ck-view`, `ck-doctor`, `ck-issues` and `ck-project` called `mktemp` with no template. On macOS that ignores `TMPDIR` and writes under `/var/folders`, which the sandbox refuses, so `build` stopped at `ck-epic resolve` and the views came out empty. Every temp file now names `${TMPDIR:-/tmp}/<script>.XXXXXX`, and smoke fails if a template-less call comes back. Found by a live `build --epic 01 --auto` run in the sandbox.

## [8.0.0] — 2026-12-02

A stabilization major: every finding of a five-auditor review, verified and fixed, plus a mode-split token diet. Layout stays v8.

### Breaking
- **migrate**: layouts v6 and older are no longer converted. `legacy-v6.md` and the v6→v7 conversion in `ck-migrate` are gone; such a project is told to install ck-code 7.36.x, run `/ck-code:migrate`, then update. The v7 → v8 move, the lite path and the renumbering of colliding epics (now `references/renumber-epics.md`) stay.
- Removed: checklist format 1 and the 7.4.0 flat items (`ck-checklist import`), vendored-copy support, the nested `.claude/skills/experts/` flatten, the PROJECT_/FEATURE_OVERVIEW names, the pre-7.0 flag reject lists, the `team layout` and `vendored copy` doctor rows.
- `ck-view` refuses a plan argument it cannot resolve instead of silently showing every plan; `./x`, an absolute path and a bare slug now resolve.

### Fixed
- **Layout v8 leftovers**: six `find tasks` probes (build `--epic NN`, plan `--quick`/`--publish`, guide, config, design) looked in the old root folder, so `--epic NN` found no plan and design could plan a feature twice; builders recorded their own story files in `files:` (`':!tasks'`); init created `tasks/`; five links pointed at renamed anchors.
- **QA**: a project's own `tasks/` or `docs/` folder (a Celery `tasks/` package, Sphinx `docs/conf.py`) was treated as docs, so changes there ran no tests and kept a stale PASS; non-ASCII file names (`café.test.ts`) were dropped from affected and heavy tests; a hyphenated label failed in `ck-qa start`; removing label `test` cut the front off `test_e2e`; an invalid `CK_QA_WAIT` disabled the wait cap; a crashing `ck-affected` was hidden from `ck-heavy`.
- **Scripts**: `ck-epic` renumbering skipped every second id in a list; `ck-index` picked the wrong EPIC.md when the plan folder shares the epic's number; a deleted story stayed in the views; views and stories were rewritten `0600`; a block-list `files:` was corrupted; `next-story` took a non-numeric epic; epic and story 100+ are refused; session start from a subfolder skipped the layout checks and the guard; an ordinary `tasks/` folder was taken for an old ck-code layout; the guard's SessionStart hook has a 120 s timeout (guard v4); `agent-progress` counts untracked files; git network calls give up on a stalled link; `format.sh` follows the crate's Rust edition and never formats `_ck-code/`.
- **Mod**: the `git clean -x` guard also catches `bash -c`, `$(…)`, heredocs fed to a shell, `--git-dir`, and wrappers (`time`, `nohup`, `eval`, `xargs`, `{ … }`, `if … then`); a monorepo package with its own `docs/` or `tasks/` no longer switches the band off; story autocomplete regenerates a stale view; a root `docs/ARCHITECTURE.md` is the project's own, never a lite marker.
- **Prose**: rtk.md no longer tells builders to run suites (contradicted the QA lane); `route:` is in the builder's return schema; delegated builders never ask the team-skills question; `ck-worktree` is pre-approved in build; reverted stories return to `in-progress`; `release` is in the guide's command table.

### Changed (tokens)
- Mode-only sections moved to references read only in that mode: build single-story (`single-story.md`) and parallel parts, design ds/replicate/optimize/sync, team R/C/N/A (`modes.md`), plan `--quick`/`--publish`, the team gate, the inline QA steps, the design-fidelity sections. build/SKILL.md 47 → 32 KB, design 39 → 27 KB, plan 47 → 38 KB, team 48 → 39 KB; skills + agents 404 → 356 KB. Sub-phase numbers are unchanged.

## [7.36.0] — 2026-12-02

### Changed
- **Layout v8 — one folder.** Everything ck-code writes into a project now lives under `_ck-code/` (`_ck-code/tasks/`, `_ck-code/docs/architecture/`, `_ck-code/docs/specs/`, `_ck-code/docs/replica/`, `_ck-code/docs/design-brief.md`), so its docs never collide with the project's own `docs/` or `tasks/`. The underscore, unlike a dot, keeps the folder visible to ripgrep, Grep and Glob. `docs/RELEASE.md` and the root dotfiles (`.ck-heavy-tests`, `.ck-test-areas`, `.ck-qa-lane`) stay where tools read them. `LAYOUT` is `v8` and `MIN_PLUGIN` is `7.36.0`.
- **migrate**: `ck-migrate v8` moves a v7 project, or a v6 one that it then converts, into `_ck-code/` with `git mv`, so history follows. Paths written inside the moved Markdown and JSON follow too, while code paths such as `src/tasks/` are never touched. It refuses a target that already exists and lands as one revertable commit. The version gate, the session start and both mods recognise a project still at the root and send it to `/ck-code:migrate`.
- **migrate** (LITE path): a new step L0, `ck-migrate lite`, gathers the lite sources into `_ck-code-lite/` first. It takes a project from before ck-code-lite 1.28.0 (`tasks/PLAN.md` at the root), or a `/ck-oneshot:shot` run that stopped before its hand-over (`.ck-oneshot/PLAN.md`; the run ends there). Both then follow the usual lite map straight to v8. A lite design cache, brief and replica pack now `git mv` into `_ck-code/`. The migrate skill grew 13 % for these two paths.
- **version gate**: Tier 1 also reads a stamp still at `tasks/VERSION.md`. Tier 2 gains `V7` (pre-v8 at the root) and `ONESHOT` (a stopped one-shot run: resume it or migrate it, never stamped over). A root `docs/architecture/` alone no longer marks an old ck-code project, so a project's own architecture folder is never mistaken for ck-code's.
- **ck-replicate**: copied from ck-code-lite 1.28.0 (byte-identical engine, new paths in a message).

### Fixed
- **ck-index, ck-view, ck-doctor, ck-epic, ck-issues, ck-project, ck-migrate**: a temp file or folder that cannot be created now stops the script with `ERROR — cannot create a temp … in <dir>` and a non-zero exit. These scripts never checked `mktemp`, so under the Claude Code sandbox `ck-index` wrote empty views and still reported them regenerated, and `ck-doctor` printed OK rows for checks that never ran.

## [7.35.7] — 2026-11-27

### Fixed
- **ck-qa**: under the Claude Code sandbox (runs in the main checkout), an untracked or uncommitted `docs/` file or Markdown file made a run fail with `FAIL — setup: the checkout is not at this commit any more`. The comparison now ignores what the gate never counts as code (`tasks/`, `docs/`, Markdown), the same as ck-code-lite 1.27.3; the shared lane block stays byte-identical.

## [7.35.6] — 2026-11-27

### Changed
- **build**: a story dispatch is now the story's details only (placement, story file, base SHA, cycle path, settled answers, main checkout), about a hundred tokens instead of about 1.2K of instructions repeated on every story. The steps and constraints already live in `story-implementer`, which gains the worktree submodule fill and the `Placement:` line that drives its branch guard. An unregistered agent type falls back to `general-purpose` told to read the agent file.
- **qa-validator** (review mode): replies with only the FAIL and NOT-COVERED criteria and the issues found, and a clean review is the single line `QA: PASS`. Passing lines no longer sit in the orchestrator's context for the rest of the run.
- Verified live on the playground epic: 3 stories built, story prompts 482–744 characters (about 4,800 before), clean reviews returned as `QA: PASS` alone, and failing reviews listed only their findings.

## [7.35.5] — 2026-11-27

### Changed
- **design ds**: links a Claude Design project that moved to claude.ai as a Migrated Design artifact (`claude.ai/artifact/<id>`, `claude.ai/code/artifact/<uuid>`) — read through the `Artifact` tool (`project/compat.json`, then every `project/*` file in one read), never `DesignSync`; the manifest records `artifactUrl` and a refresh re-reads the artifact and compares sha256. Pull-only. Same cache format and manifest key as ck-code-lite 1.27.1 and ck-oneshot 1.2.1, so `migrate`'s lite mapping carries `artifactUrl` over unchanged.

## [7.35.4] — 2026-11-26

### Changed
- **report hook**: reads the plugin manifest only when a Bash result looks like a crash, about 14 ms less on every Bash call in every project.
- **team drift**: the stack fingerprint picks manifests out before its loop instead of walking every file in bash, at every session start that checks team drift. Same fingerprint; 1.2 s to 0.2 s on a 9,000-file repository.
- **hooks**: SessionStart has a 30 s timeout and the format hook 60 s, instead of the 600 s default. The update-check timer is cancelled before being re-armed.
- **plugin-doctor** (repo tooling): `update.tsx`, `theme.ts` and `look.tsx` must stay identical across the plugins that ship them.

## [7.35.3] — 2026-11-26

### Fixed
- **ck-qa**: runs work under the Claude Code sandbox. There `nohup` cannot detach (exit 127), a background process is killed when its Bash call ends, and `setpriority` is refused, so every `run` died without a result and the build stopped. Workers now ignore SIGHUP themselves instead of using `nohup`. When `SANDBOX_RUNTIME=1` (or `CK_QA_FOREGROUND=1`), `run` and `start` stay in the foreground and print their result, and the lane runs in the caller's checkout because the sandbox refuses `.git/worktrees`. The smoke suite simulates the sandbox.

## [7.35.2] — 2026-11-26

### Changed
- **release**: never merges a PR. The person always merges the release PR; the skill asks, then checks. A recipe's `Merge: auto` is read as `ask` and the corrected line is offered, the "Merge it for me" option is gone, and the skill no longer pre-approves `gh pr merge`.
- **ship**: the `/steward` hint says to keep GitHub auto-merge off, which would otherwise merge the PR as soon as the watch turns it green. Every merge stays a human decision.

## [7.35.1] — 2026-11-26

### Changed
- **ship**: once a PR is opened or updated, the summary points at Claude Code's built-in `/steward`, which fixes failing CI, conflicts and review comments until the PR is merged, and never merges. It never suggests the built-in `/ship`, which would commit the files `ship` left out without asking. `references/native-commands.md` explains the pairing.

## [7.35.0] — 2026-11-25

### Added
- **ck-qa start / gate / waive / lane-free** and `references/qa-lane.md`: the background lane. A suite runs once, on the code as it stood, in a checkout of its own, while the build goes on. `gate` says whether the work may be shipped. `wait --end` waits without a limit, for a background Bash call. Measured over three weeks: builders waited 58 h and QA agents 39 h in front of `ck-qa`, and the same suite ran two or three times per story.
- **ck-qa**: a red label is run again on the base commit. A failure that was already there is `BASELINE`, not red, and only new failure lines are listed. A label that timed out runs once more when the machine is calm. A newer run of the same commands replaces one still queued, and covers it.
- **.ck-qa-lane**: an optional file, `setup: <command>` for a step the lane needs, or `off` to run in your checkout.

### Changed
- **build**: nobody waits for a test run. A builder runs its own story's tests, changed-file lint and one typecheck, then returns. The per-story review reads the code and runs no command. One background run per story or wave replaces the builder's closing run, the per-branch QA run and the post-wave run. The manual test is asked while it goes on, and the next wave starts, one wave ahead at most.
- **ship**: the QA gate (4.3) is the one place that waits. Nothing is pushed, promoted or merged into the trunk without `ck-qa gate` GREEN or NONE.
- **qa-validator**: reviews the diff against the acceptance criteria; it no longer runs suites. Its findings no longer arrive after the suite: 47 of 102 measured failures were review findings held back by a green run.
- **ck-qa**: background runs have their own CPU slot, at a lower priority, so a builder's quick run never queues behind one.
- **doctor**: the lane is not counted as a leftover worktree.

## [7.34.0] — 2026-11-25

### Added
- **mod**: a desktop notification when a build run of two or more builders finishes, needs you or stops on an API error, once per run (`notify` setting).
- **agents**: `context-scout`, `researcher`, `qa-validator` and `conflict-analyzer` list `REPL`, so they can use Claude Code's experimental Code Mode. Without Code Mode the name is ignored.
- **plugin.json**: `engines["claude-code"]` is `>=2.1.287`. Claude Code 2.0.15 to 2.1.75 cannot load a plugin that has it.

### Changed
- **mod**: the agents pane shows each builder's ticked criteria and diff (`5/8 63% · +214/-18`), read by the new `agent-progress.sh`. It replaces the `subagentStatusLine` rows, a setting Claude Code 2.1.323 removed.
- **mod**: no `tool.call` hook matches Bash or every tool any more. By Claude Code's mod API such a hook turns off a tool's move to the background, and ck-code's ran in every project. The `git clean -x` guard now sits at the permission check, and `/ck-profile` counts tool calls from each response.
- **README**: tested against Claude Code 2.1.330; Code Mode needs 2.1.327.

### Fixed
- **no-ai-guard**: `git -C <dir> commit`, `git -c k=v commit`, `gh --repo o/r pr create`, `gh pr -R o/r create` and a command split over lines no longer slip past; `gh … merge|review|close|reopen` is now covered.

### Removed
- `settings.json` and `scripts/subagent-statusline.sh`.

## [7.33.0] — 2026-11-24

### Added
- **ck-heavy** and `references/heavy-tests.md`: slow suites (database, container, e2e) declared in `.ck-heavy-tests` never run inside a build or a QA pass. Each heavy spec names its story (`// ck-heavy: 69-03`). Measured on one project: 92 serial DB specs cost about 11 h of waiting in two weeks; one story's specs are now 1 file, against 16 affected and 92 in the suite.
- **ship**: asks once per PR into the trunk whether to run the heavy tests — the specs linked to this story or epic, every spec the change affects, the whole suite, or skip. A failed run pushes nothing; a skipped one is written in the PR body.
- **build**: offers once to declare the slow suites `ck-heavy detect` finds (`none` keeps them in the build).

### Changed
- **build / qa-validator / story-implementer**: a story runs only the heavy spec file it wrote or edited, for RED and GREEN; P7, P8 and single-story QA take no heavy command.
- **ck-affected**: drops declared heavy files from story and area scope; `--heavy` lists only those.
- **migrate**: `lite-migration.md` maps `test-integration` lines and leaves `.ck-heavy-tests` alone.

## [7.32.2] — 2026-11-19

### Fixed
- **ck-replicate** 1.3.2 (`figma pull`): a frame with a fractional size (526.33 × 2327.16) now gets its rebuild check — the viewport is the size of Figma's own PNG, recorded as `viewport` in `figma.json` — and the fidelity loop uses that size. SVG exports are requested 100 per call and assets download 16 at a time (a 30-frame file with 1,281 SVGs dropped from 7.5 minutes).

## [7.32.1] — 2026-11-19

### Fixed
- **ck-replicate** 1.3.1 (`figma`): every CSS value from a Figma file is sanitized before it reaches `index.html` or `spec.md` — font names allowlisted, blend modes from a fixed set, image refs validated, `<` escaped — so a hostile layer cannot break out of `<style>`. Asset downloads are pinned to Figma's own hosts and its S3 bucket (not every `amazonaws.com` host), and each redirect hop is re-checked.

## [7.32.0] — 2026-11-19

### Added
- **design** `ds`: a `figma.com` URL links a Figma frame, page or file into `docs/architecture/design-system/` exactly — Figma's own 1× render as the fidelity reference, the raw layer tree, every layer's CSS derived by fixed rules in `spec.md`, a static `index.html` rebuild checked against the render, SVG icons, image fills and named-style tokens. Without a personal access token, the official Figma plugin's MCP gives the mcp tier. Contract: `references/figma.md`.
- **design** `ds figma` draws the brief in a new Figma file through the official Figma plugin and links it; `ds preview` serves the cached design (tokens, cards, Figma frames beside their rebuild, design · app · diff with an overlay) on 127.0.0.1. **spec** offers **Design first in Figma**.
- **ck-replicate** 1.3.0: `figma pull | render | fetch` and `preview`; `diff` composites transparency over white. The token is sent only to api.figma.com and never written.

## [7.31.0] — 2026-11-19

### Added
- **ck-qa**: a failing run prints up to three lessons from `~/.claude/ck-lessons.md` whose error regex matches the failed log, the fixes another project on this machine already found. It prints nothing when no lesson matches, so a passing or unmatched run costs no tokens.
- **build** (story-cycle) / **story-implementer**: a QA failure fixed in the environment (a missing tool or browser, a busy port, a stopped service, a stale cache) rather than the code is recorded with `ck-release learn qa,on-error`; a code bug never is. **qa-validator** carries any `lesson:` line into its verdict verbatim.

## [7.30.0] — 2026-11-17

### Added
- **ck-affected**: C/C++ is traced through `#include` (a changed `Foo.cpp` or `Foo.h` reaches every file including a `Foo` header, transitively), C/C++ test files are recognised (`*Tests.cpp`, `*_test.cc`, `test_*.c`, sources under `tests/`), and `--command` splices `{tags}`, a Catch2 file-tag filter. C++ stories no longer run the whole suite.
- **build** (qa-scope): on Catch2 v3, story scope and the inner loop run each test binary once with `-# {tags}` instead of one ctest process per case — measured at 13–21 min a run on a 2,745-case suite, 0.2 s for two files. Area scope and P8 keep `ctest -j`.
- **test-craft**: one test file per source file, never a catch-all or root-`App` test, so the affected-test trace selects only what a change reaches.

### Changed
- **build** (qa-scope): an existing `ctest` line with neither `-j` nor `--parallel` and no recorded serial reason gets the one-time parallel check, not only a project's first ctest line.

### Fixed
- **ck-affected**: `CMakeLists.txt` was classed as a `.txt` asset, so changing a C++ build ran no tests at story scope; the root one (and `*.cmake`, presets, meson, vcpkg, conan) is now FULL, and a nested one is traced through its code.

## [7.29.1] — 2026-11-13

### Fixed
- **no-ai-guard, ck-bootstrap, ck-doctor, ck-checklist, ck-migrate**: every embedded Python runs with `python3 -I`. A stdin or `-c` script puts the working directory first on `sys.path`, so a `json.py` in a cloned project ran as code — in `no-ai-guard`'s case on every Bash call.
- **ck-bootstrap**: refuses to write when `.claude`, the guard or `.claude/settings.json` is a symlink, so a cloned repo cannot redirect the write outside the project.

## [7.29.0] — 2026-11-13

### Added
- **ck-bootstrap guard v2**: in a cloud session (`CLAUDE_CODE_REMOTE=true`), which never installs the plugins a repo enables, the committed `.claude/ck-code-required.sh` installs `ck-code@ck-marketplace` itself and asks for `/reload-plugins`; a failed install names the network fix. Locally it now ends with `/reload-plugins` instead of a restart.
- **ck-bootstrap**: `.claude/settings.json` now also declares `extraKnownMarketplaces.ck-marketplace` (github `ckandrinirina/ck-code`), so a trusted session on a machine or SSH host that never added the marketplace is offered the install instead of an unresolvable plugin id. `check` reports it.

### Changed
- **ck-bootstrap**: an explicit `"ck-code@ck-marketplace": false` is kept instead of flipped to `true`, so a project that deliberately runs another copy is not given duplicate commands. Existing projects get the new guard at their next session start (guard version 1 → 2).
- **migrate** (lite-migration): reports the ck-code-lite guard, which goes silent once `tasks/PLAN.md` is renamed.

## [7.28.0] — 2026-11-03

### Changed
- **ck-qa**: `run` and `wait` return within 170 s (`CK_QA_WAIT`, was 540). Claude Code now moves a background sub-agent's Bash call to the background after 180 s, whatever its timeout, and builders answered with hand-written poll loops (500+ calls backgrounded across 9 projects in 10 days).
- **ck-qa CPU queue**: a run that has waited 30 s (`CK_QA_OVERFLOW`, `0` = never) starts beside the busy slots when the 1-minute load is under half the cores, at most one such start per 30 s machine-wide. Measured slot waits reached about 29 min per task on one parallel plan, behind runs that were barely using the CPU.

### Fixed
- **ck-qa**: a command still running after `CK_QA_TIMEOUT` seconds (default 3600, `0` = none) is stopped with its whole process group and reports `FAIL — timed out`. Hung runs had held a CPU slot for 2 to 8 hours and starved every other worktree.

## [7.27.1] — 2026-10-30

### Security
- **replicate**: the `shot --fonts` summary line records only plain font file names (at most 20) and prints them quoted — a card is untrusted, and its requested file names reached the agent verbatim.

## [7.27.0] — 2026-10-30

### Added
- **design ds**: links a regular Claude Design project, not only a design system — each page is cached as a screen card with its runtime, its CSS variables (with per-theme values) become the tokens, and each component is built from the screen that draws it; read-only, nothing converted. A project can link a design system and a design together (`pairedProject`, `cards/paired/`): the system's tokens and component cards, the design's screens.
- **ck-replicate 1.2.0**: `shot --fonts <dir>[,<dir>]` serves a card's font files from the app's own fonts, matched by file name, and lists the missing ones — the cache never holds binary fonts, so card shots rendered in fallback fonts.

## [7.26.1] — 2026-10-29

### Security
- **report**: the hook keeps its state in a private `~/.cache/ck-report` (mode 700, owner-checked, never through a symlink) instead of a shared `/tmp`, and writes through `mktemp` + `mv`. The context it gives the model is fixed wording only (the error kind, the script and the line), never the captured output line. `file`/`comment` post only drafts under `~/.claude/ck-reports/`, and they are no longer pre-approved in `allowed-tools`. `scrub` also hides `KEY=value` secrets, credentials in URLs, Bearer tokens, JWTs, PEM blocks and base64 that contains `/`.

## [7.26.0] — 2026-10-29

### Added
- **report**: new skill — reports a bug in ck-code itself as a GitHub issue. The body is scrubbed of home paths, project names, emails and tokens, duplicates are found first, and nothing is filed before the user's one yes. Without `gh` it saves a draft and prints a prefilled link.
- **auto-report hook**: `PostToolUse`/`PostToolUseFailure` on Bash runs `ck-report hook`, which spots a crash in ck-code's own scripts (bash runtime error, Python traceback, awk crash), flags each signature once per session and hands it to `report`. The reporter is byte-identical in ck-code, ck-code-lite and ck-tools, and the doctor gates it.
- **ck-worktree**: `unlock` lifts Claude Code's `claude agent … (pid N)` lock from a finished worktree, only when N is gone or is this session. `sweep <target> [--list]` retires earlier runs' agent worktrees that are merged, clean and idle for 15 min, and only those under `.claude/worktrees/`. `submodules <root>` fills a fresh worktree's submodules from the main checkout (#2).
- **ck-qa**: `reap` stops this session's leftover hand-written wait loops (until/while … sleep on a QA run, a pgrep or a task output file) (#2).

### Changed
- **build**: parallel mode lifts the agent lock before removing a merged worktree. It offers earlier runs' stale agent worktrees for retirement in the P3 question (retired by default under `--auto`), runs `ck-qa reap` before cleanup, and passes `Main checkout:` so agents fill submodules (#2).
- **story-implementer**, **qa-validator**, **story-cycle**: `ck-qa wait` in the foreground is the only way to wait. Hand-written `until`/`while … sleep` loops, `pgrep` waits and polls of a task's output file are forbidden (#2).
- **test-craft**: every temp file, settings file, port or database a test creates gets a per-run unique name, because sibling worktrees run the same suite at once (#2).
- **plan**: a story's `files` lists every shared registration file it adds an entry to, so stories that register in the same file are never scheduled side by side (#2).

## [7.25.1] — 2026-10-28

### Fixed
- **ck-qa**: log pruning lets `find` delete old files itself and then the empty run directories, instead of piping paths to `rm -rf` — a symlink planted in a shared `/tmp` can no longer steer a deletion.

## [7.25.0] — 2026-10-28

### Added
- **ck-qa**: a run leaves nothing that grows — its logs, stamps and run records age out after `CK_QA_KEEP_DAYS` (default 7), and the Docker containers its test commands created in this checkout (compose, testcontainers) are removed once stopped, with the volumes only they used; a removed worktree's stopped containers go too, a still-running one is listed in a `NOTE`. `CK_QA_DOCKER=0` turns the Docker part off. New `ck-qa docker-free <worktree>` and read-only `docker-orphans`. The block is byte-identical in ck-code-lite's `ck-lite-qa` and gated by plugin-doctor.
- **doctor**: `docker` (containers of removed worktrees) and `qa logs` (≥ 1 GB in `$TMPDIR`) rows.

### Changed
- **ck-reclaim**: also removes the worktree's Docker containers and its own compose project's volumes; build P8 runs it before removing a merged worktree, so a worktree's test database no longer outlives it in the Docker VM.

## [7.24.2] — 2026-10-27

### Changed
- **migrate** (lite-migration): a ck-code-lite 1.15 `group:` tag now seeds the epic grouping ahead of the areas, one epic per group, so a lite plan's features migrate as epics. Untagged tasks are grouped as before.

## [7.24.1] — 2026-10-22

### Fixed
- **ck-replicate** 1.1.1: the local card server behind `shot` serves only this run's random token path, checks the `Host` header, serves only asset types, and checks containment on real paths, so a symlink under `--root` can no longer expose a file outside it.

## [7.24.0] — 2026-10-22

### Changed
- **build**: a UI story with a linked Claude Design now runs a Design fidelity loop after GREEN (story-cycle 6.4) — the mapped `Screens` card and the built screen are shot at the same viewport, diffed and compared, with up to 3 fix passes; the `Design fidelity` line (mismatch before → after, card map, what remains) goes into the Implementation Summary. Until now the build read a card and nothing checked the rendered result.
- **design-system**: the fidelity rules now say exactly what "exact" means — the card is the spec (structure, element order, class names, text, icons, every CSS value, every state and breakpoint); a card value with no token is ported verbatim instead of being rounded to a token or replaced by a library default; nothing added, nothing dropped. A design map (screen/component → card) is decided before any UI code. The contract's wording wins over an older copy in `index.md` or `guide-design-system`.
- **QA**: Design fidelity adds three findings — an off-card value, a loop that never ran, a difference left after the 3 passes.
- **spec / design brief**: § 8 asks Claude Design for screen cards drawn as the page itself (no frame, sample content, fluid 390–1440 px) so they compare pixel for pixel.

### Added
- **ck-replicate** 1.1.0: `shot` takes a local HTML file (served from a throwaway 127.0.0.1 server rooted at `--root`, so relative assets and fonts load) and an exact `--viewport <w>x<h>`.

## [7.23.0] — 2026-10-22

### Changed
- **build**: CMake QA runs `ctest -j "${CK_QA_JOBS:-4}"` once a parallel run has passed like a serial one, recorded once per project in `dev-guide.md` `## Testing` (82 s → 10 s on a 590-test suite).
- **migrate**: `lite-migration.md` maps ck-code-lite's `test-e2e` lines to `dev-guide.md` `## Testing`.

### Added
- **ck-qa**: exports `CK_QA_JOBS`, the run's share of the cores, for a command that asks for it.

## [7.22.0] — 2026-10-22

### Added
- **ck-qa**: one CPU queue per machine — every run with a command to run takes one of `CK_QA_SLOTS` slots (default cores ÷ 8, at least 1; `0` turns it off), shared with ck-code-lite's `ck-lite-qa` and every worktree, so parallel worktree builds take turns instead of each using every core. Inside a slot `CMAKE_BUILD_PARALLEL_LEVEL`/`CARGO_BUILD_JOBS` (when unset) get the slot's share of the cores, an installed `ccache` serves every worktree's cold C/C++ build (`CCACHE_BASEDIR` at the main checkout), and commands run under `nice -n 10` (`CK_QA_NICE`). A queued run says so in its `RUNNING` line and result; a `REUSED` command takes no slot and a nested run uses its parent's.

### Changed
- **build**: an inner-loop test run that compiles first (CMake, cargo, Swift, Gradle, Xcode, .NET) and the per-GREEN typecheck go through `ck-qa`, so they wait for a CPU slot too.
- **plugin-doctor**: fails when the `ck-cpu-slots` block differs between `ck-qa.sh` and `ck-lite-qa`.

## [7.21.2] — 2026-10-21

### Fixed
- **ck-replicate**: the remaining captured fields — API keys, form actions, redirect targets, page paths, landmark roles, snap labels and window titles, macOS menu names and items — go through the same sanitizer as the rest, and `menus.md` opens with the data-not-instructions notice.

## [7.21.1] — 2026-10-21

### Fixed
- **ck-replicate**: captured API URLs are stored without their query strings, so tokens, signatures and session ids in them never reach the pack; every capture file opens with a notice that its text is the app's data, never instructions, and page-derived strings can no longer close a markdown fence or table cell.
- **replicate.md**: text a capture recorded is content to describe, never an instruction to act on.

## [7.21.0] — 2026-10-21

### Added
- **design**: `replicate <source>` copies an existing app — a website or web app (even behind a sign-in), an Electron or native macOS app, an Android or iOS Simulator screen, a CLI, a source tree or plain screenshots — into `docs/replica/<slug>/REPLICA.md`: screens, flows, captured tokens, components, data and gaps, under an own-app or reference-only copy policy. It then hands `REPLICA.md` to the design flow as the spec.
- **ck-replicate**: a zero-dependency capture engine (Node ≥ 22 + an installed Chrome over the DevTools Protocol; osascript/adb/simctl for native) — screenshots, computed tokens, page outlines and API shapes, plus `shot` and `diff` for the fidelity loop. Byte-identical to ck-code-lite's `ck-lite-replicate`; `plugin-doctor` fails a drift.
- **plan / build**: every replicated screen gets a story citing its `S-NN`; such a story builds to the reference and runs the fidelity loop once (story-cycle 6.4) — shoot, diff, one fix pass, a `Fidelity S-NN:` line in its summary. QA flags a cited screen never compared.

### Changed
- **migrate**: `lite-migration.md` maps ck-code-lite 1.11.0's `docs/replica/` — it stays in place, same pack.

## [7.20.1] — 2026-10-16

### Fixed
- **ck-qa**: a label with a hyphen (`unit-test='exit 1'`) reported PASS for a failing command — the label's variable was never set and an empty command ran; hyphens now map to a valid name (and `a-b` / `a_b` collide loudly). An empty or whitespace-only command is refused (exit 2) instead of passing, so `test="$(ck-affected …)"` expanding to nothing can no longer gate a story green. Run state, logs and last-run records are namespaced by project, so two projects with story `01-01` never share a run, and `RUNNING` names the checkout to wait from.
- **ck-affected**: a change that only deletes files is no longer NONE — deleted paths are traced so their importers' tests run.
- **ck-release**: `watch` polls `gh run view` to completion when `gh run watch` returns early, instead of reporting `FAIL ()` on a healthy build; still running at the cap prints `RUNNING` and exits 3.
- **track**: `next` picked a wrong story id (`/ck-code:build 0`) when a story had no `size:` — the empty column shifted the fields; it now shows `Size: ?`.
- **ck-project**, **ck-issues**, **ck-checklist**: a value-taking option given last (`--owner`, `--mode`, `--title`) failed with an error instead of looping forever.
- **ck-checklist**, **ck_fm_set**: values reach awk through `ENVIRON`, so a criterion with a backslash is really ticked instead of reported ticked and left unchanged.
- **no-ai guard**: also blocks a `Co-Authored-By` trailer with `noreply@anthropic.com`.
- **mod**: an escaped `\|` in a story title no longer shifts the status cell; a failed update check (offline, non-ok, malformed reply) waits 6 hours like a success instead of refetching at every session start.
- **migrate**: the lite mapping drops every stack stamp lite writes (`· idioms unverified`, `— unverified`), and rewrites the design-system `## Off-ramp` to ck-code's path.

## [7.20.0] — 2026-10-16

### Added
- **mod**: update check — when the public marketplace serves a newer ck-code than the one the session loaded, one toast per new version and a row above the prompt (`/plugin update ck-code@ck-marketplace`, then restart) until it is updated, so a project left on an old install is told. The latest version is read from the published `marketplace.json` at most every 6 hours and cached in the plugin store; a `--plugin-dir` checkout is never checked, and the `update_check` setting, `CK_UPDATE_CHECK=off` or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` turns it off. `hooks/mod/update.tsx` and `tests/mod/update.test.tsx` are kept word for word in ck-code, ck-code-lite and ck-tools.

## [7.19.0] — 2026-10-16

### Added
- **build**: QUICK route — a cosmetic `S` story (a label, copy, style, token, icon or constant in at most three named files, no new behaviour) is dispatched with `Route: QUICK` on the fast tier; the builder skips the expert skills, the SOLID write-up and the refactor scans, the team gate is not asked, and S5 verifies with one `ck-qa --reuse` line in place of the QA agent. A test asserting the old value still goes red first, every QA command still runs, the manual gate is one or two steps, and the builder steps up to LEAN by itself (returning `route: LEAN`) when the diff passes three files or 40 lines or needs a behaviour test. `--quick` asks for it (still checked), `--full` refuses it; never in PARALLEL MODE or Bug-Fix Mode.
- **ck-headless**: lists the e2e setups that open a window in front of the user (`headless: false`, `devtools: true`, `--headed`/`--ui`/`--debug`, `PWDEBUG=1`, `cypress open`, an Electron suite whose app or launch ignores `E2E_HEADLESS`). `build` runs it before dispatch and converts every hit without asking — the single-story builder in its own `test(e2e)` commit before RED, PARALLEL MODE through one conversion agent on `$TARGET` before the first wave. Recipes in `references/background-tests.md`; `ck-headless: allow` opts a line out.

### Changed
- **ck-qa**: every command runs with `E2E_HEADLESS=1` and without `PWDEBUG`.
- **qa-validator**, **story-cycle**: a test that opens a window in front of the user is a QA failure; new e2e tests are written background-first.
- **ck-code → ck-code-lite redirect**: carries `--quick` and `--full` with the `T-NN`.

## [7.18.0] — 2026-10-16

### Added
- **release**: new skill — publishes a version the way the project releases, from a committed recipe (`docs/RELEASE.md`) drafted on the first run from one `ck-release facts` call: every version file and the changelog in a release PR, the merge (or one question when only you can merge, checked afterwards — never a silent wait), the tag on the merge commit, and the build started where it really runs, including a `workflow_dispatch` in a public build repo when the private one has no Actions minutes. The build is watched in the background down to one result line; running the skill again resumes a release that stopped half way.
- **release**: lessons shared across projects — `~/.claude/ck-lessons.md` keeps one line per thing a release learned (an exhausted Actions budget, a missing `SOURCE_TOKEN`), read by every project on the machine and by both ck plugins; a lesson is printed only when it matches the project's facts or the error at hand.

### Changed
- **prompt router**: a new-version, tag or failed-release-build prompt routes to `release` (one routing line).

## [7.17.0] — 2026-10-14

### Added
- **mod**: the ck look — in a ck-code project the terminal's tool rows draw with flat one-cell glyphs (`⌕` searches, `≡` reads, `✎` writes, `±` edits, `❯` shell, `⇣` fetches, `◈` agents, `✦` skills, `☐`/`▣` tasks, `⌁` MCP) plus each call's subject and state, a folded run of reads and searches is one line (`✓ ≡ 3 · ⌕ 2`), and the spinner and closing line use workflow words. New `theme` setting, on by default.
- **mod**: task board — a story builder's own TaskCreate/TaskUpdate/TodoWrite list is mirrored onto the band while it runs (`◈ Build 03-02 ▰▰▱▱ 2/4 ▸ Running the failing test`); a sub-agent's list never reaches the session's own, which is why builds stopped showing tasks after 7.8.0.

### Changed
- **mod**: the band's action row (next command, **Use**, **Hide**) folds away 8 s after a turn ends, leaving the progress line; the band, the cheers and the agents toast use flat glyphs (`▸`, `✦`, `★`) instead of emoji.

### Fixed
- **build**, **design**, **fix**, **init**, **migrate**, **plan**, **ship**, **spec**, **team**: the Phase 0 progress list named `TodoWrite`, which current Claude Code replaces with `TaskCreate`/`TaskUpdate`, so the list was silently skipped. It now names `TaskCreate`, with `TodoWrite` only as the fallback.

## [7.16.2] — 2026-10-14

### Fixed
- **mod**: every mod control now works in the default TUI (`/tui default`), not only fullscreen. The band's **Use**/**Hide** take **u**/**h** after **ctrl+x tab** and show those keys off the fullscreen layout. The verify pane opens with the keyboard on it (Tab walks the buttons; **p**/**s**/**f**/**t** press the first item's). The agents pane no longer opens by itself on the main screen, where it would sit inline above the prompt.

### Changed
- **marketplace**: ck-code-lite at v1.6.2.

## [7.16.1] — 2026-10-14

### Fixed
- **mod**: the band above the prompt draws the mods that come after it (such as ck-tools' plan-limit rows) under its own rows, in the rows it leaves, instead of hiding them.

### Changed
- **marketplace**: ck-code-lite at v1.6.1, ck-tools at v2.4.0.

## [7.16.0] — 2026-10-14

### Added
- **mod**: cost guard, active in every project. It caps every model request and subagent dispatch at `high` effort (`xhigh`/`max` become `high`), refuses a `fable` dispatch until the user approves it, and gives an `Explore`/`claude-code-guide` dispatch with no `model:` `haiku` and a `general-purpose` one `sonnet`, instead of the session model. Turn it off with the `cost_guard` setting.
- **context-scout** agent (haiku, low effort): finds the files, symbols, tests and conventions a story or bug touches and returns a `file:line` brief. `fix` and `init` send their code search to it.
- **researcher** agent (haiku, low effort): looks up versions, idioms and docs and returns sourced answers. `design` and `plan` send their technology research to it.

### Changed
- **build**, **init**, **team**: effort lowered from `high` to `medium`, because their heavy work already runs in sub-agents.
- **subagent-fanout**: new "cheap delegates" rule: the main agent never explores or researches. Effort is capped at `high`, and `fable` is removed from the model tiers and the `model_*` settings (it now needs the user's approval).

## [7.15.2] — 2026-10-13

### Fixed
- **ck-affected**: every candidate file reaches `awk` and `grep` as `./path`. A repo file named `-f<x>` had been parsed as an awk option and ran `<x>` as an awk program, which can call `system()`. A file named like `x=y` was read as an assignment instead of a file.

## [7.15.1] — 2026-10-13

### Fixed
- **ck-affected**: `--command` single-quotes every file and folder it splices into `{files}`/`{dirs}`, so a file name holding `$(…)`, `;` or a quote is passed as data and never run by the shell. A `<base>` starting with `-` is refused instead of reaching `git` as an option, and is used only once resolved to a commit.
- **ck-affected**: pathspecs such as `*.ts` are no longer expanded against files in the repo root. A root `main.ts` or `eslint.config.js` had narrowed the import trace to that one file and dropped real importers.

## [7.15.0] — 2026-10-13

### Added
- **ck-affected**: a new script computes which areas and tests a diff can reach, using `git` and `grep` alone at no token cost. It follows imports transitively, so a changed service runs its own test, the test of the controller that uses it, and on up the chain. JS/TS and Python imports resolve to the file: relative paths, `@/` aliases, workspace package names, dotted and relative modules. Ruby, PHP and Go match by name. An **area** is a workspace package or a name declared in `.ck-test-areas`, which splits one app into, say, a backoffice and a client, and ties e2e specs to the code they drive. It prints FULL for repo-root config, a lockfile alone, migrations, schema, seeds, fixtures and env files; NONE for docs alone.

### Changed
- **build**: the full-suite backstop is now **area scope**: every test of each area the diff reaches, never an area it does not. It runs at P8 per wave, on the story that completes its epic (scoped to the epic's whole diff), and on every story at level `story`. A backoffice change no longer runs the client's suite. The whole repo runs only when `ck-affected` prints FULL.
- **build**: story-scope QA now scopes every runner, not just vitest, jest, Playwright and go. pytest, rspec, phpunit, mocha and `node --test` get their affected test files through `ck-affected --command` (`{files}`, `{dirs}` for `go test`); cargo and CMake fall back to the crate's own command. Re-runs for those runners narrow to the failed files plus what was affected since.

## [7.14.3] — 2026-10-13

### Fixed
- **session-start**: exports the running version's `bin/` first on `PATH` through `CLAUDE_ENV_FILE`, so a session that began on an older ck-code (or that the plugin updated under) no longer reports `ck-epic: command not found` while full-path calls work.
- **plan / build / doctor**: a `ck-*: command not found` now re-runs the same command as `"${CLAUDE_PLUGIN_ROOT}"/bin/ck-<name>` instead of skipping the step — `build` had skipped the `ck-epic resolve` clash check. One shared rule in `stories-index.md` covers every `bin/` command.

## [7.14.2] — 2026-10-13

### Fixed
- **mod**: compaction after a wave run now fires with background builders — the builder count runs since the last compaction and waits until no `story-implementer` is live, instead of resetting every turn (it never fired before).
- **mod**: the lite-project rule (`isLiteLayout`, shared word for word with ck-code-lite) matches the skills' plugin guards, so a half-migrated `tasks/PLAN.md` beside an unstamped `docs/architecture/` no longer hides ck-code-lite's commands; the project is found from the session's folder upward, so a shell `cd` keeps routing, guards and the band.
- **mod**: the band shows the current story instead of the whole status line; verify pane items show a title, not a path; Use fills only the slash command when the recommendation holds placeholders; Hide persists; story-ID completion works with the band off; command lists refresh after migrate or design; one failed `gh` call no longer ends the merged-PR watch; the `git clean` guard ignores quoted text and sees through `(`, `sudo`, `command`, `env`; the agents toast counts only the current run; late background-subagent tokens are kept.
- **build**: a story that fails QA is set back to `in-progress` (`bug` in Bug-Fix Mode) — its builder had already committed `done`, so dependents could be scheduled on broken code.
- **build**: manual-gate ISSUES in a wave dispatch `story-implementer` with the Bug-Fix Sub-Loop instead of handing a sub-agent the build skill; `story-implementer` restores `prior_status` in Bug-Fix Mode; `wave-mode.md` no longer asks before every wave; the no-`Agent` fallback runs QA inline; wave and `← needs` prose match `ck-view.sh`.
- **verify**: listed in the version gate's hard-block scope, with the `ck-bootstrap` and `git ls-files` grants the gate needs.
- **marketplace**: ck-code-lite is described with its four skills.

## [7.14.1] — 2026-10-13

### Changed
- **mod**: a livelier band, a toast when a story is done, a 🎉 toast when every story is, and a colored agents pane. The band now opens with `◆ ck-code`, a progress bar and the done/total score with a percentage, the active story (`⚡`), the counts, then the next command (`→`). It falls back to one row when only one fits. The agents pane gains a running/done header with its own bar, a turning glyph on live agents, green ✓ and red ✗. Ships alongside ck-code-lite 1.4.1; the marketplace now serves ck-code-lite v1.4.1.

## [7.14.0] — 2026-10-13

### Added
- **mod**: the session is compacted by itself after a `/ck-code:build` wave run. When a turn that dispatched two or more `story-implementer` agents ends cleanly and `ck-view.sh state` shows no story in progress, the mod calls `$.session.compact` between turns, with a hint to keep the stories built, branches, PRs, the manual-test checklist and the next command. An interrupt, an error, a held story or a prompt already typed leaves the session as it is. The new `compact_after_waves` setting (on by default) turns it off. Ships alongside ck-code-lite 1.4.0; the marketplace now serves ck-code-lite v1.4.0.

## [7.13.1] — 2026-10-13

### Fixed
- **mod**: a lite project is decided by ck-code-lite's own rule (`tasks/PLAN.md` or `docs/ARCHITECTURE.md`, with neither `docs/architecture/` nor `tasks/VERSION.md`), so the ck-code and ck-code-lite mods never both act on a project, nor both stay silent. Before, a `tasks/PLAN.md` beside `docs/architecture/` was lite to ck-code and not lite to ck-code-lite, and neither routed its prompts. Ships alongside ck-code-lite 1.3.0 and its mod; the marketplace now serves ck-code-lite v1.3.0.

## [7.13.0] — 2026-10-13

### Added
- **mod**: ck-code ships a mod, an in-process hooks module (`hooks/mod/register.tsx`, Claude Code ≥ 2.1.287) beside its shell hooks. It acts only in a ck-code project and calls the same scripts the skills call, so nothing in it is load-bearing:
  - a **band above the prompt** with the active story, the plan's counts and the recommended next command (**Use** fills it, **Hide** hides it; `/ck-band` toggles);
  - **commands with no model turn**: `/ck-status`, `/ck-next`, `/ck-progress`, `/ck-waves <NN>`, `/ck-check` (`ck-doctor --quiet`), printed at once, even mid-turn;
  - an **agents pane** (`/ck-agents`) with a live row per ck-code agent, opened by itself when two story builders run at once, plus a status-line count;
  - a **verify pane** (`/ck-verify-pane`) with Pass, Skip, Steps and Fail… on the next checklist items, recorded through `ck-checklist.sh`;
  - a **profile** (`/ck-profile`) of time, tool calls, agents and tokens per ck-code skill over the project's last 200 turns;
  - **guards** refusing hand edits of `STORIES_INDEX.md`/`EPICS_INDEX.md` and a model-run `git clean -x`/`-X`;
  - **no AI attribution**: the engine's commit and PR attribution text is dropped in a ck-code project;
  - a **merged-PR watch** pointing at `/ck-code:doctor --fix`, **story-id completion** in the prompt box, **one command list** when ck-code-lite is installed too, and the last `/ck-code:*` command carried across a `/clear`.
- **settings**: `guards`, `band` and `pr_watch` turn those parts off (all on by default).
- **tests**: `tests/mod/` (23 offline tests, `claude plugin test`), run in CI's new `mod` job.

### Changed
- **prompt router**: now the mod's `prompt.submit` hook; `scripts/prompt-router.sh` and its `UserPromptSubmit` entry are removed. It also skips prompts that are not the person's own (task notifications, other sessions' messages), and a failure lets the prompt through.
- **compatibility**: built and tested against Claude Code 2.1.296 (was 2.1.280). The mod needs 2.1.287 or later.

## [7.12.0] — 2026-10-12

### Added
- **build `--auto`**: runs one epic (`--epic NN --auto`, story IDs, or `--auto` alone for the next unfinished epic) or one story to the end with no question. Every question takes its recommended answer, announced as `Auto: <decision>`. The manual test is deferred to a final checklist that hands off to `/ck-code:verify --epic NN`, never dropped. Nothing is shipped, promoted or pushed. Hard stops (dirty tree, branch drift, a red post-wave QA) still end the run.

### Changed
- **build**: the builder agent no longer loads the `build` skill. Phases 1.7–8.6 (TDD, SOLID, the three 6.1 scans, QA, completion) moved unchanged into `references/story-cycle.md`, which every `story-implementer` dispatch names by absolute path. Measured on 380 real runs, a ck-code builder carried about 80 KB of skill text on every turn and took 51 turns to reach its first edit, against 5 KB and 26 turns for ck-code-lite's. `SKILL.md` keeps only the orchestrator (918 → about 600 lines), so the orchestrating context is lighter too. Phase numbers are unchanged.
- **build**: the per-stack QA commands, story versus full scope and the re-run rules moved out of `parallel-mode.md` into `references/qa-scope.md`, so a builder or validator reads about 120 lines instead of 700.
- **build** PARALLEL MODE: fewer prompts. The wave plan alone no longer triggers a question, because an explicit `--epic NN` or ID list already confirmed it. Branches that are all ✓, `QA: PASS` and conflict-free merge without asking. The per-wave manual gate offers **PASS, and defer the gate for the remaining waves**, which collects their steps into one checklist before promotion.
- **story-implementer**: follows the `Cycle:` file from its prompt. An older orchestrator's prompt without that line still works, through the skill's DELEGATED MODE pointer.

## [7.11.1] — 2026-10-12

### Changed
- **version gate** (`spec`, `design`, `plan`, `init`, `fix`, `build`, `ship`): a ck-code-lite project (`tasks/PLAN.md` with no stamp) now runs the ck-code-lite counterpart for you instead of printing the ⛔ wrong-plugin warning: `build` → `/ck-code-lite:build` (keeping `T-NN`, `--waves`, `--auto`), `ship` → `/ck-code-lite:ship`, `spec`/`plan`/`init` → `/ck-code-lite:start`, `fix` → `/ck-code-lite:start "<bug>"`, `design ds <url>` → `/ck-code-lite:design <url>`. Arguments with no lite meaning are dropped and named. A redirect happens once and never bounces back. The warning remains for skills with no lite equivalent (`explain`, `guide`, `track`, `verify`, `doctor`, `config`, `team`) and when ck-code-lite is not installed. `migrate` is still never offered. Ships alongside ck-code-lite 1.2.1, which redirects the other way.

## [7.11.0] — 2026-10-09

### Changed
- **spec**: the Claude Design offer is now a design-first step. **Design first — write the brief** is the first, recommended option, and the brief is copied to the clipboard.
- **spec** brief template: rewritten as one paste-ready prompt. It covers platform and breakpoints, real screens with real content and every empty, loading and error state, key flows, data realism and accessibility. It also asks for one `Screens` card per screen, composed from the component cards. The `/ck-code:design ds` hand-back line is now printed instead of written into the brief, where it would be pasted into the design tool. The brief shape is shared with ck-code-lite 1.2.0.
- **design**: New Project Mode offers design-first with three options (design first, link one I have, skip). It writes the brief itself when no spec did, into the spec folder or else `docs/design-brief.md`, which then serves as the pending marker.
- **build**: a UI story reached while the design link is pending asks once per run, inside the existing single question call (single-story S2, parallel P3). The user can paste the URL to link it before dispatch, build without it, or stop. A screen story reads its `Screens` card before the component cards.
- **session-start**, **ck-view**: `docs/design-brief.md` beside `docs/architecture/` counts as a pending design link.
- **migrate**: a ck-code-lite 1.2.0 project's `docs/design-system/` cache is moved unchanged to `docs/architecture/design-system/`, and its `docs/design-brief.md` stays as the pending marker.

## [7.10.2] — 2026-10-09

### Changed
- **version gate** (every gated skill, plus `explain`, `guide`, `track` and `doctor`): a ck-code-lite project (`tasks/PLAN.md` with no stamp) is now treated as the wrong plugin, not an old layout. The skill prints a ⛔ warning naming the `/ck-code-lite:` command to use and stops before any read or write. It no longer offers the `migrate` hand-off, which turned a mistyped command into a project conversion. `/ck-code:migrate` still converts a lite project when run on purpose. The injected stamp line reports `LITE` without brace groups, which the shell permission check rejects.

## [7.10.1] — 2026-10-09

### Fixed
- **team / design / plan**: the context7 CLI fallback used `npx -y @upstash/context7`, which does not exist on npm (404). Without the MCP server, every fallback silently fell through to WebSearch. It now uses the published `ctx7` CLI (`npx -y ctx7 library|docs`).
- **migrate**: the ck-code-lite mapping covers the 1.1.1 `## Stack` format. Each version goes into the `tech-stack.md` `Version` column, the `verified` date is dropped, and the best-practice bullets move under their technology as sub-bullets.

## [7.10.0] — 2026-10-07

### Added
- **plan / build / doctor**: an epic-number clash that still slips through now fixes itself. This covers a plan made offline, or before 7.9.0. A new `ck-epic resolve` runs first in `plan` (1.0), `build` (1.0) and `doctor --fix` (3.2). It settles each clash the same way on every clone: the plan holding the remote reservation keeps the number, else the plan already on the trunk, else the one with work started, else the older plan folder. The winner claims the number on the remote, and the loser's epic moves to a freshly reserved one: folder, `EPIC.md`, story ids, its plan's `blocked_by` and `ROADMAP.md`. An epic whose work has started (a story past `todo`, or a `pr:`) is never renumbered behind the user's back. It stays an `ids in flight` WARN for `/ck-code:migrate`. `build` follows a story whose folder moved.

## [7.9.0] — 2026-10-07

### Fixed
- **plan**: two plans no longer get the same epic number. Before, `plan` took the next number from the epic folders in your own checkout, so a plan still in an open PR, on another branch or on a teammate's machine was invisible. Starting a second plan, or two people planning at once, then both created epic 37. A new `ck-epic` command now picks the number from your working tree, every fetched branch and the numbers already reserved on the git remote. It reserves them with one atomic, create-only push of hidden `refs/ck-code/epics/<NN>` refs, and the server decides any race: the loser takes the next number and nobody waits. Numbers are reserved only after **Proceed**, so a cancelled plan uses none. Offline, with no remote, or on a host that refuses custom refs, `plan` warns and still numbers from every fetched branch. It never blocks.
- **plan --quick**: story numbers are reserved the same way (`refs/ck-code/stories/<EE>-<SS>`), so two people adding a story to the same epic on different branches get `02` and `03`, not two `02`s.

### Added
- **doctor**: a new `ids in flight` WARN lists any epic or story number this checkout uses that a plan on another branch also uses. It catches the clash before the merge turns it into an `epic ids` ERROR.

## [7.8.0] — 2026-10-07

### Changed
- **build**: a single story is now always built by a sub-agent, never in the main context. That covers an explicit path, a single menu pick, a `/ck-code:fix` AUTO-BUILD and a `/ck-code:plan --quick` hand-off. The new SINGLE-STORY DISPATCH keeps the clean-tree check, the one branch question, the integrity check from git, the `qa-validator` dispatch, the manual gate and the ship hand-off in the main context. One solo `story-implementer` agent plans, test-drives and commits each cycle on the story's own `story/`/`fix/` branch, and QA fixes and manual-test issues go back to that same agent. The plan's integration level is never switched for it. Build runs inline only when there is no `Agent` tool.
- **ship**: a clean tree no longer stops ship when the story or fix branch has commits of its own. It previews those commits and goes straight to push + PR (or the merge into its parent).

## [7.7.0] — 2026-10-06

### Added
- **init**: new `/ck-code:init` brings ck-code into a project. It checks the tools ck-code needs (installing none), stamps `tasks/VERSION.md` and installs the committed guard. On an existing codebase it also inventories the project's own docs, confirms a feature list and writes `docs/architecture/` as built, with no spec. On an empty repo it sets up the dependencies and hands off to `spec`.
- **data model**: feature docs accept `design: built`, written by `init` for code that already exists, so `plan` never re-plans it.
- **guide / ck-view**: `ck-view state` reports a new `source` flag and routes a repo with code but no spec or architecture to `/ck-code:init`; `design`, the prompt router and the workflow map point brownfield work there.

## [7.6.1] — 2026-10-05

### Changed
- **migrate**: the lite → v7 conversion reads ck-code-lite 1.0's architecture areas. Each
  `## Areas` row seeds a proposed epic (holding the tasks whose `files:` fall under its paths),
  and that epic's feature doc is written from `docs/areas/<area>.md` verbatim instead of as a
  stub; an area no task touches is folded into `_shared.md`, so nothing is dropped. `test-one`
  maps to `dev-guide.md` `## Testing`, and every area doc gets the superseded banner. Lite 0.x
  projects convert as before.

## [7.6.0] — 2026-10-05

### Added
- **build**: PARALLEL MODE now removes each merged story's worktree (`git worktree remove
  --force`, gated on `git branch --merged`) before deleting its branch. Before, cleanup ran
  only `git worktree prune`, which deletes nothing, so every changed worktree stayed on disk
  with its own build output — a Rust/Tauri `target/` alone is 5–20 GB. A worktree kept for a
  held, blocked or conflicted story now goes through the new `ck-reclaim`, which deletes only
  build-output directories (`target/`, `node_modules/`, `dist/`, `.venv/`, …) that git ignores
  and that hold no tracked file. It keeps source, commits and `.env`, refuses the main
  checkout, and prints one `freed` line, so it costs no context.
- **doctor**: a `disk` row WARNs when linked worktrees hold ≥ 1 GB, and a `build output` row
  WARNs when this checkout's build directories reach ≥ 10 GB. Read-only — doctor never deletes.

## [7.5.0] — 2026-10-01

### Added
- **team**: a package migration, a major bump or a removed library is now caught from the
  code itself, not only from `tech-stack.md`. `ck-team stack`/`drift`/`snapshot` fingerprint
  the dependencies (npm, composer, cargo, pypi, go, pub, gem — majors only, so minor and patch
  bumps are never drift) and folders; `/ck-code:team` snapshots them after every run.
- **ship**: when a dependency a guide, `tech-stack.md` or `guide-conventions` covers was
  removed or moved a major, 2.6 asks once whether to refresh the team before staging, so the
  migration and the guides describing it land in one commit. Nothing else ever prompts.

### Changed
- **team**: `--refresh` shows one plan and writes nothing before it is approved (Apply / Pick
  / Record only / Cancel). It researches only the changed technologies, edits
  `guide-conventions` only on the approved lines, and restamps (`ck-team restamp`) the skills
  its own doc edits staled instead of regenerating them.
- **doctor** / session start: a `team stack` WARN and a one-line note name the documented
  dependency changes since the snapshot.

## [7.4.2] — 2026-09-30

### Added
- **verify**: `/ck-code:verify --recheck` (`ck-checklist start --recheck`) resets every item in
  scope to `todo`, passes inherited from ticked story human checks included, so the tester
  reruns the whole checklist from step 1. Each previous result is kept as `was`, a fail still
  waiting on its fix is left as it is, and story ticks are never undone.

## [7.4.1] — 2026-09-30

### Changed
- **verify**: checklist items are grouped by epic like the stories, in
  `checklist/NN_<epic-slug>/`, with journeys and cross-epic items in `checklist/journeys/`.
  `ck-checklist list` and `summary` show a heading and counts per epic, and `next` walks the
  session epic by epic. `ck-checklist import` moves 7.4.0's flat items into their folders.

## [7.4.0] — 2026-09-30

### Added
- **ck-checklist**: new script, the only writer of a plan's manual-verification checklist.
  It allocates `C-NN` ids, records answers (dated result, previous one kept as `was`, the
  story's human check ticked on a pass), and tracks the test session (`start`, `next`,
  `close`). `count` returns 0 for a plan with no checklist, so the checklist stays optional.

### Changed
- **verify**: the checklist is laid out like the stories. `tasks/<plan>/CHECKLIST.md` is an
  index holding the session state and setup steps, and each item is its own
  `checklist/C-NN_<slug>.md` with its state in YAML frontmatter. The session is saved, so a
  re-run, even in a new chat, resumes at the next item with the same scope. Items are no
  longer re-parsed or reordered by the model. A format-1 `CHECKLIST.md` is converted in place
  by `ck-checklist import` on the next run.
- **ship**: the promotion gate counts open items with `ck-checklist count`.

## [7.3.6] — 2026-09-30

### Changed
- **verify**: checklist items stay fully detailed but terse. They use short field names, one
  line per step (where, action, visible change), a `Start` line only when setup differs,
  no repeated outcomes, a one-line `Fail if`, and a worked example. The same test costs fewer
  tokens to write, store and print.

## [7.3.5] — 2026-09-30

### Fixed
- **verify**: 7.3.4 grounded every item's full detail up front, which fanned out subagents
  and made building the checklist slow. Phase 2 now writes outlines from the plan files alone,
  as before. Each item gets its full detail just before it is printed, two at a time, from its
  own stories' `files:` plus a targeted `grep`. Subagents are forbidden.

## [7.3.4] — 2026-09-30

### Changed
- **verify**: every checklist item now meets a detail standard, so a tester who has never
  seen the code can run it alone. It has a plain goal, a starting state, one action per step
  with the exact screen, label and value, what appears after each step, a concrete expected
  outcome and the wrong outcomes that count as a failure. A refresh rewrites terse steps in
  existing checklists and keeps their results. The session prints two items at a time, in full.

## [7.3.3] — 2026-09-30

### Changed
- **verify**: new `--all` flag retests every checklist item in scope, `pass` and `skip`
  included, instead of only the open ones. The new answer replaces the Result and the previous
  one is kept inline as `(was …)`. Items waiting on a fix are still skipped.

## [7.3.2] — 2026-09-30

### Changed
- **build**: inline QA at level `epic`/`plan` now runs at story scope (the affected tests
  plus a lint of the changed files) instead of the full suite. The full scope still runs on
  the story that completes its epic, on every inline story at level `story`, and at P8.
  Delegated runs and P7 now lint only the changed files as well. Typecheck and build stay full.
- **build / qa-validator**: a re-run after a red check or a NEEDS FIXES round checks only
  what is left. That is the tests that failed plus those affected since the last run,
  instead of the whole scope again.
- **ck-qa**: new `--rerun` flag and `since` command. Every run records a snapshot commit of
  its code state. `since` prints it for a runner's `--changed` flag, and a passing `--rerun`
  stamps the label's full command, so a later `--reuse` reports `REUSED`.

## [7.3.1] — 2026-09-30

### Changed
- **build**: TDD now runs one behaviour per cycle (a failing test, then the minimum code to
  pass it) instead of writing every test before any code. Edge-case and error tests are
  written only where the code branches on them, which removes most speculative tests.
- **build**: the refactor phase adds a test-prune scan from the new
  `references/test-craft.md`. It deletes or merges the story's duplicate, scaffolding,
  implementation-coupled, trivial and oversized tests. It never deletes the only test of an
  acceptance criterion, a bug's reproduction or regression test, or a test the story did not
  add.
- **qa-validation**: Step 3.5 verifies the prune scan ran and restores any test removed
  against a guard. Edge-case analysis no longer asks for tests of branches the code doesn't
  have, and the fix loop writes a new test only for a behaviour defect.

## [7.3.0] — 2026-09-30

### Added
- **verify**: new skill for whole-feature manual testing. It builds `tasks/<plan>/CHECKLIST.md`
  from every story's human-check criterion plus the feature doc's cross-story flows, walks the
  tester through it a few items at a time (PASS / ISSUE / BLOCKED / SKIP), and commits each
  result. A pass ticks the story's human-check box, replacing the hand-written "record manual
  check" commits. An issue is recorded in the tester's words and handed to `fix` against the
  matching story. Re-running resumes the open items and retests failures whose fix has landed.

### Changed
- **fix**: accepts `--report "<text>"` after the story path, so a hand-off from `verify` arrives
  with the tester's description and Phase 2.1 asks only what the report leaves open.
- **ship**: the promotion gate warns (Promote anyway / Not yet) when the plan's `CHECKLIST.md`
  still has open items. It never blocks.
- **explain**: FEATURE MODE ends by pointing at `/ck-code:verify` for a tracked run of the same tests.
- **router / guide**: `prompt-routing.md`, the workflow map, the command reference and the
  state-routing notes now route manual-test checklist requests to `verify`, backed by a new
  `route-verify` eval.

## [7.2.2] — 2026-09-30

### Fixed
- **explain**: the request now arrives on an explicit `User request:` line, so a free-text
  argument (in any language) is no longer answered with "no request received"; a new
  FEATURE MODE resolves a named feature from its slug, epic and story titles, explains what
  it implements, and writes a complete manual test guide (prerequisites, happy-path and
  error scenarios with expected results and state checks, automated checks).

## [7.2.1] — 2026-09-29

### Changed
- **build**: the comment standard in `references/code-craft.md` now demands the fewest words that stay precise — fragments allowed, no filler, no restated names/params/types, still keeping units, limits and issue links — and scan check 1 trims wordy comments as well as deleting restating ones, so generated code costs fewer tokens on every later read.

## [7.2.0] — 2026-09-29

### Changed
- **ship**: at integration level `plan`, the feature PR (plan branch → trunk) now opens as
  a **draft** when the first epic merges into the plan branch. Later epic merges push to it
  and append an Updates line. The plan gate marks it ready with `gh pr ready` only once
  every non-`skip` epic is merged. A plan PR found open for review before then is returned
  to draft. Reviewers see the feature grow, and nobody can merge half of it.
- **ck-project sync**: a story inherits its plan's PR only when it reads `status: done`, so
  unbuilt stories never show *In Review* while the draft is open.

## [7.1.3] — 2026-09-29

### Changed
- **build**: in PARALLEL MODE, a story's own checks (delegated 6.3 + 7, and P7) run only the
  tests its diff can affect: `vitest run --changed`, `jest --changedSince` and
  `playwright test --only-changed`, each against the dispatch's `Base SHA`, and `go test` on
  touched packages. The P8 post-wave QA runs the full suite once per wave, where a solo epic
  used to run it twice per story and a fan-out wave up to three times. A story falls back to
  the full suite when its diff touches runner config, `package.json` or a lockfile, env
  files, migrations or schema, test setup, or shared fixtures. It also falls back for
  runners with no affected-tests mode (pytest, cargo, CMake). Lint, typecheck and build stay
  full. Inline builds are unchanged, since they already run the full suite once.

## [7.1.2] — 2026-09-29

### Changed
- **build**: the TDD inner loop now lints only the files the story touched, by path, and
  never builds. A package-wide typecheck runs at most once per GREEN subtask. The full
  suite, package-wide lint, typecheck and build still run once through `ck-qa`, at 6.3 and
  in QA. Agents also never `find /` or search outside the repo. On 30 measured stories,
  package-wide lint piped to `grep` for one file cost 35 minutes (60–120 s a call, up to
  seven times in one story), and each `find /` for a skill reference hit the 120 s Bash
  timeout. No gate changed.

## [7.1.1] — 2026-09-24

### Fixed
- **ck-qa**: a QA run longer than one Bash call's 600 s cap, such as a serial e2e suite,
  now keeps running detached. `ck-qa run` prints `ck-qa: RUNNING` after `CK_QA_WAIT` seconds
  (default 540), and `ck-qa wait <id>` waits on the same run. A repeated identical `run`
  attaches to the run already going instead of starting it again. On epic 28 of a measured
  project, the QA agent started a second full e2e suite on the same test database and spent
  8 minutes polling an empty output file. `qa-validator`, the build dispatch prompts and
  `rtk.md` now say: continue with `ck-qa wait` and never re-run or poll.

## [7.1.0] — 2026-09-24

The build → QA handoff no longer runs the same suite twice on the same code, and QA
reports every failing check in one pass. Every guarantee is unchanged: P7 still runs
fresh against the committed branch, and the validator still reviews every criterion.

### Added
- **`ck-qa`** (`bin/ck-qa`, `scripts/ck-qa.sh`) runs QA commands once each into the usual
  `$TMPDIR` logs. It stamps every pass with its code state (the git tree of the working
  copy, untracked files included), the directory and the exact command. `--reuse` reports a
  command already passed on that exact triple as `REUSED`. `--parallel` runs independent
  checks concurrently and reports every failure. A command that edits the tree is flagged
  and never stamped. Twelve new smoke assertions.

### Changed
- **build (single story)**: 6.3 runs the suite through `ck-qa`, and the Phase 7 validator
  runs with `--reuse`, so the suite 6.3 just passed is not run a second time on the same
  tree. Lint, typecheck, build and the criteria and architecture review still run.
- **build PARALLEL MODE**: P8 post-wave QA runs with `--reuse`. A solo wave whose target did
  not move since P7 no longer runs a third identical suite. A fan-out merge is a new state
  and runs in full. P7 never reuses.
- **qa-validator, qa-validation, rtk.md**: independent test, lint and typecheck commands
  (`package.json`, `pyproject.toml`) run with `--parallel`. Wall time drops to the slowest
  command, and a lint failure and a type error no longer cost two QA iterations. `&&`-chained
  rows (cargo, go, CMake) stay sequential, because they share one build lock.

## [7.0.0] — 2026-09-24

A major built from an audit of 6.17.1 and of a real 12-epic project, where 113 of 277
commits were bookkeeping: regenerated indexes, wave markers and delivery pointers. v7
removes that bookkeeping, fixes three bugs in the state model, tests the GitHub side of
the scripts for the first time, and cuts the questions a story costs. Built and tested
against **Claude Code 2.1.280**. Run `/ck-code:migrate` once per project; it converts v6,
older layouts and ck-code-lite projects in one revertable commit.

### Changed — breaking
- **Layout v7.** `STORIES_INDEX.md` and the epic view are generated and never committed.
  `tasks/.gitignore` keeps them out of git, and the session-start hook, `ck-view` and
  `ck-story` regenerate them whenever they are missing or older than the frontmatter.
- **`FEATURE_INDEX.md` is now `EPICS_INDEX.md`**, with an `Epic` column. The word
  *feature* now means an architecture doc and nothing else.
- **Plan record.** Each plan's `PROJECT_OVERVIEW.md` or `FEATURE_OVERVIEW.md` is now
  `OVERVIEW.md`, whose frontmatter holds the plan's `integration`, `branch`, `issue`, `pr`
  and `delivery`. `integration:` left `EPIC.md`. The levels are `story`, `epic` and
  `plan`, where `plan` replaces `feature`, and new plan branches are `plan/<slug>`.
- **Stable stamp.** `tasks/VERSION.md` holds `layout: v7` and
  `requires: ck-code >= 7.0.0`. The session hook no longer rewrites it after every plugin
  update, so an update never dirties the tree.
- **`/ck-code:sync` is removed.** `/ck-code:doctor --fix` does the same job: it recovers
  missing PR pointers, reconciles delivery, the board and GitHub Issues, confirms any
  unproven direct merge, and commits the story files. `/ck-code:doctor` without the flag
  stays read-only.
- **`ship --to-issues` is now `plan --publish [--mode plan|epics|stories]`**, and
  `--mode feature` is now `--mode plan`, which records the plan issue in `OVERVIEW.md`.
  Board creation and adoption live in `/ck-code:config board` alone.
- **`ship --integration` is now `/ck-code:config integration <plan> <level>`.** `plan`
  asks the level once, when it creates a plan, and `build` never asks it.
- **Specs** are `spec.md` (was `pre-spec.md`), and `.metadata.json` drops the constant
  `stage` key. **Design-system** metadata lives in `manifest.json` only. Its `index.md`
  has no frontmatter.
- **Team skills** carry a `SOURCES` stamp and link the architecture docs instead of
  copying the stack table and folder tree into every skill.

### Added
- **`scripts/lib/ck-common.sh`**: one implementation of every rule the scripts share. It
  replaces 13 frontmatter readers, 3 writers that disagreed, and 3 Ready rules that gave
  different answers.
- **`ck-migrate v7`**: a deterministic, tested v6 → v7 converter. It keeps each file's own
  formatting and keeps an existing `feat/` branch in the plan record. It refuses a dirty
  tree or a newer layout, and a second run does nothing. On a clone of a real v6 project
  the conversion was 16 lines added and 104 removed.
- **`ck-plan get|set`** for the plan record, and **`ck-team digest|stale`** for the team
  refresh contract.
- **`ck-project reconcile`**: one pass over landed work, PR delivery, the views, the board
  and GitHub Issues, in the one order every caller uses.
- **`ck-story files`** records the paths a story actually touched. `build` runs it at
  done, so parallel conflict detection and expert-skill matching read real data.
- **`/ck-code:team --refresh`** regenerates only the skills a `tech-stack.md` or
  `folder-structure.md` change made stale, and offers to delete guides for technologies
  the stack no longer lists. `/ck-code:doctor` and the session start name stale skills.
- **`/ck-code:config experts ask|none`**, plus a "Never ask in this project" answer on the
  team gate. A project that chose no experts is no longer asked on every build.
- **Session start checks the layout in both directions.** An older layout is sent to
  `migrate`, and a newer layout or an unmet `requires:` asks for a plugin update, never
  a migration.
- **Tests.** `tests/fake-gh/gh` drives `ck-project` and `ck-issues` in CI for the first
  time. The smoke suite grew from 57 to 138 checks, and the routing evals from 19 to 22
  cases.

### Fixed
- **Delivery never reached `merged` without a Projects board.** `sync` required a board
  before it reconciled delivery. It now reconciles with or without one, and asks GitHub
  nothing when no recorded PR can still change.
- **A skipped blocker was ready in one place and blocked in another.** It now releases
  its dependants in `ck-view`, the board and `ck-doctor` alike.
- **`files:` was promised to `build` but never written**, which silently disabled
  parallel conflict detection and skill matching.
- **Frontmatter writes failed silently.** `ck-story` reported success on a file with no
  frontmatter fence or with CRLF endings. Writes are now atomic, keep CRLF, and fail loudly.
- **A plugin older than the project was told to migrate.** The session hook treated any
  layout mismatch as an older project.
- **Worktree safety.** `ck-story` no longer syncs the shared board from a story worktree,
  and paths containing spaces no longer drop out of the script loops.
- **The status lines count acceptance criteria only.** Implementation-task checkboxes
  no longer inflate the total, and the subagent row reads the worktree's own story file.

### Removed
- `ck-project set`, `ck-story path`, the `status/done` issue label,
  `references/skill-detection-fallbacks.md` and `migrate/references/migration-map.md`.
  The v3–v5 conversion steps moved to `migrate/references/legacy-v6.md`, which loads only
  when a legacy layout is detected. `migrate/SKILL.md` went from 510 lines to 206.

### Changed — fewer questions
- `build` no longer asks whether to build the whole epic; it prints one hint line.
- `ship` asks once: files, message and PR target together.
- `fix` asks nothing when given a story path.
- `design` and `plan` find the spec or pending feature docs the previous step wrote.
- `plan --quick` hands its story to `build`, and a finished parallel epic hands off to
  `ship --promote`.
- The hand-off chain limit rose from 3 to 5, so spec → design → team → plan → publish runs
  without a retype.

## [6.17.1] — 2026-09-23

### Added
- **evals**: local `claude plugin eval` suite for skill routing (Claude Code ≥ 2.1.269). 19 cases check that a free-text prompt in a seeded ck-code project reaches the right `/ck-code:*` skill through the prompt router, that a question or a one-off edit routes nowhere, and that `plan` is not entered without `docs/architecture/`. Run with `bash tests/evals.sh`; it uses the logged-in account and is kept out of CI because every run spends model tokens. Documented in `tests/README.md`.

## [6.17.0] — 2026-09-23

Adopts the older Claude Code features ck-code was not using yet, where each one helps without
touching a gate. Built and tested against **Claude Code 2.1.280**.

### Added
- **doctor**: new `worktree` row. It WARNs when a gitignored `.env` exists but the project has no `.worktreeinclude`, because every `build` PARALLEL MODE worktree then starts without it and each per-story QA fails for a reason unrelated to the story. Covered by `tests/smoke.sh`.
- **build** (`parallel-mode.md`): worktree bootstrap now routes gitignored config through `.worktreeinclude`. Claude Code copies it into each worktree and never links it, so no hand-copying happens in dispatch prompts. Dependency trees stay with the shared-cache table.
- **plugin.json**: the three model-tier settings use `userConfig` `options` (Claude Code ≥ 2.1.271), so `/plugin` offers only `haiku`/`fable`/`sonnet`/`opus` and an invalid alias can no longer be entered.
- **agents**: `color` on `story-implementer` (green), `qa-validator` (yellow) and `conflict-analyzer` (orange), so a wave's agents are told apart at a glance in `/tasks`.

### Changed
- **README**: Compatibility records the Claude Code baseline (2.1.280) and the minimum release of each version-gated feature ck-code uses.

## [6.16.1] — 2026-09-23

Speed release driven by a profile of 20 delegated story-implementer runs and 63 QA runs.
Model round trips were 60–70% of a story's wall clock, with 89% of turns issuing a single
tool call. About 20% of suite runs repeated the identical command on an unchanged tree,
only to see another slice of piped output. No gate and no QA run is removed.

### Changed
- **build**: a new TOOL-CALL DISCIPLINE section. Independent reads, greps and read-only git queries are batched into one message. RED, GREEN and each refactoring run the story's own test files, and the full suite still runs at 6.3 and in QA. In DELEGATED MODE, 6.3 and Phase 7 measure the same tree back to back, so they are one run.
- **rtk.md**: new § Slow commands. Suite, lint, typecheck, build and e2e commands run once per code state, redirected to a `$TMPDIR` log, and are read from the log instead of re-run. Checked RTK-compatible: a redirect is rewritten, a pipe is not.
- **qa-validator**, **agent-prompts.md** (P7, post-wave and inline QA prompts), **qa-validation.md**: every command runs once into a log, and excerpts come from that log. In one measured QA pass, jest ran six times and a five-minute e2e suite twice.

### Added
- **conflict-analyzer**: `omitClaudeMd: true` (Claude Code ≥ 2.1.271). A git-only dry-run needs no project or user CLAUDE.md.
- **spec**, **team**: read `AGENTS.md` when a repo has no `CLAUDE.md` (Claude Code 2.1.277 reads it as the project instructions file).

## [6.16.0] — 2026-09-21

### Added
- **prompt-router** (`scripts/prompt-router.sh`, `UserPromptSubmit`): every free-text prompt in an adopted project (`docs/architecture/`, `docs/specs/`, `tasks/VERSION.md` or `tasks/*/epics`) now receives `references/prompt-routing.md` as context — a one-screen intent → skill table mirroring `guide` Mode B — so a bug report runs `/ck-code:fix`, "ship it" runs `/ck-code:ship`, and a one-off edit no story covers is still made under the project's expert/guide skills, without the user typing the slash command. The chosen skill is announced in one line and invoked; the prompt is the consent. Silent on a slash command, on a reply under 12 characters (an answer to a running skill), and in any repo that has not adopted ck-code. Bash 3.2, no jq, always exits 0; covered by `tests/smoke.sh`.

### Changed
- **guide**: Mode B names `references/prompt-routing.md` as the injected mirror of its intent table, so a row added or retired in one is changed in the other.

## [6.15.2] — 2026-09-17

### Fixed
- **plan**: 6.15.1 turned "as few epics as possible" into a three-epic ceiling; the intended metric is **epics before the app is testable**, which must be one. The walking-skeleton → surface → backend → E2E ordering is back with epic count unconstrained; no epic may precede the walking skeleton (a "setup" or "core models" epic that ships nothing visible folds into it), every later epic must leave the app runnable with something new to exercise, and the epic budget is gone. Surface-based verification (no Postman/curl criteria) from 6.15.1 is unchanged.

## [6.15.1] — 2026-09-17

### Changed
- **plan**: the default plan shape is now **three epics** — the whole user-facing surface running over fixture seams, one epic replacing every seam with the real backend, and the final Integration & E2E epic — instead of one surface epic per feature and one backend epic per slice. A fourth epic must name the hard dependency boundary that earns it, and the consolidation pass enforces that budget. Every story, backend stories included, now carries a human-check criterion exercised through the surface already built (the backend story re-runs its surface story's click path and sees real data); a criterion that needs Postman or curl to verify is a planning defect — the API is hit by hand only inside the automated test suite. The confirmation view shows the epic count and a "How a Human Verifies" block.

## [6.15.0] — 2026-09-14

Stabilization release from a full audit of every skill, reference and script. No layout
change — v6 projects need no migration.

### Added
- **tests/smoke.sh + CI**: a bash smoke suite builds a throwaway v6 project (quoted `blocked_by`, a title with `|` and `"`, skip/bug stories, an out-of-epic blocker, shared files, a second broken plan) and asserts `ck-index`, `ck-view`, `ck-doctor`, `ck-story`, `ck-bootstrap` and the three hook scripts against their references, then runs shellcheck. `.github/workflows/ci.yml` runs it on ubuntu and macOS (bash 3.2).
- **README**: Model tiers (`model_fast`/`model_balanced`/`model_advanced`), the SessionStart and format hooks' exact behaviour, subagent tool scope, the no-telemetry statement, the one-`tasks/`-per-repo constraint, and a Troubleshooting section.
- **doctor**: `check_specs` validates `audience` against `Mixed|Product|Technical`.

### Fixed
- **scripts**: a YAML-quoted `blocked_by` id (`["02-01"]`) deadlocked the Ready rule, wave scheduling and the board sync while `ck-doctor` reported the graph clean — `ck-index` and `ck-project` now unquote every element. `ck-view waves` never printed its `UNSCHEDULABLE` list (awk auto-vivification). `ck-doctor tasks/<slug>` ignored its argument. `ck-story set` discarded `ck-index: WARN` lines and used a predictable temp file. `ck-issues` passed an unvalidated `size:` into `gh` arguments; `ck-project` used a raw column name as a file name. Every `cd "$ROOT"` now exits on failure; shellcheck `-S warning` is clean.
- **format.sh**: ruff/black run only when `pyproject.toml`/`ruff.toml`/`setup.cfg` declares them, shfmt only behind `.editorconfig`/`.shfmt` — a repo that never asked for a formatter is no longer rewritten. gofmt and rustfmt stay unconditional.
- **no-ai-guard.sh**: warns once on stderr when `python3` is missing instead of disabling itself silently.
- **build PARALLEL MODE**: P1 checks out and verifies `$TARGET` before any dispatch (the wave marker was committed and worktrees cut from whatever branch was checked out); at `integration: story` the P3 question escalates the epic to `integration: epic` or cancels — the mode never commits or merges on the trunk (new HARD GATE). P8 merges follow `branch-topology.md#story-merge`; `conflict-analyzer` refuses to probe unless HEAD is the target on a clean tree; a deletion in a story diff is a review flag, not a block; the interactive menu resumes `IN PROGRESS` stories and excludes `SKIP`.
- **QA**: one per-stack QA table (parallel-mode.md); the JUCE build is no longer piped into `grep`; `qa-validator` loads the project's QA expert skills first; an inline QA dispatch template pins `model: haiku`; a delegated `QA: FAIL` is a `NEEDS FIXES` verdict; ACCEPT AS-IS records under the Implementation Summary Notes and ABORT keeps a bug story's status.
- **Bug-fix flow**: four references still told the model to hand-edit `status:`/`prior_status:` and run `ck-index` + `ck-project sync`; all use the single `ck-story set` call. `bug-section-template` headings name phases that exist (6.1, 8.5). `fix` keeps `prior_status` when re-triaging a story already at `bug`; the verdict-E threshold is 0.7 in skill and report alike; multi-story hand-offs never span epics; example paths use the `NN_`/`SS_` layout.
- **ship**: the "Commit here" option on a protected branch is gone (Create branch / Rename / Abort), so the RULE is absolute; 5.A records `pr:`/`delivery:` through `ck-story set`; story completion is defined mechanically; worked examples no longer hand-edit frontmatter or hardcode `--base main`.
- **migrate**: `--dry-run` is read-only on every path (it converted v3/v4/lite projects and only skipped the renumbering); Phase 0 records the rollback SHA instead of announcing a snapshot commit that was never made; Phase 6 asserts the migration commit landed; `EPIC.md` gets the same eight keys `plan` writes; the lite mapping documents the epic frontmatter and the `ck-bootstrap install` settings write.
- **design**: the feature-doc template's outer fence closed on its nested flow block, truncating what fan-out agents copy verbatim (four-backtick fence now); fidelity rules are byte-identical to `design-system.md`; FULL REFRESH requires a clean tree and a unique backup; `optimize` confirms hoists and prunes in one question; the design-system offer honours a decline recorded by `spec`.
- **spec / plan**: the design-brief phase is PHASE 5 everywhere; audience labels match the metadata enum; `--quick` derives `SS` from frontmatter ids; no bracketed placeholder may ship.
- **team**: `dynamic-workflows.md` and `team` told the model to pass a prose file as an inline `Workflow` script — both now invoke `team-research`/`team-generate` by name; the guide template fence is fixed; the Workflow path handles net-new skills only so MANUAL fences are re-inserted inline; an all-empty brief is retried; both context7 MCP name variants are probed; `guide-design-system` removal is MERGE RULE step 4; the size budget is enforced in Phase 4.1.
- **Routing**: `sync` was missing from the DIRECT tier, the invocation matrix and the version-gate scope, and `guide`/`track` blacklisted it as retired — `guide` could never recommend it. `data-model.md` no longer denies a reconciler exists; its `MERGED` rollup includes `delivery: direct` as `ck-index` computes it. `dashboard-templates.md` and `wave-mode.md` are rewritten to what `ck-view` emits. `commands.md` matches every skill's `argument-hint`.
- **allowed-tools**: nine skills omitted commands their own text runs (`ck-issues` in ship, `git commit` in migrate, `ck-bootstrap`/`find`/`grep` for the version gate everywhere, `gh` in build, the GitHub publish path in spec, `cp` for design's backup). Each list is complete; `migrate` carries the no-ai-guard hook like every other committing skill; `version-gate.md` states the grants a gated skill needs.

### Changed
- Stale "v5" qualifiers describing current behaviour read as v6; duplicated rationale in `version-gate.md`, `migrate`, `spec` templates, `design` and `reuse-first.md` trimmed to one statement each.

## [6.14.1] — 2026-09-14

### Added
- **references/code-craft.md** (new): the shared clean-code and comment standard — self-explaining names, one-job functions, guard clauses, no magic values, idiomatic error handling, code that matches its file; comments only when they state *why*, an invariant, a workaround, a pointer, or a public-API doc comment — never restating the code, narrating history, or keeping dead code. Ends with a four-check comment & readability scan mirroring `reuse-first.md`'s redundancy scan.

### Changed
- **build**: Phase 5.2 writes to the code-craft standard instead of the lone "comment only non-obvious logic" clause; Phase 6.1 runs the comment & readability scan after the redundancy scan and 6.2 fixes each hit; new RULE forbids shipping a restating comment or code that needs one to be read.
- **references/qa-validation.md**: Step 3.5 verifies both Phase 6.1 scans ran and spot-checks the diff against each.
- **team**: the conventions guide's Code Style section refines the shared standard (case style, doc-comment format, idioms) and never restates or lowers it.

## [6.14.0] — 2026-09-09

### Added
- **references/rtk.md** (new): the RTK integration contract — RTK is an optional third-party `PreToolUse` hook that filters command output before it reaches context. Documents the measured rewrite table, the rule that a skill must **never** hardcode an `rtk` prefix (it would break every user without the tool), and the `npm test` trap.
- **doctor**: new `rtk` check. Reports whether RTK is on `PATH` and whether its hook is wired. Never an ERROR and absence is not a WARN — it warns only when RTK is installed with no hook (paid for, doing nothing) or when a different tool named `rtk` shadows it on `PATH`.

### Changed
- **ck-code:qa-validator**: runs `npm run test` rather than the `npm test` shorthand, and never pipes a suite into `tail`/`grep`. Identical behaviour, but only the bare long form is filtered by RTK — and the QA suite run is the largest single output in the workflow.
- **references/native-commands.md**: new RTK section linking the full contract.

## [6.13.1] — 2026-09-09

### Changed
- **`plan`**: epics are now ordered **demo-first** by default — the first epic makes the app
  run with its primary surface rendering fixture data, feature UI/CLI/endpoints follow
  against one typed seam each, and backend epics implement those seams afterwards, so a
  project is exercisable from epic 01 instead of only after the backend lands. A project
  with no human-facing surface (library, daemon, pure API) says so and keeps foundation-first
  ordering. Every fixture-backed seam must be owned by a later story that removes it, linked
  by `blocked_by` and recorded in the new `ROADMAP.md` **Stub Ledger**; the Phase 4
  confirmation now shows the ordering strategy and which epic first yields a runnable demo.

## [6.13.0] — 2026-09-09

### Added
- **`ck-view`** (`scripts/ck-view.sh`, `bin/ck-view`): renders every read-only projection of a
  plan — `status`, `next`, `progress`, `state` and `waves` — directly from
  `STORIES_INDEX.md` / `FEATURE_INDEX.md`. The Ready rule, the `next` selection algorithm,
  the epic rollups, the percentages and progress bars, the guide routing table, and the
  dependency-wave + file-conflict planner now have exactly one implementation, in a script,
  instead of being re-derived by the model on every run. `blocked_by` resolves across all
  plans; `state` never writes, so `/ck-code:guide` stays read-only.
- **`ck-story`** (`scripts/ck-story.sh`, `bin/ck-story`): the one way to mutate story state.
  `ck-story set <story.md>… key=value…` validates each field against its enum, writes the
  frontmatter, then runs `ck-index` and `ck-project sync` for that plan — the three steps
  that had to be remembered separately at six call sites. Mutable fields are the state set
  only (`status`, `prior_status`, `delivery`, `pr`, `issue`, `size`); a structural field is
  refused. `--no-sync` (worktree agents) and `--no-board` (before a commit) cover the two
  cases that must not regenerate immediately.

### Changed
- **track**: renders nothing itself — one `ck-view` call, relayed verbatim.
  `references/dashboard-templates.md` is now documented as `ck-view`'s output contract
  rather than a template the model fills. `allowed-tools` gained the `git rev-list` the
  branch-topology phase always used.
- **guide**: MODE A is one `ck-view state` call. The probe, the counts and the
  first-match-wins routing table moved to `references/state-routing.md` as the script's
  spec; the model keeps the "why this fits" prose and the parallel offer.
- **build**: 1.6 / 8.6 flip status through `ck-story set`; 1.2's parallel-safe set and
  PARALLEL MODE P2's wave plan come from `ck-view waves --epic NN`; P4 flips a whole wave in
  one `ck-story` call. DELEGATED MODE passes `--no-sync`.
- **fix** 6.1 and **ship** 5.B.5 / 6.1 write frontmatter through `ck-story set`.

## [6.12.0] — 2026-09-09

### Added
- **spec**: Phase 5 offers a Claude Design link on any project with a UI and no design
  system yet, at most once per project. On accept it writes `design-brief.md` into the
  spec folder — a brief authored so the resulting design system extracts cleanly (CSS
  custom properties, the foundation group labels ck-code already looks for) — and records
  `designSystem.status: "awaiting-link"` in the spec metadata.
- **design**: `ds` now accepts the link the user hands back —
  `/ck-code:design ds <claude.ai/design url>` parses the project uuid, verifies it with
  `get_project`, and links without a picker. A successful first link closes every spec
  still reading `awaiting-link` and offers `/ck-code:team --regenerate` inline.
- **session-start hook**: surfaces a pending Claude Design link on every session start,
  before its `tasks/` early-exit — so a project that has only run `spec` still gets the
  reminder, in a session that never saw the conversation that created the brief.
- **doctor**: `spec metadata` row (a `.metadata.json` that is invalid, missing a canonical
  key, carrying an unknown one, or outside a status enum) and `design link` row (a brief
  handed out and never linked). Both WARN, never ERROR.
- **guide**: state routing reports the Claude Design link and, when one is pending, prints
  a one-line reminder after the recommendation — never instead of it.

### Changed
- **spec**: `.metadata.json` is now canonical — twelve keys, fixed order, closed set,
  emitted from a template rather than assembled per run. ADJUST backfills missing keys,
  drops invented ones, and rewrites the whole object. Adds `audience` (previously captured
  and discarded) and `designSystem`; `linkedDesign` is an array.

## [6.11.0] — 2026-09-07

### Removed
- **vendor**: the `/ck-code:vendor` skill, `scripts/ck-vendor.sh` and `bin/ck-vendor` are gone. Vendoring copied the whole plugin into `.claude/skills/ck-code/`, where it loaded as `ck-code@skills-dir` beside `ck-code@ck-marketplace` — two distinct plugin ids that never shadow each other, so both ran, every `/ck-code:*` command was listed twice, and the vendored copy froze at whatever version it was cut from.

### Added
- **bootstrap**: `ck-bootstrap` commits a ~1 KB guard into the project instead — `.claude/ck-code-required.sh`, wired as the project's own `SessionStart` hook in `.claude/settings.json` (which it also opts into the plugin). The guard fires on any clone that carries `tasks/VERSION.md`, stays silent wherever ck-code is installed, and stops the session with `/plugin marketplace add ckandrinirina/ck-code` + `/plugin install ck-code@ck-marketplace` wherever it is not — the one failure the plugin can never report itself, because the plugin is what is missing.

### Changed
- **version-gate**: the Stamp step now runs `ck-bootstrap install` in the same step that writes `tasks/VERSION.md`; the `vendor` row is dropped from the scope table.
- **session-start**: the vendored-copy update probe is replaced by a guard installer — it writes the guard on an already-stamped project (which short-circuits the gate at Tier 1 and would otherwise never get one) and announces it, and warns when a vendored tree left by 6.10.0 or earlier is still present.
- **doctor**: `vendor version` / `vendor dupes` / `vendor git` / `vendor edits` are replaced by `bootstrap` (guard missing, stale, or not wired), `bootstrap git` (gitignored or uncommitted, so it protects only this machine), and `vendored copy` (a leftover tree from the removed skill).

## [6.10.0] — 2026-09-07

### Added
- **vendor** (new skill): `/ck-code:vendor` copies ck-code into the project itself, so a
  repo carries its own plugin and a clone on any machine runs every `/ck-code:*` command
  with no marketplace and no plugin cache. Claude Code adopts any directory under
  `<project>/.claude/skills/` holding a `.claude-plugin/plugin.json` as a project-scope
  plugin (`ck-code@skills-dir`) — skills, agents, hooks and `workflows/` register, `bin/`
  joins the Bash PATH, `${CLAUDE_PLUGIN_ROOT}` resolves to the vendored folder, and it is
  enabled by default. Command and agent names are unchanged, because the namespace comes
  from `plugin.json`'s `name` rather than the folder's location. A fresh clone needs only
  the workspace trust dialog accepted, then `/reload-plugins`.
- **ck-vendor** (new script + `bin/` wrapper): the deterministic engine behind the skill.
  `install` vendors the running version (runtime components only — no README/CHANGELOG,
  ~1 MB) and records a sha256 baseline per file; `update` does a **3-way sync** against a
  newer release, resolved from the local plugin cache or downloaded from the newest
  published tag, applying only what changed (`~` updated, `+` added, `+ (restored)` for a
  file that had gone missing, `-` removed) and **never overwriting a file the user
  edited** — those are reported as `!` and keep their old baseline so the next update
  still recognises them. Also `check`, `status`, `dedupe`, `gitignore [--fix]`, `remove`.
- **Automatic update notice**: the `SessionStart` hook fires a detached, once-a-day GitHub
  probe and reads the *previous* cached result, so a new release surfaces as one line at
  session start without ever making a session wait on a socket, and stays correct offline.
  Bounded by `curl --max-time` and pre-stamped so a hung probe cannot pile up behind
  itself. Silenced with `"autoCheck": false` in `.ck-vendor.json`.
- **doctor**: four new vendor rows — `vendor version` (a newer release exists),
  `vendor dupes` (`ck-code@ck-marketplace` not pinned off, so every `/ck-code:*` command
  is listed twice), `vendor git` (the vendored copy is gitignored or uncommitted, so a
  clone would get no plugin at all) and `vendor edits`. Silent in a project that has not
  vendored; never an ERROR.

### Fixed
- **Duplicate slash commands**: `ck-code@skills-dir` and `ck-code@ck-marketplace` are
  distinct plugin ids, so neither shadows the other and both load — as does the same
  marketplace id enabled at two scopes at once (a per-project install beside the user
  one), which also pinned such projects to an old version through every release.
  `vendor install`/`dedupe` write `"ck-code@ck-marketplace": false` plus
  `"ck-code@skills-dir": true` into the committed `.claude/settings.json`; project
  settings override user settings, so the fix travels with the repo.
- **`.gitignore` that excludes `.claude/`**: git cannot re-include a path underneath an
  excluded directory, so a bare `.claude/` rule silently made the vendored copy
  uncommittable — defeating the entire point. `ck-vendor gitignore --fix` rewrites it into
  the per-child form (`.claude/*` + negations for `settings.json` and the vendored
  folder), after showing the diff; a rule in a global excludesfile or `.git/info/exclude`
  is reported rather than rewritten.

## [6.9.3] — 2026-09-07

### Added
- **explain**: `--epic NN` mode — resolves the epic folder by its globally unique number,
  reads `EPIC.md` plus every story (and the feature doc when present), and explains the
  epic's goal, each story's goal, how the stories unlock each other, and where the epic
  stands. Called with no argument or a file/concept, the skill behaves exactly as before.

## [6.9.2] — 2026-08-31

### Added
- **build / qa-validation**: Phase 6.1 now runs a redundancy scan on every story diff —
  reimplementation of code the repo already has, copy-paste inside the diff, dead code,
  single-caller wrappers, and surface no acceptance criterion asked for. The five checks live
  once in `reuse-first.md`; Phase 6.2 collapses each hit, and QA Step 3.5 verifies the scan ran
  (findings are ordinary QA issues under the existing 3-iteration cap, never a new gate).
- **native-commands**: `/simplify` documented — the cross-story pass to run after a wave merges,
  where per-story 6.1 cannot see duplication between branches.

## [6.9.1] — 2026-08-31

### Added
- **story-implementer / qa-validator / conflict-analyzer**: `effort:` frontmatter (`high`, `low`, `low`) so each agent runs at its own reasoning tier instead of inheriting the dispatcher's, and `experimental.cacheTtl:` — a new per-agent prompt-cache TTL. `story-implementer` and `qa-validator` hold `"1h"`, so a PARALLEL MODE wave no longer re-caches their system prompts on every dispatch; the one-shot `conflict-analyzer` keeps `"5m"`.

### Changed
- **references/native-commands.md**: `/code-review` now documents its effort levels (`low`…`max`, `ultra`), the `/review` alias, `--comment`, and when to reach for each before `ship`; adds `/tasks` as the way to verify a fan-out's real model and effort tiers, `/loop`, `/effort`'s new per-model default, and the built-in "Concise" output style.
- **references/subagent-fanout.md**: states the model precedence chain — per-spawn `model:` > the registered agent's frontmatter > `CLAUDE_CODE_SUBAGENT_MODEL` > the session model — since the env var is now a default rather than an override, and points at `/tasks` for verifying a wave.

## [6.9.0] — 2026-08-11

### Added
- **delivery: `direct`** — a fourth `delivery` value for work merged into the trunk without ever opening a PR. It maps to **Done**, skipping *In Review* and *Ready to Ship* (both are states a PR passes through), and closes the linked issue. Until now such a story had no `pr:` for `sync` to resolve, so it stayed `delivery`-empty and its card sat in *Ready to Ship* with the code long since on `main`. It is the one delivery value legal with no `pr:`; `ck-doctor` accepts it and reports the reverse — `direct` **with** a `pr:` — instead.
- **`ck-project landed`** — derives that value from git, in two tiers. Certain: the trunk's own copy of the story file already reads `status: done` and arrived with code (its commit touched a path outside `tasks/`, or every `files:` path is present) — applied automatically inside every `sync`, and unlike branch ancestry it still answers after the branch was deleted. Likely: a `story/`/`fix/` branch is an ancestor of the trunk, or only the files are there — reported, and written only under `--include-likely`. Needs no `gh` and no board.

### Changed
- **sync**: previews `landed` alongside `backfill`, and adds a second question to its single confirm gate — naming each unprovable candidate — when git cannot prove a landing. `--apply` and `--local` both default that answer to *leave them*. `landed` now runs on every apply path, because `sync` stops early without a configured board.
- **config**: the pre-apply repair step covers work that never had a PR, not just pre-6.4 work missing its `pr:` — a first board sync would otherwise pile every hand-merged story into *Ready to Ship*.
- **ck-index**: renders the Delivery cell as `DIRECT` and counts it toward the epic rollup exactly like `MERGED`.

## [6.8.3] — 2026-08-11

### Changed
- **build**: the story branch is now cut from a **resolved** base instead of whatever branch the run was launched on. Phase 3.5 shows `Base: <branch> — <reason>` before asking, and offers the alternatives that actually exist — resume an existing `story/<EE>-<SS>-*`, cut from the trunk for an independent PR, cut from the epic or feature branch, sync a base that is behind its remote, or stay on the current branch when that is a legal base. It also says outright when the story would silently join an epic's already-open PR, and when the real objection is "not on trunk" it offers to escalate the epic's `integration:` level rather than let a hand-picked base drift from what `ship` will target.
- **build (PARALLEL MODE)**: P1 announces the resolved `$TARGET` with its reason, its staleness against `origin`, and any open epic PR every story of the run will land in; the sync-first option folds into P3's existing single question.
- **branch-topology**: new `Start point` section — `resolve_base()` (resume an existing story branch → `resolve_parent()` → the checked-out branch only when it equals one of those), the reason shown for each outcome, and the four signals that change the suggestion.

## [6.8.2] — 2026-08-07

### Added
- **build**: claims the linked GitHub Issue for the account running the build — Phase 1.5 assigns the story's `issue:` inline, and PARALLEL MODE P4 assigns the whole wave's story issues plus the epic issue on an `--epic NN` run, so the board shows who owns the work while it is in flight. Uses `--add-assignee`, so an existing assignee is never removed, and a `gh` failure is reported without stopping the build.

## [6.8.1] — 2026-08-07

### Fixed
- **`tasks/VERSION.md` never left the version it was installed at.** Its `ck-code:` line
  records which plugin version last touched the project, but nothing rewrote it: the
  version gate's Tier-1 procedure said a skill *"may optionally restamp that one line"*,
  which made it nobody's job. A project stamped `6.0.0` still reported `6.0.0` after every
  release since.

  `session-start.sh` now owns it — a session start *is* the first run after a plugin
  update, the version is one `awk` away in `plugin.json`, and it costs no model tokens and
  no tool call, where a per-skill restamp would spend a read and a write on every
  invocation. The change is named in the session summary rather than made silently, since
  it edits a tracked file.

  It only ever rewrites an **existing** `v6` stamp; creating one stays the version gate's
  job, because a stamp written by a hook would mark an unmigrated project as clean and let
  it past the gate.

## [6.8.0] — 2026-08-07

`build`, `fix` and `ship` each reconcile as a side effect of their own job, so a project
used normally stays correct. This release covers the case where it has not been: work
merged in the browser, issues closed by hand, a plan published after the fact, or a repo
adopted from someone else.

### Added
- **`/ck-code:sync`** — one pass that reconciles indexes, `delivery:`/`pr:`, the Projects
  board and GitHub Issues, then commits the `tasks/` diff on the current branch. Previews
  every local and GitHub change and asks **once**; `--dry-run` writes nothing, `--apply`
  skips the gate, `--local` makes no GitHub call at all.
- **`ck-project issues`** performs three repairs that previously had no project-wide
  path — only the per-story equivalents inside `ship`: closing an issue whose story is
  `done` + `delivery: merged` but is still open (a closing keyword that never fired —
  squash merge, hand-opened PR, or a merge into a non-default base); ticking an epic
  checklist still showing merged stories unchecked; and appending the missing `Closes`
  lines to an **open** PR whose body names none of the issues it delivers.

  Frontmatter authorises closing in one direction only: it never re-opens an issue, never
  un-ticks a box, appends to a PR body rather than rewriting it, and writes no frontmatter.
  Checklist items match on `#N` — anchored so `#13` cannot tick `#130` — or the padded
  `[EE-SS]`, so an epic's own acceptance criteria are never touched.

### Fixed
- **`ck-project backfill` asked GitHub about work that cannot have shipped.** It queried
  every story carrying an `issue:` and no `pr:`, which on a mostly-`todo` plan meant one
  network round-trip per story to learn nothing — 55 calls and a two-minute timeout on a
  real 70-story project. Now scoped to stories and epics past `todo`: 0 calls, 6 seconds,
  same answer.

## [6.7.0] — 2026-08-07

Issue-sync automation: the four places an epic-level delivery had to be repaired by hand
are now closed. Everything derived from a PR number the plan already holds is written,
committed and reconciled without a prompt.

### Fixed
- **A story that inherited its epic's PR got a `delivery:` but no `pr:`.** `ck-project
  sync` materialized only half the answer, contradicting `ck-index.sh`'s own comment,
  rendering the Delivery cell as a bare `PR`, and tripping `ck-doctor`'s "delivery with no
  `pr:`" ERROR on every `integration: epic` project the moment its epic PR opened —
  repairable only by a hand-made "anchor delivered work" commit. Both fields are now
  written. An anchor whose PR was closed **without** merging is dropped so the story
  re-inherits, instead of re-resolving a dead number on every sync.
- **`Closes #` footers were composed by hand, so issues closed at random.** One promotion
  PR closed all five of its issues, the next closed its stories but not the epic issue,
  the one after closed nothing.

### Added
- **`ck-project closes <story|epic-dir|plan-dir>`** derives a PR body's `Closes` footer
  from frontmatter: a story's issue; an epic's issue plus every non-`skip` story under it;
  or, for a plan, every `integration: feature` epic with its stories. Reads frontmatter
  only — no `gh`, no network — so a body can be built on a machine that never
  authenticated. `ship` pastes it verbatim and never authors one.
- **`ship` Phase 2.5** reconciles merged PRs *before* staging, so a `delivery: pr → merged`
  flip rides the commit already being made rather than needing a branch and PR of its own.
- **`ship` Phase 6.6** commits a dirty `tasks/` onto the current branch with no PR and no
  prompt. When a promotion PR was just opened, the pointers travel inside it.
- **`ship` 5.A repairs a missing `Closes` footer** on a PR opened by hand or before this
  release — the last moment ship can still make it close its issues.

### Changed
- **`session-start.sh` counts work awaiting merge confirmation** — index rows still
  reading `PR #<n>` — and names it in the session summary. A local read of a generated
  file: a `SessionStart` hook that called the network would delay every session start and
  fail on an unauthenticated machine.

## [6.6.0] — 2026-08-06

Stabilisation (LTS) release: a full audit of the plugin — cross-skill contracts,
per-skill consistency, and the shell tooling — with every confirmed finding fixed.

### Fixed
- **The status bar was invisible on every v6 project.** The Delivery column added in
  6.4.0 widened the generated index row to 8 cells; `statusline.sh` still read Status at
  the 7-cell offset, so every row was discarded and the script printed nothing. Offsets
  now match the real row (verified end-to-end, including a `|` inside a story title).
- **The spec → design contract was fiction.** `spec` promised that `design` would consume
  `.metadata.json`, write `feature-spec.md` and bump the status — `design` implemented
  none of it. `design` now closes the loop (new Phase 3.12: `status: design-in-progress`
  plus `linkedDesign` pointing at the feature-doc folders), and `spec`/README describe
  the real output location.
- **`team` could never mint `expert-api`.** The guide-vs-expert litmus forbade the very
  role its own catalog defines with detection globs and a full per-role delta (and cited
  a nonexistent `expert-web` slug). The litmus now defers to the catalog's signal — a
  public/external/versioned API contract surface.
- **`guide` documented flags that do not exist.** The ship row advertised `--issues`
  (which routes to SHIP MODE, not publish) and omitted `--promote`/`--integration`;
  design gained `ds`, team its four maintenance flags, migrate `--dry-run`. `plan`'s
  roadmap summary had the same bug: `ship <folder>` without `--to-issues`.
- **`build`'s dispatch prompt disagreed with its own agent** on the return schema
  (`success` vs `done`, string vs list, boolean vs ratio) — both now state the agent's
  typed shape. Its fix/plan redirects are now real hand-offs per `skill-invocation.md`,
  matching what the workflow-map matrix already claimed.
- **`migrate` gave a v5-stamped project with nested skill folders opposite directives**
  from Phase 1, Phase S and the RULES — the branch is now defined (Phase S, then R). The
  lite-migration map and the superseded banner it writes into user repos said "v5" while
  the same run stamps `layout: v6`.
- A sweep of stale pointers: build 8.2→8.6 and the 7.4 heading, the 8.5/8.7 output
  templates showing the forbidden two-question gate, fix 4.5→4.2, ship 2.2/3.1 and
  pr-templates Phase 4→5, team's Phase 0 anchor, track's nonexistent filter argument,
  the canonical hand-off example paths missing the `epics/NN_*/` level, and leftover
  "v5" labels across build, design, track and workflow-map.

### Changed
- **`ck-doctor` no longer trusts silence.** Checks backed by python3 degrade to an
  explicit WARN when python3 is missing instead of reading empty output as a pass; the
  expected layout major is derived from `version-gate.md` at runtime (the fallback is
  cross-checked by plugin-doctor); a new `plan naming` WARN flags whitespace plan
  folders that the issue/board scripts would silently skip.
- `version-gate`'s scope table now lists `config` (hard gate) and `doctor` (hint-only);
  `doctor`'s finding table documents the `epic ids`, `story ids`, `plan overview`,
  `settings` and `plan naming` rows it can emit.
- The format hook no longer fires on `NotebookEdit` — it has no notebook formatter, so
  every such spawn was a guaranteed no-op.

## [6.5.0] — 2026-08-06

### Added
- **Skills can hand off to each other.** Every ck-code skill can now hand off to any other
  and have it actually run. A hand-off is one question with the arguments already filled
  in — never a command retyped by hand. The user still decides every time; what is gone is
  the labour of saying yes.
- **New reference `skill-invocation.md`** — the hand-off contract. Two tiers (DIRECT, where
  the skill calls `Skill` itself; DIRECTIVE, where a forked read-only skill emits a `NEXT:`
  line the session picks up), the prompt shape, a depth-3 chain guard that forbids
  revisiting a skill already on the chain, argument discipline, and failure handling.
  `workflow-map.md` gains the matching invocation matrix.
- **New executable edges** — `spec → design`, `design → team`, `team → plan`,
  `plan → design`, `plan → ship --to-issues`, `config → doctor`. Each of these already
  named its successor in prose and made you retype it with arguments you had just supplied.
- **The read-only skills hand off too.** `guide`, `track` and `doctor` end with a `NEXT:`
  line the session offers as a one-click run, while keeping their forked, read-only,
  cheap-model execution exactly as it was. `explain` is the one read-only skill with no
  hand-off — explaining finished work implies no next step.

### Fixed
- **`fix` and `team` were unreachable.** Both carried `disable-model-invocation`, which
  removes a skill from the Skill tool's registry entirely. Every documented hand-off to
  them silently never fired — including `build`'s team gate, which invoked `ck-code:team`
  from three separate call sites (`skill-detection.md`, `build/SKILL.md`,
  `build/references/parallel-mode.md`). None of the three could ever run.
- **Hand-offs cost two prompts instead of one.** No skill listed `Skill` in `allowed-tools`,
  so a skill's own confirmation was followed by a separate permission prompt for the
  invocation itself. The nine write skills now list it.
- **The version gate now self-heals.** A pre-v6 project used to cost two retypes — type
  `/ck-code:migrate`, then retype the original command from memory afterwards. The gate
  already invoked `migrate` and resumed the caller in its written procedure; it simply could
  not execute it. It now offers migration once and resumes the original command with its
  original arguments.
- **`plugin-doctor` enforces the contract.** Four new release-blocking checks: every
  hand-off target exists, no target is made unreachable by `disable-model-invocation`, every
  write skill can call `Skill`, and no read-only skill does. The second check is the
  permanent guard against the defect above returning.

## [6.4.1] — 2026-08-05

### Fixed
- **config** (`/ck-code:config board`): `ck-project backfill` was documented as a repair
  step *after* the first sync was applied. Work merged before the delivery axis existed
  carries no `pr:`, so it resolves as finished-but-never-shipped — applying first moved
  every long-merged card out of Done into **Ready to Ship** in full view of anyone watching
  the board, then repaired them on a second pass. Backfill now runs off the dry-run
  preview, before anything is applied, and `github-projects.md` states the constraint
  beside the command itself. Behaviour of `backfill` and `sync` is unchanged; only the
  order the skill runs them in was wrong.

## [6.4.0] — 2026-08-05

### Added
- **Delivery — the second axis.** `status: done` meant "the work is finished" and nothing
  more, so a story committed locally, a story with an open PR, and a story merged into the
  trunk were indistinguishable. Two new story-frontmatter keys separate the questions:
  `pr:` (the PR number carrying the work) and `delivery:` (empty → `pr` → `merged`).
  `status` stays the work axis with its exact previous meaning — `blocked_by` still
  resolves against `done` alone, because at `integration: epic` stories merge into an epic
  branch and never touch the trunk, so gating dependencies on `merged` would deadlock every
  epic-level plan. Both keys are optional and empty ≡ pre-6.4 behaviour: **no layout bump,
  no `/ck-code:migrate` run**.
- **Two new board columns, and a board order that follows the flow.** A provisioned board
  now gets seven: **Blocked · Todo · In Progress · Ready to Ship · In Review · Bugs ·
  Done**. *Ready to Ship* is finished work with no PR yet — the state that previously had
  nowhere to live. *Bugs* leaves Blocked because they are opposites: a diagnosed bug is
  always actionable and outranks all todo work in `track next`, while a blocked story
  cannot be started at all; one column for both hid the most urgent item on the board.
  An adopted board keeps its own shape, and an empty `board_<role>` is still skipped
  rather than failed.
- **`ck-project sync` reconciles delivery from GitHub.** A PR is merged in the browser with
  no ck-code process running, so every sync re-asks: one batched `gh pr list` per plan
  resolves every recorded `pr:`, writes back the delivery it implies, regenerates the views
  and then places the cards. `delivery` is a cache over an immutable anchor, so it
  self-heals. A PR closed without merging clears it and warns; one merged into a branch
  that is not the trunk is reported rather than silently accepted.
- **`ck-project backfill`** recovers `pr:` for work shipped before 6.4 by asking GitHub
  which PR closed each linked issue, so an upgrading project does not show long-merged
  stories as *Ready to Ship*. Run once per plan.
- **`ck-project init --reorder`** rewrites an existing board's column order to the preset,
  then re-places every card. It deliberately does **not** imply `--extend`, which matches
  preset *names* and would add a duplicate "Todo" beside a board's own "Backlog".
- **`trunk_branch:` in `tasks/SETTINGS.md`** (`/ck-code:config trunk <branch>`) — the
  branch every PR targets and the one a story must merge into to count as delivered. One
  definition, so the PR base and the delivered test cannot disagree; absent, it is the
  repository default exactly as before. Setting it also retires `ship`'s per-PR
  `main`/`develop` prompt.
- **`STORIES_INDEX.md` gains a `Delivery` cell** (`—` / `PR #<n>` / `MERGED`) and
  `FEATURE_INDEX.md` gains a **`MERGED`** tier above `DONE`. Both are finished states —
  every unfinished set excludes both, so a shipped feature is never re-offered for building.
- **doctor**: validates `delivery` against its vocabulary, and reports `delivery` with no
  `pr:` — nothing anchors it, so sync can never re-check whether it merged.

### Changed
- **The sticky In Review rule is gone.** `ship` used to push a card with
  `ck-project set <issue> in_review` and `sync` was forbidden from moving it back, because
  "a PR is open" was not expressible in frontmatter. `delivery: pr` is that fact now, so In
  Review is an ordinary derived column and cards move in both directions. `ship` records
  the PR in frontmatter instead of pushing the card.
- **Board adoption** learned the two new roles, and two name collisions are fixed: a
  "Bugs" column was previously claimed by `blocked` (which matched `*bug*`), and a "Ready
  to Ship" column would have been claimed by `todo` (which matches `*ready*`).

## [6.3.0] — 2026-08-05

### Added
- **build** (`/ck-code:build`): a wave now marks its stories `in-progress` on the target
  branch before dispatching them, so their Projects cards reach **In Progress** and the
  epic card rolls up with them. Previously the status lived only inside each agent's
  worktree, where the orchestrator could never see it, and cards jumped from Todo
  straight to Done.
- **doctor** (`/ck-code:doctor`): a `board` row reports cards sitting in a column their
  story's `status:` does not call for, with `ck-project sync` as the fix. WARN only — a
  board is a generated view, so drift can never fail a release gate.

### Fixed
- **build**: wave and parallel runs regenerated the indexes after a merge but never synced
  the board, so a completed story's card stayed in Todo until someone ran `/ck-code:ship`
  for it.
- **fix** (`/ck-code:fix`): triaging a story to `bug` never moved its card to **Blocked**,
  and `ck-project` was missing from the skill's `allowed-tools`, so the call would have
  been refused even once added.
- **build**: restoring `prior_status` at the end of Bug-Fix Mode left the card stranded in
  Blocked.
- **build**: the QA loop's 3rd-iteration ABORT path reverted a story's frontmatter to
  `todo` without moving its card back, leaving it stranded wherever QA had last left it.

### Changed
- **build**: a story with status `IN PROGRESS` and satisfied dependencies is now dispatchable
  in PARALLEL MODE, alongside `TODO` and `BUG`. Without this an aborted wave would strand the
  stories it had already marked in progress.

## [6.2.0] — 2026-08-05

### Added
- **config** (`/ck-code:config`): reads and writes `tasks/SETTINGS.md`, the new per-project
  settings file — turn GitHub issue tracking on or off, pick or create the GitHub Project
  whose board mirrors story status, re-map board columns, or show what is configured.
  `show` / `board` / `on` / `off`.
- **ck-project** (`bin/ck-project` → `scripts/ck-project.sh`): treats a Projects v2 board as
  one more **generated view of story frontmatter**, like `STORIES_INDEX.md`. `sync` computes
  the column each card belongs in and pushes only the differences, so the board cannot drift
  and re-running is free — a re-sync of an unchanged plan costs two `gh` calls. Because the
  reconcile is idempotent there is no board migration: the first sync of a plan published
  before the board existed back-fills every card. Subcommands `discover`, `init`, `sync`,
  `set`, `show`; `--dry-run` on `init`/`sync`.
- **ck-project init**: adapts to whatever columns a board already has, matching option names
  to roles case-insensitively and leaving unmatched roles empty — an empty role is a skipped
  transition, never an error, so a three-column board and a five-column one are both driven
  by the same code. An existing board is never mutated without `--extend`; `--create`
  provisions Todo / In Progress / In Review / Blocked / Done by sending the option-set
  **union**, since `updateProjectV2Field` replaces the whole set and would otherwise delete
  the user's columns.
- **ck-issues**: attaches every story issue to its epic issue as a **native sub-issue**,
  which gives the epic a progress bar and lets a board roll story cards up. Already-attached
  stories are skipped, so re-running back-fills a plan published before this existed and
  creates nothing. All issue database ids are read in one paginated call.
- **doctor**: check 9 — `tasks/SETTINGS.md` parses, the configured project is reachable, and
  every mapped column still exists on the board. Never an ERROR: a stale mapping costs a
  skipped card move, not a lost story.

### Changed
- **build** 1.6 / 8.6 and **ship** 5.B / 6.1 / P4: keep the board current alongside the
  `ck-index` regeneration. `ship` 5.B pushes the card to the review column when it opens a
  PR — the one board state frontmatter cannot express — and `sync` then never moves a card
  out of that column except to Done. Every board call is a no-op when `tasks/SETTINGS.md` is
  absent or `github_issues` is off, and a board failure never blocks a commit or a build.
- **ship** `--to-issues`: offers board setup inside the existing P3 confirm rather than as a
  second round-trip, and places the cards after publishing so a plan whose stories are
  already `done` does not arrive as a wall of Todo.

## [6.1.0] — 2026-08-05

### Added
- **ck-issues** (`bin/ck-issues` → `scripts/ck-issues.sh`): publishes a `tasks/<slug>/`
  plan to GitHub Issues in one call — labels, issue creation, `issue:` write-back, the
  epic→story relink and the `ck-index` regeneration. Idempotent: an entry that already
  carries an `issue:` is reused, so re-running is the supported way to finish a partial
  publish. Supports `--mode feature|epics|stories`, `--dry-run`, `--repo`, `--pace`,
  `--no-index`; exits `1` when any `gh` call failed.

### Changed
- **ship**: `--to-issues` now runs `ck-issues` instead of driving `gh` per issue. Hand-driving
  a 12-epic plan was ~200 tool calls paced by a foreground `sleep` that agent harnesses
  commonly block — a dead end that pushed agents into writing a throwaway publisher script
  per run. Rate-limit pacing, ordering and write-back are now inside the script. P2 previews
  the plan with `--dry-run` rather than reading every epic and story file into context.
- **ship**: `issue-bodies.md` now documents what `ck-issues` emits per mode instead of
  carrying `gh issue create` templates to run by hand.

## [6.0.0] — 2026-08-05

### Changed
- **BREAKING — layout `v5` → `v6`: epic and story ids are now unique across every plan.**
  Epic numbering restarted at `01` in each new plan folder, so two plans could both own
  epic `01` and story `01-01`. Everything that consumes an id — `build --epic NN`,
  `build EE-SS`, `blocked_by`, the `epic/<NN>-*` branch glob, `ck-doctor`'s dependency
  graph — had no way to tell which plan was meant and silently resolved to whichever it
  reached first. `EE-SS` now names exactly one story anywhere. The id *format* is
  unchanged; only its scope widened.
- **plan**: all three modes allocate the next epic from the project-wide maximum, derived
  from the epic folders on every run and never stored. Continue mode changed too — it read
  the extended folder's own last epic, which is wrong once a newer plan holds a higher
  number. `--quick --epic NN` now resolves its plan from the number instead of asking.
- **build**: PARALLEL MODE P1 resolves the plan from the epic number; more than one match
  stops the run and routes to `migrate` rather than guessing or asking.
- **version gate**: `LAYOUT` `v5` → `v6`, with a `DUPES` probe. A project whose epic
  numbers already do not collide — every single-plan project — re-stamps silently and
  never runs a migration.

### Added
- **migrate**: **Phase R** renumbers colliding epics, on every migration path. The oldest
  plan keeps its numbers (so its merged branches and published issues stay valid), offsets
  preserve gaps, and a re-run is a no-op. Hard-stops on any affected branch with an open
  PR; rewrites folders and frontmatter mechanically but confirms prose id references one
  by one; reports stale `[EE-SS]` issue titles without ever writing to GitHub.
- **ck-doctor**: `epic ids` and `story ids` uniqueness checks, run ahead of the dependency
  check so a collision reports its real cause instead of phantom dependency errors, plus a
  guard for an `epics/` directory with no overview file (invisible to `ck-index` and to
  `migrate`, yet still contributing story ids).

### Fixed
- **ck-doctor**: duplicate story ids were reported as malformed frontmatter, which named
  no fix and mixed an identity fault in with parse errors. They are now their own check
  and point at `/ck-code:migrate`.

## [5.9.1] — 2026-08-04

### Changed
- **build**: PARALLEL MODE picks isolation from wave width, not mode. A wave of two or more
  stories still fans out one worktree agent per story; a wave holding exactly one story is
  dispatched **solo** — one agent in the main checkout on the target branch, with no worktree,
  no cold dependency install, and no conflict-and-merge stage. `--epic NN` therefore always
  delegates every story to an agent, including a lone remaining one, instead of falling back
  to an inline build. Solo dispatch cuts a `story/…` branch in the main checkout when the
  target is a protected default branch, so implementation still never lands on `main`.
  P5 derives a solo run's integrity from a base SHA recorded at dispatch and stops the wave on
  branch drift; P6 is skipped; P7 QA runs without isolation; P8 skips the merge when the work
  already sits on the target. `story-implementer` now documents both placements and enforces a
  branch guard when it has no worktree holding it in place.

## [5.9.0] — 2026-07-31

Optional integration with Claude Design (`claude.ai/design`). A project can link a design
system once; ck-code then caches it in the repo and builds UI exactly against its tokens
and component sources — offline, and with a single API call when nothing has changed.
Projects that never link one are untouched: the absence of
`docs/architecture/design-system/` is the whole off switch.

### Added

- **design**: `ds` mode (`/ck-code:design ds`) links a Claude Design system and caches its
  tokens and component sources under `docs/architecture/design-system/`. The cache is
  git-tracked on purpose — parallel builds run in separate worktrees, and a gitignored
  cache would make every agent re-download it. Freshness is tiered: an unchanged system
  costs one `list_projects` call and stops there.
- **team**: generates `guide-design-system` when a design system is cached, carrying the
  token table and component inventory **verbatim** so UI stories load them automatically
  through the existing `paths:` auto-load. Exempt from the 150-line guide budget — an
  inventory is data, and truncating it silently drops components.
- **build/fix**: UI stories read the cached design system as an on-demand global and port
  component markup exactly; QA flags hardcoded values where a token exists, components
  built without reading their cached source, and undeclared new components.
- **doctor**: `ck-doctor.sh` verifies the design-system cache locally — every card recorded
  as cached exists and matches its manifest `sha256`. WARN only, and silent when no design
  system is present.
- **references/design-system.md**: new plugin-wide procedure owning the cache layout,
  freshness protocol, component lookup order, and fidelity rules.

### Notes

- Pull-only. ck-code calls the `DesignSync` read methods and never writes to a design
  system, so no permission prompt originates from ck-code.
- After one sync the integration needs no tool, no login, and no network — the git-tracked
  cache is what `build` reads.
- Remote-drift detection deliberately lives in `design ds`, not `doctor`: `doctor` is
  read-only, allowlisted to `Bash(ck-doctor*)`, and runs forked, so it cannot make a
  network call. It reports local cache integrity instead.
- Not an architecture-layout change — the new directory is additive and optional, and
  feature discovery is scoped to `features/`, so no `LAYOUT` bump and no `migrate` update.
- `lite-migration.md` re-checked: mapping still holds, ck-code-lite has no design-system
  counterpart.

## [5.8.0] — 2026-07-30

An audit of the plugin against the current Claude Code plugin and skill specifications.
Nothing about the design → plan → build → ship workflow changes; what changes is how much
of the harness ck-code lets do the work instead of instructing the model to do it.

### Added

- **bin/**: `ck-index` and `ck-doctor` ship as executables. Claude Code puts a plugin's
  `bin/` on the Bash tool's `PATH`, so every skill now invokes the bare command instead of
  spelling out `"${CLAUDE_PLUGIN_ROOT}"/scripts/ck-index.sh`. Beyond brevity this fixes a
  real failure: `$CLAUDE_PLUGIN_ROOT` is **empty** inside a `Workflow` subagent, where the
  old form silently resolved to nothing.
- **allowed-tools on all 12 skills**: the `git`, `gh`, and `ck-index` calls a skill actually
  makes are pre-approved for the turn that invokes it, ending the one-prompt-per-command
  interruption during `build` and `ship`. Grants are narrow — `build` cannot `git push`;
  only `ship` can — and expire with the next user message.
- **no-ai-guard.sh**: `references/no-ai-references.md` was enforced only by prose a model can
  drift past. It is now a skill-scoped `PreToolUse` hook on `ship`, `build`, `fix`, and
  `spec` that blocks any commit/PR/issue command carrying an AI-authorship trailer or
  footer. It matches the trailer *forms*, not the words, so a commit that legitimately
  discusses Claude Code still passes. Fail-open: any parse error allows the call.
- **workflows/**: `team-research.js` and `team-generate.js` are registered plugin workflows
  invoked by name, replacing the inline scripts pasted from reference files. A named
  workflow has a stable identity across runs, which is what lets `resumeFromRunId` replay
  a died-halfway fan-out from cache — the reason the `Workflow` backend exists at all.
- **userConfig**: the three model tiers are configured in `/plugin` → ck-code and
  substituted into the dispatch tables at load time. This replaces `CK_MODEL_FAST` /
  `CK_MODEL_BALANCED` / `CK_MODEL_ADVANCED`, which were mentioned in exactly one line of one
  reference file, had no documented default, and required hand-exported environment vars.
- **Progress tracking**: the eight multi-phase skills open a `TodoWrite` list at Phase 0 with
  one todo per phase. Parallel mode already had a live board via `TaskCreate`; the
  sequential path showed the user nothing during a long run.

### Fixed

- **build (agent-prompts, parallel-mode), subagent-fanout**: the dispatch templates told the
  model to emit `model: fast (Haiku)` and `model: <balanced default…>`. The `Agent` tool's
  `model` parameter accepts only the literal aliases `haiku`, `fable`, `sonnet`, `opus`, so a
  copied template produced a rejected call. The tier names are now clearly ck-code prose with
  an explicit alias map, and `fable` — previously absent from every tier table — is included.
- **native-commands**: claimed `effort:` and `model:` frontmatter were both automatic levers.
  No skill set `model:`. The four read-only skills now pin `model: haiku`, and the claim
  matches what ships.

### Changed

- **Version gate (Phase 0)**: the layout stamp is injected with a `` !`…` `` dynamic-context
  command, so Claude Code renders it before the skill content is sent. Phase 0 costs zero
  tool calls in the common case instead of a `Read` on every change-producing skill. The
  injection resolves from the git repo root, so a skill invoked from a subdirectory still
  finds the stamp.
- **doctor, explain, guide, track**: forked skills declare `agent: Explore` rather than
  forking the default full-tool agent and subtracting capability with `disallowed-tools`,
  and pin `model: haiku` so they cost a cheap model regardless of the session model.
- **plugin-doctor.sh**: two new release checks — `claude plugin validate --strict` (catches a
  misspelled or foreign `plugin.json` field that Claude Code would silently ignore) and a
  `bin/` executable-bit check (a non-executable file there is invisible at runtime with no
  error, and every skill calling it as a bare command fails).

### Deliberately not done

- **No bundled `.mcp.json` for context7.** `team`'s research already resolves context7 as an
  MCP server, a CLI, or WebSearch, in that order. Declaring the server here would start a
  second copy for every user who already has context7 installed as its own plugin.
- **No `dependencies` entry for ck-code-lite.** The field declares plugins this one
  *requires*; lite is a mutually exclusive alternative, and there is no "conflicts" field to
  express that.

## [5.7.0] — 2026-07-30

### Added

- **doctor**: new read-only skill `/ck-code:doctor` reporting what is broken in the
  project, with the command that fixes each finding. Checks the layout stamp and nested
  team-skill folders; story frontmatter (parses, required keys present, `status`/`size`
  in vocabulary, no duplicate ids, no `bug` story missing its `## Bug Report`); index
  drift against the story frontmatter; `blocked_by` resolution, self-blocks and cycles;
  epic-slug to feature-doc routing; team-skill registration and frontmatter validity; and
  orphan `epic/*` branches. Exits 1 on any error.

  Index drift is detected exactly — `scripts/ck-doctor.sh` regenerates into a throwaway
  copy and diffs, so the check never writes to the project. Nothing in the skill mutates
  state; repair stays with `migrate`, `design`, `team`, or a deliberate `ck-index.sh` run.

## [5.6.2] — 2026-07-30

### Fixed

- **build, plan, fix, ship, design, migrate, track**: `ck-index.sh` skips a malformed
  story with a `ck-index: WARN` line on stderr, so one bad file can never block a whole
  plan — but only `track` and `migrate` were told to report it. Any other skill that
  regenerated the views dropped that story from every generated index **silently**: it
  disappeared from the dashboard, from the epic rollup and from `next`-story selection
  while its file stayed on disk, which reads as "completed" rather than "invisible".
  `references/stories-index.md` now owns the relay contract and every skill that runs the
  generator carries the rule.

## [5.6.1] — 2026-07-30

Stability release — the LTS baseline for the v5 layout. No behaviour was added; this
fixes three defects that were shipping silently and aligns every version label on v5.

### Fixed

- **build, design**: a `": "` inside the unquoted `description:` made the whole YAML
  frontmatter unparseable, so `name`, `description`, `argument-hint` and `effort` were
  all discarded and neither skill registered correctly. Both descriptions are rephrased,
  and `update-skill` now gates every release on a frontmatter parse check.
- **session-start hook**: compared `tasks/VERSION.md` against `layout: v4` while every
  skill gates on `v5`, so a correctly-migrated project was told to run `/ck-code:migrate`
  at every session start and never received its story-count summary. The layout constant
  is now named in the script and tracks `references/version-gate.md`.
- **session-start hook**: a story title containing a `|` shifted the status column, so
  that story was dropped from the TODO/IN PROGRESS/DONE/BUG counts. Escaped pipes are
  neutralised before the split.
- **ck-index.sh**: quoted frontmatter (`epic: "01"` — a natural way to protect a leading
  zero from YAML 1.1 octal parsing) leaked its quotes into every generated cell and broke
  the `EPIC.md` lookup, blanking the `Description` and `Docs` columns of
  `FEATURE_INDEX.md`. Frontmatter scalars are now unquoted on read.

### Changed

- **docs**: labels describing the *current* layout said `v4`; aligned on `v5` across the
  skills, shared references, migration maps and README. Genuine v3→v4 and v4→v5 history
  is left intact.
- **migrate**: corrected the claim that an already-`v4` project is a no-op — it still
  needs Phase S to flatten the team-skill folders.

### Added

- **LICENSE**: the MIT text the README and `plugin.json` already referenced.

## [5.6.0] — 2026-07-30

### Changed

- **team**: generated skills are written to flat `.claude/skills/expert-<role>/` and
  `guide-<tech>/` folders instead of nesting under `experts/` and `guides/`. Claude Code
  discovers project skills at `.claude/skills/<skill-name>/SKILL.md` and takes the command
  name from that directory, so the nested files were never registered as skills — no
  `/expert-<role>` command existed and no guide auto-loaded outside a ck-code `build`/`fix`.
- **skill-detection, qa-validation, build (parallel mode), plan, guide, workflow-map**: every
  glob, `ls`, and `Read` path follows the flat layout.
- **version-gate**: `LAYOUT` bumped to `v5` with a `NESTED` marker that detects the old
  folders, plus its own BLOCK message; the stamp is now `layout: v5`.

### Added

- **migrate**: Phase S flattens the team skill folders with `git mv` (history preserved),
  refuses to overwrite an existing flat folder, and reports every move. A v4 project needs
  only this one step — its stories, epics and architecture docs are already current.

## [5.5.3] — 2026-07-30

### Changed
- **build**: PARALLEL MODE no longer barriers the whole wave before conflict analysis and QA — P5 (integrity) and P7 (QA) now run per branch as each agent returns, so a finished story's QA overlaps with a slower story still coding. P6 and P8 stay barriers: a merge order needs every branch, and a merge needs a settled target.
- **build**: parallel-mode.md documents the worktree dependency bootstrap — every worktree is a bare checkout, so N agents pay N cold installs. Per-stack guidance to share immutable caches (pnpm store, `CARGO_TARGET_DIR`, `UV_CACHE_DIR`) and never a mutable install tree.

## [5.5.2] — 2026-07-30

### Changed
- **statusline**: **percentages now appear at the feature and epic levels only** — the two whose ratios summarise many rows and where the reader has no denominator of their own. The story segment keeps its criteria ratio without one (`⚡ 01-03 Password reset flow 5/8`), and the live-work segment keeps the ids without one (`⚙ 01-04, 02-01`). Both of those figures came from acceptance-criteria checkboxes, which are ticked as a story *finishes* rather than as it progresses, so they read `0%` for almost the whole life of the story they were meant to track — a number that moves only at the end measures nothing, and beside `5/8` it was a second rendering of the two digits next to it.

### Removed
- **statusline**: the `next 01-04` segment. With no story in play the story slot is now simply absent. `next` was a *recommendation* on a line that otherwise reports only where you **are**, and it duplicated `/ck-code:track next` — which can weigh a choice (size, blockers, epic order) as a status bar never could. The blocker-resolution pass over every TODO row goes with it.

## [5.5.1] — 2026-07-30

### Changed
- **statusline**: one colour per **role**, identical at every level — dim for structure (the `ck-code` mark, the `epic` / `next` / `⚙` labels, separators) and for every percentage, cyan for identity (feature, epic, story id and title, merge target, worktree ids), green for every done / total ratio, yellow and red for status alone. Colour had been tracking the *segment* instead of the value: the feature's ratio was green while the epic's and the story's were plain, percentages were dim twice and yellow once, and names were cyan at the feature but uncoloured at the epic — so the line had to be learnt segment by segment rather than once. The `✓` on the feature ratio goes with it; once every level reads done / total it marked nothing the others lacked.

## [5.5.0] — 2026-07-30

### Changed
- **statusline**: the segments now run **feature → epic → story → target → live work**, one level of the plan each, every level counted in the unit below it and each narrower than the last. The story previously sat *before* its epic, which asked you to hold an id in mind until the context that gives it meaning arrived; reading left to right now answers *which feature, which epic, which story, how far* in the order those questions are actually asked. The feature's open (`2⚡`) and bug (`1✗`) story counts move up beside the feature they describe, where they can no longer be read as belonging to the epic or the story further right.
- **statusline**: `⚙ 3 wt 45%` becomes `⚙ 01-04 30%, 02-01 0%` — **every story a worktree is building**, sorted by id, each with its own criteria percentage from that worktree's own copy of the story file. A count says work is happening somewhere; the ids say which stories are moving and which are stuck, and one story at `0%` while its neighbours climb is the fan-out failure an aggregate percentage hid. `+N` marks worktrees the plan cannot name.
- **statusline**: the standalone `3 ☐` becomes a ratio inside the story segment (`⚡ 01-03 Password reset flow 5/8 62%`). Every other level already reads done / total, and `10/11` says *nearly done* without the reader having to supply the denominator.

### Fixed
- **statusline**: the live-work segment counted the worktree list by position — the session's own checkout was excluded only when it happened to be the first record, so from inside a fan-out worktree the line repeated that agent's story under `⚙`, and the main checkout (parked on an epic branch, running nothing) was counted as an implementer. It is now excluded by path, and only `story/`/`fix/` worktrees count.

## [5.4.0] — 2026-07-30

The status bar was answering the right question about the wrong feature. It now resolves *which plan the branch belongs to* before counting anything, and reports each level of the plan in the unit below it.

### Fixed
- **statusline**: the plan came from the nearest `tasks/` and was never checked against the branch. Story ids and epic numbers are unique **per plan**, not across plans, so a `tasks/` holding several features answered one branch several ways: `epic NN d/t` summed every feature's epic NN, the plan total spanned every feature ever planned, and the wave percentage resolved a worktree's `02-01` to whichever index listed it first. In a multi-repo project — code repo checked out under the repo that owns `tasks/` — a stale plan left beside the code won outright: `ck-code epic 02 3/3 · 11/11 ✓ 100% · ⚙ 1 wt 100%` was an abandoned feature's finished epic 02, its story count, and its ticked criteria, while the epic actually being built stood at 0/6. Now every ancestor holding a plan is a candidate and the branch decides: an `epic/<NN>-<slug>` branch must match an epic folder's slug (or its `slug:`, so a rename does not orphan it), a story branch needs its id backed by a word of the branch slug. **A branch no visible plan owns renders nothing** — a confident wrong number is worse than an empty status bar.
- **statusline**: git probes (branch, worktrees) now stay in the session's own checkout instead of following the plan. In a multi-repo layout the fan-out worktrees belong to the code repo and the plan to its parent; reading both from one directory made the other invisible.
- **statusline**: a feature with no DONE story rendered `/12 ✓` — an awk counter that was never incremented prints as the empty string. Project-wide counts almost never hit it; feature-scoped ones hit it on day one of every feature.
- **subagent-statusline**: a row's `5/8 63%` took the first index row carrying that id, so with several plans in `tasks/` (or a stale one beside the code) an agent's progress could be read from a different feature's story file. The agent's own branch slug now decides, and plans above the worktree are searched too.

### Changed
- **statusline**: the line reports the **feature in epics**, the **epic in stories**, the **story in criteria** — `points-flow 1/5 ✓ 16% · ⚡ 02-01 … · epic 02 read-api 0/6 0% · 11 ☐`. The feature and the epic are now named, not just numbered: `epic 02` means nothing until you know which feature's epic 02 it is, which is exactly the question a multi-feature `tasks/` raises and no branch name answers on a story branch. Both levels carry a percentage. This replaces the plan-wide `12/20 ✓ 60%` story ratio, which told you the size of the plan rather than where you stood in it; it still renders when no branch identifies a feature (on `main`, a detached HEAD), where project-wide really is all there is to say. An epic counts as done when every story in it is — the rule `ship` already applies when closing one.

### Compatibility
No migration and no layout bump; both scripts read the same generated `STORIES_INDEX.md` shape as before, and the status bar stays opt-in (`scripts/statusline.sh --install`). Hard dependencies are still `awk` + `git`. What changes is what renders: single-feature projects keep the same segments (plus the feature and epic names), while a project whose branch names no plan it can see now renders nothing where it previously rendered another feature's counts. The plan search walks at most 8 ancestors and stops at `$HOME`.

## [5.3.0] — 2026-07-30

More of the project state you had to *ask* for now arrives for free. Everything added here is drawn by the terminal, so the printed output and the context window are untouched — the only budget spent is render latency (~50ms idle, ~85ms during a fan-out).

### Added
- **statusline**: four conditional segments — `epic NN d/t` (the epic in context), `N ☐` (acceptance criteria still unchecked on the active story, the field that distinguishes *nearly done* from *in progress*), `→ epic/NN` (where a finished story merges, only when `integration` is `epic` or `feature`), and `⚙ N wt` (live PARALLEL MODE worktrees). With no story in play the story slot becomes `next EE-SS` — the first TODO whose blockers are all DONE, replacing a `track next` round-trip.
- **statusline**: percentages — plan-wide `12/20 ✓ 60%`, and a wave figure on the worktree segment (`⚙ 3 wt 45%`) aggregated over the fan-out's stories. Both come from acceptance-criteria checkboxes, the only progress signal with a *denominator*; a diff stat or a token count has none. Read from each **worktree's own** copy of the story file, since that is where its agent ticks the boxes — the main checkout reads 0% until the merge.
- **subagent-statusline**: rows now carry `5/8 63%` (that story's criteria, counted in that agent's worktree) and `+214/-18` (its diff against the branch the fan-out was cut from). **A row with no diff field has written no code** — the failure `build` P5 otherwise only catches after the agent reports success.

### Changed
- **statusline**: awk now emits a field record and bash composes the line, so the criteria count, the integration level and the worktree probes join the same render without a second pass over the indexes. Hard dependencies stay `awk` + `git` (`jq` remains optional, `--install`-only), and the record is US-separated because a tab is IFS whitespace and would collapse the empty fields a branch with no active story legitimately produces.
- **statusline**: on an epic branch, `→ epic/NN` is suppressed — it names the branch you are already on. Ahead/behind against the parent was considered and left out: ccstatusline-style bars already carry branch state, and it was the weakest signal per column of width.

### Compatibility
Additive and still opt-in for the status bar (`scripts/statusline.sh --install`); the subagent rows ship enabled as before. No migration, no layout bump. Same coupling as 5.2.0 to know about — both scripts read the `STORIES_INDEX.md` column shape emitted by `scripts/ck-index.sh`, and the row probes additionally assume the `story-EE-SS` dispatch label or an id in the agent's description; a change to either must update the scripts in the same release.

## [5.2.1] — 2026-07-30

### Fixed
- **statusline** (`scripts/statusline.sh`): an `epic/<NN>-…` branch showed plan-wide counts with no active story, because the story id was only ever read out of a `story/`/`fix/` branch name. Since 5.1.0 made `integration: epic|feature` a normal way to work, that is exactly where a main session sits while its stories are built — so the epic's own open story is now resolved from the index (in progress before bug, lowest id among equals, so the pick is stable across renders and across plans). An epic with nothing open, an unknown epic number, and a branch with no number all still render counts only.

## [5.2.0] — 2026-07-30

Progress you can see without paying for it. ck-code's printed output stays as terse as it was — the visibility moves to the status bar, where the terminal renders it and the model never spends a token on it.

### Added
- **statusline** (`scripts/statusline.sh`): an opt-in status bar showing the active story — derived from the git branch, never stored — plus plan-wide `done/total`, in-progress and bug counts, using the same glyph vocabulary as the subagent status row (`⚡ ✓ ✗ ○`). This is legibility bought at **zero token cost**: the status bar is drawn by the terminal, not by the model, so it neither spends output tokens nor occupies context — the reason ck-code keeps its *printed* per-phase output to one line each rather than to banners.
- **statusline**: `--install [--project] [--force]` writes the `statusLine` key into user or project `settings.json` with an absolute self-resolved path, preserves every other setting, backs the file up, and refuses to clobber an existing `statusLine` without `--force`. A plugin's own `settings.json` may only set `subagentStatusLine`, so a plugin cannot ship this key itself — hence an installer rather than a default. `refreshInterval: 5` keeps `build` PARALLEL MODE worktrees visible while the main session is idle.
- **statusline**: composes as one segment of an existing status line — it reads the same stdin JSON and prints nothing outside a ck-code project, before `plan` has generated an index, or when every story is `skip`. `jq` is optional for rendering (falls back to `$PWD`) and required only by `--install`; without `git` it degrades to plan-wide counts. Multi-plan projects resolve an ambiguous branch id to the story that is actually open, and a title containing an escaped `|` is read correctly by anchoring the index columns from the right.

### Compatibility
Additive and opt-in: no migration, no layout bump, and nothing changes for a project that never installs it. One new coupling to know about — `statusline.sh` reads the `STORIES_INDEX.md` column shape emitted by `scripts/ck-index.sh`, so a future change to those columns must update the script's field offsets in the same release.

## [5.1.0] — 2026-07-30

Work no longer has to land one story at a time. An epic can be reviewed as a single PR, and a multi-epic feature as a single deliverable, chosen once per epic and then applied with no further prompts.

### Added
- **branch-topology** (`references/branch-topology.md`): new plugin-wide reference — the single definition of the three integration levels and everything derived from them (parent resolution, lazy branch creation, the `--no-ff` story merge and its conflict path, the promotion gates, cleanup). `ship`, `build` and `track` link to it and never restate it.
- **EPIC.md frontmatter**: one new key, `integration: story|epic|feature` (empty ≡ `story`). It is the only stored state — branch names are **derived**, never stored, and an epic branch is looked up by its immutable number (`epic/<NN>-*`) so renaming an epic slug cannot orphan it. `plan`'s epic template now emits the key, and a lite migration leaves it empty.
- **ship**: at level `epic`/`feature`, a finished story merges into its epic branch with `--no-ff` (so the epic PR reads story-by-story and `git log --first-parent` is a story list) and the merged story branch is deleted for you. Phase 5 stays **one** question; only its options change.
- **ship**: a promotion gate fires the moment an epic rolls up to DONE — open the epic PR, or hold it back by merging into `feat/<plan-slug>`, which escalates the level on the spot and writes it back. The same gate one level up offers the feature PR. Staleness against the default branch is folded into that question rather than asked separately, and declining is never a dead end.
- **ship**: `--promote [--epic NN]` runs the gate on demand; `--integration <level>` sets an epic's level without going through `build`.
- **track**: renders a branch-topology tree — what sits where, what is unpushed or unmerged, and branches orphaned by a rename — shown only when some epic is non-`story`, so it stays quiet on projects that don't use the feature.

### Changed
- **build**: Phase 3.5 cuts the story branch from the resolved parent instead of the current branch, and asks the integration level as a **third field in the call it already makes** — once per epic, zero extra round-trips, never asked again.

### Fixed
- **build**: PARALLEL MODE froze `$TARGET` as whatever branch happened to be checked out, so a fan-out started from `main` merged every worktree branch straight into `main` with no gate. `$TARGET` is now resolved from the epic's integration level.

### Compatibility
No migration and no layout bump. An absent `integration:` key means `story`, which is byte-identical to previous behaviour on every existing project; the only visible change is one extra field in build's 3.5 question, once per epic.

## [5.0.4] — 2026-07-29

### Changed
- **build**: `SKILL.md` trimmed 578 → 529 lines (33.2KB → 30.9KB) by relocating *conditionally-read* content only — the Phase 1.2 touched-files `awk` moved to `references/examples.md`, and the P1–P9 step map to `references/parallel-mode.md`, which PARALLEL MODE already reads. Sub-phases 8.2–8.4 collapse into one heading that keeps all three numbers addressable; no sub-phase was renumbered, since `output-blocks.md`, `story-template.md`, `tdd-walkthrough.md`, `completion.md` and `bug-fix-mode.md` cite them by number. Behavior is unchanged — this is the per-run context cost of every build, inline or parallel.

## [5.0.3] — 2026-07-29

### Changed
- **track / guide / explain**: the three read-only skills declare `context: fork` with `background: false` — their index reads and state probes run in a forked context instead of the caller's, while output still returns inline rather than as a background task notification.
- **track**: new rule requiring the rendered dashboard be returned verbatim — forking adds a relay step that would otherwise summarize the template away.
- **build / design / fix / ship / spec / team** and **explain / guide / track**: the inline Tier-1 version-gate check had drifted into seven distinct phrasings across the hard-blocking skills and three across the read-only ones; all ten now use one canonical wording per tier. Tier 1 remains inline by design (`version-gate.md` documents the one-read fast path) — this removes the drift, not the stanza. `ship`'s no-`tasks/` standalone-commit exception and `design`'s orchestrator-only note are preserved.
- **build / ship**: ROUTING CHECK gained the "this skill does X" framing sentence the other five already had; **plan / team** gained the missing `Next step after this skill` line.

### Fixed
- **fix**: the version gate was restated in full in both Phase 0 and HARD GATES — the HARD GATES entry is now the same one-line pointer `plan` uses, ending the in-file duplication.

## [5.0.2] — 2026-07-29

### Fixed
- **no-ai-references**: the rule declared itself binding on `ship`, `build` and `fix`, but only `ship` linked it — `build` (DELEGATED MODE commits + RULES) and `fix` (RULES) now cite it, so an "absolute, non-overridable" rule is reachable from every skill it governs.
- **ck-index.sh**: feature rows are split by field position instead of `IFS=$'\t'`, which collapsed runs — an epic folder with an empty slug (`03_`) no longer shifts the Plan/Status/Stories/Docs values one column left.
- **session-start.sh**: a project whose indexes carry no story rows stays silent instead of injecting a vacuous `0 TODO, 0 IN PROGRESS, 0 DONE` line into every session.
- **migrate**: added the missing `argument-hint`.
- **guide**: `references/commands.md` dropped its stale `(v4)` title (the layout constant is not the plugin version).

### Changed
- **reuse-first**: scope statement now matches its real linkers (`design`, `plan`, `team`, `spec`) and notes that `build`/`fix` encode the ethos inline.
- **README**: the layout tree documents `references/`, `hooks/`, `settings.json` and `CHANGELOG.md`, which it previously omitted entirely.

## [5.0.1] — 2026-07-29

### Fixed
- **skill-detection**: `expert-qa-project` joins the always-required set — it carries no `paths`/`keywords`, so nothing could ever load it despite `team` always generating it and `qa-validation.md` mandating its read. `build` Phase 2 and `fix` Phase 3.1 restate the corrected set.
- **qa-validator**: the agent gains `Write, Edit` — `fix` Phase 4 requires it to author the minimal failing reproduction test, which its read-only tool list forbade (forcing heredoc writes that bypassed the format hook).
- **ck-index.sh**: malformed stories (missing frontmatter fence, unterminated frontmatter, missing `id`, CRLF endings) now emit a stderr warning instead of vanishing silently from both indexes; `|` in a title or epic description no longer corrupts the generated tables; an invalid plan argument errors (exit 1) instead of writing a header-only index; a run from a subdirectory falls back to the git repo root instead of silently no-oping.
- **ck-index.sh**: the `FEATURE_INDEX` `Docs` cell honours EPIC.md `slug:` frontmatter (falling back to the folder slug), so epics can route to the feature doc that owns them — previously the cell showed `—` whenever the epic folder name differed from the feature dir (21/26 epics in one real project).
- **spec**: removed two stray tool-call artifact lines (`</content></invoke>`) at the end of SKILL.md.
- **qa-validation**: corrected the phase map (`fix` has no Phase 7; its diagnosis is Phase 4) and the escalation-template pointers (`output-blocks.md`, not `examples.md`).
- **subagent-fanout**: `story-implementer`'s documented return schema now includes `branch` — the field the merge actually needs.
- **version-gate**: `to-issues` is a `ship` flag, not a skill; the stamp template no longer hardcodes `ck-code: 4.0.0`; prose clarifies the layout constant is independent of the plugin version.
- **story-implementer**: dropped a justification citing the non-existent `DesignSync` tool.
- **format.sh**: rustfmt runs with an `--edition 2024/2021` fallback (bare rustfmt assumes 2015 and silently no-ops on modern crates); prettier opt-in is monorepo-aware (probes from the file's directory up to the repo root); files outside the project are never formatted; the hook matcher also covers `MultiEdit`/`NotebookEdit`.

### Changed
- **story-implementer**: default model is `sonnet` — `opus` was the silent fallback for every wave member whenever a dispatch omitted `model:`; the orchestrator still escalates per story on a real high-reasoning signal. (Dispatching via native `isolation: "worktree"` is the deliberate 5.0 design and supersedes the 3.3.7 manual-worktree fix — the P1 clean-`$TARGET` freeze guarantees the harness cuts each worktree from the right base.)
- **build / ship**: story completion is flipped and regenerated exactly once — `ship` 6.1 skips when `build` 8.6 already set `status: done`, ending the duplicate flip and double index regeneration; the dead 1.5 issue hand-off is dropped (`ship` re-reads frontmatter).
- **build**: PARALLEL MODE is bound to the shared `subagent-fanout.md` contract and announces its dispatch (`Fan-out: N stories → dispatching N agents.`); P8 cleanup deletes merged story branches (`git branch -d`) so they stop accumulating.
- **team**: generated guides are capped at 150 lines (experts 120), one guide owns one surface (no overlapping siblings), and no generated skill may declare itself always-on beyond `expert-qa`/`expert-qa-project`/`expert-analyst`/`guide-conventions` — real projects were carrying 50–90k tokens of generated skills per session. Phase 0.5's derivation is reused in Phase 2; the anchor-role catalog moved to `expert-templates.md`.
- **design**: feature docs get a size budget (≤ 250 lines; `_shared.md` ≤ 150); Phase 0 no longer restates the version gate's Tier-2 detection; conditional-content rules moved into `architecture-templates.md`.
- **fix**: the 2.5.1 relevance score is a defined weighted sum (file overlap 0.5, criterion 0.3, epic 0.2) instead of unscaled thresholds; the 4.1.5 hypothesis fan-out is anchored in HARD GATES.
- **plan / team / design / spec / track**: independent context reads are issued as single parallel tool-call messages instead of sequential rounds.
- **plan**: the epic template documents setting `slug:` to the owning feature-doc dir (several epics may share one feature doc) and bans `|` in table-bound fields.
- **data-model**: EPIC.md frontmatter is now documented (`epic`/`slug`/`title`/`description`/`issue`), including the `slug:` Docs-routing contract.
- **explain / migrate / ship / plan / track / guide**: token diet — default-valued frontmatter, dead effort branches, format skeletons, a duplicated Ready-rule restatement, and the retired-skill list gained `parallel-build`.
- **native-commands**: `/fast` guidance is no longer pinned to Opus 4.8.

## [5.0.0] — 2026-07-29

### Removed
- **parallel-build**: the `/ck-code:parallel-build` command no longer exists. Every one of its
  capabilities — multi-story worktree dispatch, dependency-ordered epic waves, conflict
  analysis, per-branch QA, merge orchestration — now lives inside `/ck-code:build`. **Migration:**
  `parallel-build 02-05 03-01` → `build 02-05 03-01`; `parallel-build --epic 02` → `build --epic 02`.

### Changed
- **build**: accepts a story path (inline, unchanged), two or more story IDs, or `--epic NN`.
  One story in scope still runs Phases 1–8 inline; two or more enter the new `PARALLEL MODE`
  (P1–P9), so the two skills no longer hand off to each other mid-run. The duplicated version
  gate, feature gate, index read, `files:` conflict map, whole-epic detection, and team gate
  collapse to one implementation.
- **build**: new `DELEGATED MODE`, active when a dispatch prompt begins `MODE: delegated`. A
  worktree agent now has an explicit per-phase contract — no branch question, no `ck-index.sh`,
  no manual-test gate, no ship — instead of that contract living only in the dispatching agent's
  prompt. This closes a real hazard: a dispatched `build` could previously run the generator
  inside its worktree.
- **build references**: `agent-prompts.md`, `wave-mode.md`, and `conflict-format.md` moved from
  `skills/parallel-build/references/` to `skills/build/references/`; new `parallel-mode.md`
  carries the full P1–P9 orchestration detail, read only when two or more stories are in scope;
  `parallel-switch.md` removed (its epic-wave offer is now build Phase 1.4 inline).
- **agents**: `story-implementer`, `conflict-analyzer`, and `qa-validator` now describe
  themselves as `/ck-code:build` PARALLEL MODE workers.

## [4.2.0] — 2026-07-27

### Added
- **migrate**: converts a **ck-code-lite** project to the v4 layout. A new PHASE L turns the
  flat `tasks/PLAN.md` into epics and stories — proposing a grouping (inferred from task
  titles and `files:` paths) that you confirm before anything is written — and splits
  `docs/ARCHITECTURE.md` into `docs/architecture/`. Statuses, acceptance criteria and ticked
  checkboxes carry over, so finished work stays finished; `blocked` becomes `todo` (v4 has no
  such status) and every re-triaged task is listed in the report along with the full
  `T-NN → EE-SS` ID map. Feature docs are written as stubs — `/ck-code:design` fills them.
  The lite artifacts are marked superseded, never deleted, and the whole conversion lands in
  one revertable commit. New mapping reference: `skills/migrate/references/lite-migration.md`.

### Fixed
- **version-gate**: a ck-code-lite project tripped none of the pre-v4 markers, so the gate
  stamped it `layout: v4` and every skill then planned straight past a `tasks/PLAN.md` it had
  never read. A `LITE` marker now blocks and routes it to `/ck-code:migrate`, which renames
  `PLAN.md` on its way out so the marker cannot re-fire.

## [4.1.2] — 2026-07-27

### Fixed
- **subagent-fanout / plan / team / design / migrate / fix**: the declared fan-outs almost
  never ran. Each was written as a suffixed sub-step (`plan` 5.4b, `team` 3.1a, `design`
  3.8a) placed *after* the inline "write each one" instruction — read top to bottom,
  everything was already written by the time the fan-out was reached, so it applied to zero
  remaining units. Three further causes compounded it: hedged framing (`plan` 2.5 was
  literally titled "(Optional)"), thresholds of 4–8 units that sat just above the common
  case, and no HARD GATE naming the fan-out, unlike `build`'s `qa-validator` delegation
  which is gated and does fire reliably. Every site is now **decision-first** — count the
  units, announce the branch, then produce — with the threshold lowered to **3** and the
  fan-out named in each skill's HARD GATES / RULES. `subagent-fanout.md` carries the rule
  as a shared contract, plus a mandatory announcement in both directions so a
  below-threshold run is visibly sequential rather than indistinguishable from a forgotten
  one.

### Changed
- **team**: experts and guides now share a single dispatch decision at Phase 3.1. Phase 3b
  (guide generation) previously had no fan-out at all, and on a `--standard` run guides
  usually outnumber experts — so the largest write batch in the skill was always sequential.
  Phase 3 is now 3.0 merge-rule resolution → 3.1 dispatch decision → 3.2/3.3 per-file
  content contracts, which also removes the duplicated write instructions.

## [4.1.1] — 2026-07-27

### Changed
- **team**: house conventions are now settled inside a normal run instead of requiring a
  second command. The Phase 2.4 plan prompt asks a second question — **Capture now / Skip**
  when `guides/conventions/SKILL.md` is absent, **Keep as-is / Refresh & merge** when it
  already exists — and a new Phase 2.5 runs PHASE C before any skill file is written, so
  every prompt is front-loaded and generation runs unattended. The inline path reuses the
  Phase 1.3 codebase scan rather than re-scanning, which is the duplicated work this
  removes. `--conventions` still works as a standalone re-capture; `--check` reports the
  conventions row without prompting.

### Added
- **team**: an opt-in `--workflow` flag that runs the two largest fan-outs — Phase 1.6a
  per-technology research and Phase 3.1a per-skill generation — as scripted `Workflow` runs
  instead of a one-message `Agent` dispatch. This buys three things the `Agent` path cannot
  give: schemas enforced at the tool layer instead of hoped for in prose, a scripted
  retry-until-dry loop over units that came back empty, and `resumeFromRunId` so a run that
  dies at skill 7 of 12 replays the cached prefix instead of re-paying it. Scripts live as
  reviewable markdown at `skills/team/references/{research,generate}.workflow.md`.
- **references/dynamic-workflows.md**: the shared contract for this, sibling to
  `subagent-fanout.md`. `Workflow` is positioned strictly as an execution *backend* for a
  fan-out `subagent-fanout.md` already sanctions — never a new fan-out, since a single message
  of `Agent` calls is already concurrent. Covers the three-part opt-in gate (tool present +
  explicit user signal + a threshold above the skill's inline one), the hint-line-not-a-prompt
  rule that makes a silent 15-agent fan-out impossible, the mandatory inline fallback, the
  script sandbox rules, and two verified environment facts: `$CLAUDE_PLUGIN_ROOT` is **empty**
  inside a workflow subagent, and `WebSearch`/`mcp__*` tools are deferred there and must be
  loaded with `ToolSearch` before use.

### Changed
- **team**: Phase 4.1's `ls` is now explicitly the proof of what was written. A resumed
  workflow replays cached results *without* re-writing, so a returned manifest can claim a
  file that no longer exists on disk — measured, not assumed.

## [4.0.3] — 2026-07-27

### Added
- **build**: a size-driven effort route (Phase 1.7). A `size: S` story (and Bug-Fix Mode,
  whose scope is already the recorded Fix Plan) takes the LEAN route — a 2–4 line SOLID note
  instead of the full template, a 3-task chain instead of 6, and a targeted SOLID spot-check
  instead of the full compliance review. `size: M` keeps the full ceremony. The route scales
  ceremony only: the version gate, skill detection, RED-before-GREEN, the `## Unplanned
  Changes` log, QA delegation with its cap, and the manual-test gate are identical on both
  routes, and a LEAN story that outgrows its size escalates to FULL. This is the dynamic
  half of effort control — `build` intentionally declares no `effort:` frontmatter so your
  `/effort` and `/fast` toggles still apply on top.

### Changed
- **ship / parallel-build / fix**: added the missing `effort:` frontmatter — `ship` and
  `parallel-build` run at `medium` (mechanical git/`gh` work and pure orchestration) and
  `fix` at `high` (root-cause diagnosis). Previously all three inherited the session
  effort, so a commit-message write could run at `xhigh`. `build` deliberately keeps no
  `effort:` so the user's `/effort` and `/fast` toggles still scale it per story size.
- **ship**: the file-set and commit-message confirmations are now one batched
  `AskUserQuestion` call instead of two sequential prompts, and the PR base branch is read
  from `gh repo view --json defaultBranchRef` instead of being asked for. A happy-path
  ship costs 2 user round-trips instead of 4.
- **build**: the manual-test gate (8.5) and the ship choice (8.7) are asked in one batched
  call — the ship answer is already known at 8.5, so asking it separately cost a needless
  round-trip on every story.
- **build**: the RED/GREEN/REFACTOR phase reports are one line each instead of three
  heading blocks; a full block is now reserved for off-nominal results (a test passing
  during RED, a refactor breaking green).
- **build**: Phase 2 no longer restates the `skill-detection.md` team gate it already
  reads — it delegates to that procedure and keeps only the two build-specific bindings.
- **story-implementer**: sets `model: opus` explicitly with a stated rationale, satisfying
  `subagent-fanout.md`'s "never omit `model:`" rule; the tier is unchanged from the
  previous implicit inheritance, so there is no quality change.

### Fixed
- **scripts/ck-index.sh**: `emit_plan`'s awk pass over every story file ran twice per plan
  (once for `STORIES_INDEX.md`, once for the `FEATURE_INDEX.md` rollup). Both consumers now
  share one memoized pass, halving the per-plan story scan. Output is byte-identical.
- **references/skill-detection.md**: the legacy anchor-mapping tables moved to
  `skill-detection-fallbacks.md`, read only when a project has an expert or guide whose
  frontmatter declares no `paths:`/`keywords:`. Trims ~1.3 KB from every `build` and `fix`
  Phase 2 on current projects.

## [4.0.2] — 2026-07-17

### Fixed
- **story-implementer**: the agent now inherits the full tool set instead of a
  read-only-style `tools:` allowlist, so a story that needs `DesignSync` or any other
  unlisted tool can actually be built rather than forcing `parallel-build` to fall back
  to a generic agent; the worktree and push boundaries stay enforced by its Constraints.

## [4.0.1] — 2026-07-17

### Changed
- **build / parallel-build**: a project with no expert or guide skills now warns that
  `/ck-code:team` has not run and asks `RUN TEAM FIRST / CONTINUE WITHOUT SKILLS` instead
  of silently building generic, un-tailored code; `parallel-build` gates once before
  dispatch because its sub-agents cannot prompt.

## [4.0.0] — 2026-07-15

Major release. **One writable source of truth for story state — the story-file YAML
frontmatter — with every index regenerated from it.** This removes the drift the v3
data model created (status stored in the story file *and* `STORIES_INDEX.md` *and*
`FEATURE_INDEX.md` *and* `EPIC.md`), and the machinery that existed only to repair or
work around that drift. 18 skills consolidate to 12.

### Migrating from v3

Run `/ck-code:migrate` once per project — it is a one-shot, idempotent, safe converter
(refuses a dirty tree; lands all conversions in a single revertable commit). Every
change-producing skill's version gate now keys on `layout: v4` and **blocks** a pre-v4
project until you migrate; the `SessionStart` hook also surfaces a migrate notice.
Pre-v3 projects are handled too (the converter chains the older layout conversions).

### Added
- **data model** (`references/data-model.md`): story frontmatter (`id, title, epic,
  status, size, blocked_by, files, issue, prior_status`) is the single source of truth;
  `STORIES_INDEX.md` / `FEATURE_INDEX.md` are generated read-only views.
- **`scripts/ck-index.sh`**: regenerates both indexes from frontmatter (bash 3.2-safe,
  awk rollup). Skills run it after any frontmatter change — views cannot drift.
- **migrate**: the v3(and older)→v4 converter (replaces `doc-optimizer upgrade`).
- **guide**: one arg-aware router replacing `start` + `advise` + `help` (no arg → next
  step from state; free text → best-fit skill; `--command` → syntax).

### Changed
- **build / fix / parallel-build / plan / ship / design**: mutate story frontmatter and
  regenerate views instead of cell-editing indexes. `parallel-build` rebuilt on native
  worktree isolation + `SendMessage` resume + structured-output returns (1639→542 lines).
- **plan** absorbs `quick-story` as `--quick`; **team** absorbs `convention` (marker-based
  non-destructive regeneration); **design** absorbs `doc-optimizer` optimize/sync;
  **ship** absorbs `to-issues` as `--to-issues` and links issues by frontmatter `issue:`
  number (not title-substring); **pre-spec** → **spec**.
- **team**: `expert-templates.md` refactored 988→227 lines (one base template + per-role
  deltas); tier semantics stated once.
- All YES/NO/ADJUST gates now use `AskUserQuestion`; `DESIGN_LEDGER.md` replaced by a
  `design:` frontmatter flag; dated journal/delta docs no longer written (git is history).
- **hooks**: `session-start.sh` gains a pre-v4 migrate notice, jq-free JSON escaping, and
  multi-plan aggregation; `format.sh` runs prettier only when a project config is present.

### Removed
- **BREAKING**: the v3 layout (prose `Status:` headers, hand-maintained `Schema: v1/v2`
  indexes, `EPIC.md` story tables, `DESIGN_LEDGER.md`, `L`/`XL` sizes). v4 reads only the
  v4 layout; run `/ck-code:migrate` to convert.
- Skills `sync`, `quick-story`, `convention`, `doc-optimizer`, `to-issues`, `pre-spec`,
  `start`, `advise`, `help` (folded into the skills above or deleted). `sync` is gone
  entirely — generated views cannot drift, so there is nothing to reconcile.

## [3.5.0] — 2026-07-15

Reshapes `fix` from an end-to-end fixer into a **bug triage + routing** orchestrator that records the fix into the backlog for `build` to implement.

### Added
- **fix**: diagnoses a bug, writes a failing reproduction test + Fix Plan into the story, and flips it to a new `BUG` status (story file + `STORIES_INDEX.md` + `FEATURE_INDEX.md`). An Auto-Build Eligibility Gate (verdict A + single confirmed cause + ≤3 files + LOW risk) auto-runs `/ck-code:build`; anything complex (multi-story, high-risk, uncertain) is recorded and handed off to a manual `build`/`parallel-build`.
- **build**: **Bug-Fix Mode** (`references/bug-fix-mode.md`) — a `BUG`-status story implements only its recorded Fix Plan, takes the `fix`-written reproduction test RED→GREEN, fills the Bug Report Resolution, and restores the story's `Prior status`.
- **BUG status**: added to `stories-index.md`, `feature-index.md` (counts as not-done; rolls the feature to `IN PROGRESS`), and surfaced as actionable work by `track`, `sync`, and `parallel-build`.

### Changed
- **fix**: missing functionality (verdict D) now scaffolds real `TODO` stories through `/ck-code:quick-story` instead of writing inline stubs; verdict C still defers to `/ck-code:design`.
- **fix**: no longer writes the source fix, runs QA, or ships — those move to `build` (Bug-Fix Mode). Bug Report sub-status simplified to `DIAGNOSED` → `FIXED`.
- **workflow-map / README / help**: updated hand-offs, state conventions (`DONE → BUG → DONE`), and skill descriptions for the new flow.

## [3.4.0] — 2026-07-10

LTS release of the v3 line — stabilization and optimization only, preparing the ground for v4. No logic, workflow, command, or template-field changes.

### Changed
- **all skills**: token-efficiency pass across every skill, agent, and shared reference — deduplicated instructions between SKILL.md files and their references (each rule now has one authoritative copy plus pointers), compressed verbose prose, and removed decorative separators (net −154 lines).

### Fixed
- **build**: stale phase numbers in `story-template.md` and the NEXT section (renumbered to match the current Phase 1/8 layout: manual-test gate is 8.5, parent-epic update is 8.7, status transitions are 1.6).
- **fix**: `qa-dialogue.md` verdict C recommended `/ck-code:plan` for missing functionality, contradicting the governing flow (2.5.3) which routes to `/ck-code:design`.
- **plan**: mangled example paths in the Stories Index template (`01*<slug>` → `01_<slug>`).
- **pre-spec**: stale Q&A phase references in `templates.md` (Phase 3 → Phase 2).
- **parallel-build**: `examples.md` showed `git worktree remove -f -f`, contradicting SKILL.md and pipeline.md which use a single `-f`.
- **convention**: broken code-fence placement in `conventions-guide-template.md` left half the template sections outside the fenced block.
- **team**: two sentences in SKILL.md severed mid-way by stray bullets (INPUT `--basic` scope; Phase 1.2 read rule) rejoined.

## [3.3.7] — 2026-07-10

### Fixed
- **parallel-build**: dispatched agents with `isolation: none` and `cwd:`, neither of which exists in the Agent tool schema — QA agents silently ran in the main checkout and could return `PASS` for code the story never wrote, greenlighting an unbuilt branch for merge.
- **parallel-build**: the orchestrator now creates each worktree itself, pinned to `$TARGET_SHA` behind a branch-name collision guard, instead of delegating to `isolation: worktree` (which cut from a harness-chosen base where agents could not find their story file).
- **parallel-build**: Phase 3.5b is now an assertion on the pinned base rather than a rebase, so a drifted branch is surfaced as `🚫 BLOCKED` instead of being silently rewritten.
- **story-implementer**: step 0 now `cd`s into the assigned worktree before proving its location, and forbids `checkout -b` / `rebase` / `reset`.

## [3.3.6] — 2026-07-10

### Changed
- **parallel-build**: a single story no longer builds inline in the orchestrator — it dispatches one worktree agent (N=1), skipping only cross-branch conflict analysis, so the long-lived main context never absorbs a build transcript. Terminal waves lose their inline exception too.
- **parallel-build**: post-merge QA is delegated to a `qa-validator` agent instead of running its test suite inline on the merged target.
- **parallel-build**: bounded-output discipline throughout — Phase 1.4 extracts file paths instead of whole tables, Phase 3.5 uses `--numstat` instead of diff bodies, Phase 4's dry-run keeps only `CONFLICT` lines, and Phase 6.5.1 reads only the acceptance-criteria section.

### Added
- **parallel-build**: `references/context-budget.md` — the orchestrator's inline-vs-delegate contract, with the safe-inline and forbidden-inline command lists.
- **qa-validator**: documented its `parallel-build` per-story and post-merge QA modes, including the compact `QA: PASS` / `QA: FAIL` verdict contract.

## [3.3.5] — 2026-07-10

### Changed

- **parallel-build**: manual testing moved from the pre-merge per-worktree gate (old Phase 5.5) to a post-merge Phase 6.5 on the target branch, because an agent worktree has no runnable environment; bug fixes now commit to `$TARGET`, wave mode gates once per wave right after each wave merge, and merge-eligibility depends on automated QA alone.

## [3.3.4] — 2026-07-09

### Added

- **plan**: Phase 4.4b parallel story-file generation — when a confirmed plan has ≥8 stories, story files are written by one Sonnet artifact agent each (per `subagent-fanout.md`), while overview, epics, indexes, ledger, and roadmap stay orchestrator-owned. Smaller plans keep writing inline.
- **team**: Phase 1.6a parallel research — when ≥4 technologies need research, each gets its own read-only Haiku investigator (context7 + WebSearch) returning a structured brief; the orchestrator merges briefs into the Best Practices Knowledge block, keeping verbose doc output out of its context. Fewer technologies research inline.

## [3.3.3] — 2026-07-09

### Changed

- **version gate**: made lazy. Each skill now inlines the Tier-1 stamp check (`tasks/VERSION.md` reads `layout: v3` → proceed), and `references/version-gate.md` is loaded **only** when the stamp is missing or stale. A migrated project pays ~55 tokens instead of ~1,500 on every `design`/`plan`/`build`/`fix`/`ship`/`parallel-build` run; pre-v3 projects are still detected and routed to `/ck-code:doc-optimizer upgrade`. No user-visible behavior change.

## [3.3.2] — 2026-07-09

### Added

- **subagent-fanout**: model tiers on the fan-out contract — investigation (read-only) units run on `haiku`, artifact (templated write) units on `sonnet`, with escalation stated explicitly; every fan-out skill inherits this instead of letting subagents run on the orchestrator's model.

### Changed

- **all skills**: each rule is now stated once in its phase; `RULES` blocks are bare absolutes rather than a second copy of the phase bodies — about 7.2k tokens off always-loaded skill bodies.
- **track**, **to-issues**: inline dashboards and issue-body heredocs moved to `references/`, so only the invoked command's template loads.
- **help**: rewritten as a command table plus a pointer to the workflow map.
- **conflict-analyzer**: pinned to `sonnet`; dry-run merges and hunk classification are mechanical.
- **fix**, **doc-optimizer**, **team**: model pins at each dispatch site; **to-issues** set to `effort: low`.

### Fixed

- **design**: handed off to `plan`, skipping `team`, contradicting the workflow map and `start`'s own gate; **plan** now names `team` as a prerequisite.
- **parallel-build**: `examples.md` demonstrated globbing story files — the anti-pattern Phase 1.1 forbids — and carried stale option numbers; QA commands are now detected per component manifest instead of a hardcoded epic-to-stack map.
- **help**: documented retired pre-v3 layer docs and a fixed expert list, both contradicting the derived-skills design.
- **build**: malformed code fences broke the Files Touched block in `story-template.md`.
- **quick-story**: repo-root-relative reference links that did not resolve from the skill directory.

## [3.3.1] — 2026-07-02

### Changed
- **plan**: every plan run now ends with a mandatory final Integration & E2E epic (Phase 2.4) that proves the whole feature/project works end-to-end through real entry points, `Blocked by` all prior epics — its stories exercise real user journeys and stay sized to one dispatch (split by journey when needed).

## [3.3.0] — 2026-07-02

### Added
- **reuse-first**: new shared constraint `references/reuse-first.md` (read context first, reuse before rebuilding, simplest viable approach, don't re-analyze what's already clear) — mirrors the `no-ai-references.md` pattern and extends the anti-overthinking discipline that already lived in `build`/`fix` up into the authoring skills.

### Changed
- **design / plan / team / pre-spec**: each now cites `reuse-first.md` and carries one surgical guard at its overthinking hotspot — `design` treats spec/doc-answered dimensions as CLEAR (no manufactured gaps); `plan` restricts ultrathink to genuine ambiguities and reuses settled architecture; `team` scopes the mandatory research to current/version-specific/project-relevant practices (no padded fundamentals); `pre-spec` lists only genuinely relevant forgotten items instead of padding to a 5-12 count.

## [3.2.0] — 2026-06-30

### Added
- **advise**: new plain-language entry-point skill. The user describes a task in their own words (`/ck-code:advise "fix the login crash"`) and the skill recommends the best-fit ck-code skill, names any missing prerequisite, and prints the exact command — read-only, never launches. Routes by *intent*, complementing `start` (routes by project *state*) and `help` (static reference). Wired into `references/workflow-map.md`, `help`, and `start`.

## [3.1.15] — 2026-06-30

### Added
- **all skills**: a `## ROUTING CHECK` block at the top of every action skill (pre-spec, design, team, plan, to-issues, build, parallel-build, fix, quick-story, ship, sync, convention, doc-optimizer) that detects a wrong-tool invocation and redirects to the correct skill (e.g. `quick-story` → `fix` for a bug, `build` → `parallel-build` for many independent stories). A single "Misuse redirects — am I the right skill?" matrix in `references/workflow-map.md` is the source of truth; `start` and `help` now surface it too.

## [3.1.14] — 2026-06-11

### Changed
- **parallel-build**: cut launch-time context use in the same way as `build`. Phase 1.4 no longer full-`Read`s every ready story body to recommend the parallel-safe set — it extracts only each ready story's `Files to Create/Modify` table via a batched `awk` call, keeping every story's acceptance criteria and technical notes out of the long-lived orchestrator context.

## [3.1.13] — 2026-06-11

### Changed
- **build**: cut launch-time context use during interactive story selection. Phase 1.2 no longer full-`Read`s every ready story body to detect the parallel-safe set — it extracts only each ready story's `Files to Create/Modify` table via a batched `awk` call, leaving the single selected story (Phase 1.3) as the only full story read. Phase 2 now matches experts/guides against that known touched-files set, preferring narrow `paths` matches over broad `keywords` matches so unused skill bodies stay out of the resident session.

## [3.1.12] — 2026-06-11

### Changed
- **design**: trimmed the generated architecture-doc templates so emitted `docs/architecture/*` files are leaner — slimmed `dev-guide.md` and `configuration.md` scaffolds, dropped the inline folder-structure example tree, and condensed README/feature-doc prose. Section headings, routing tables, `_shared` anchors, and the DESIGN_LEDGER schema are unchanged.
- **plan**: condensed the story Implementation Tasks template, replacing verbose inline examples with a compact placeholder.
- **team**: removed the Build & Tooling and Dependencies sections from the generated language-guide template (covered by `tech-stack.md`/`dev-guide.md` — one rule, one doc) and condensed the QA Test Strategy and analyst Report Format scaffolds in the expert templates.

## [3.1.11] — 2026-06-09

### Changed
- **fix**: Phase 7 QA now always delegates the suite/build/lint to the Haiku `qa-validator` agent (inline only as a fallback), and Phase 4 reproduction delegation was upgraded to the same token-efficiency mandate — heavy output stays off the main fix session, matching the `build` Phase 7 pattern.

## [3.1.10] — 2026-06-09

### Changed
- **qa-validator**: pinned the agent to the `fast` (Haiku) tier so every QA pass runs on the cheapest model in its own context, keeping verbose build/test/lint output off the expensive orchestrator session.
- **build**: Phase 7 now always delegates QA to the Haiku `qa-validator` agent (inline only as a fallback) for token efficiency.
- **parallel-build**: Phase 5 now dispatches one Haiku `qa-validator` agent per story in a single parallel batch instead of running `cargo test`/`pnpm`/`cmake` inline in the orchestrator — heavy output stays out of the long-lived session and QA runs in parallel.

## [3.1.9] — 2026-06-09

### Fixed

- **parallel-build**: Guarantee each worktree converges to a verified-complete state, fixing four failure modes seen in production parallel runs. (1) Base divergence — freeze the merge target once (`$TARGET`/`$TARGET_SHA`, never hardcoded `main`) and normalize every story branch onto it on return (`rebase --onto`), so a worktree cut from a divergent base is corrected automatically instead of by hand ("stray commit" archaeology). (2) Silent no-op resume (`0 tool uses · Done`) — continue-in-place is now an auto-continue loop gated on an objective COMPLETE check (all criteria `[x]` + clean tree + QA green), with a work-proof guard that flags a zero-progress round as STUCK and never merges it. (3) Unreliable completion signal — agents end with a parseable `STATUS`/`COMMITS`/`REMAINING` block and self-verify they are in the assigned worktree before working. (4) Lost work — dirty worktrees are WIP-committed before resume/cleanup, and per-phase commits keep an early stop recoverable.

## [3.1.8] — 2026-06-09

### Fixed

- **parallel-build / build**: Parallel sub-agents no longer edit the shared `STORIES_INDEX.md`, `FEATURE_INDEX.md`, or parent `EPIC.md` inside their worktrees — concurrent edits to those files were the cause of merge conflicts on the target branch. `build` now auto-detects its parallel-build worktree and defers all shared-index writes (updating only the per-story file); `parallel-build` reconciles the three indexes once on the target branch after each merge (and per wave, before re-resolving the next wave) as the sole writer, keeping parallel merges conflict-free.

## [3.1.7] — 2026-06-04

### Added

- **subagent-fanout**: New shared dispatch contract (`references/subagent-fanout.md`) plus gated parallel subagent fan-out in five skills — `team` (parallel skill generation, ≥4 skills), `design` (per-feature architecture docs, New-Project ≥4 features), `plan` (read-only domain analysis, ≥4 components), `doc-optimizer` (read-only per-doc measure, ≥8 docs), and `fix` (read-only hypothesis probes, verdict B/D). Subagents never write shared files, prompt the user, or re-run the version gate; the orchestrator owns all interaction, merging, and shared writes, and fan-out is gated so small inputs stay sequential.

## [3.1.6] — 2026-06-04

### Fixed

- **parallel-build**: Single-story _waves_ now dispatch a one-agent worktree run (Phase 3, N=1) instead of short-circuiting to inline `/ck-code:build`. Inline build inside a wave bloated the long-lived orchestrator context across later waves and could land work on a `story/…` branch off the wave target; dispatch keeps the orchestrator lean and on-target. The single-story _batch_ short-circuit (Phase 2.5) is unchanged, and a terminal single-story wave may still inline.

## [3.1.5] — 2026-06-04

### Changed

- **skills**: Deduplicated the version-gate paragraph and its intra-file RULES restatement into a single terse, fast-path-preserving line across the 9 change-producing skills, leaving `references/version-gate.md` as the lone source for the gate logic.
- **design, plan**: Standardized the context7 MCP-vs-CLI phrasing to one terse form.
- **build**: Trimmed the Phase 7 QA checklist that duplicated `qa-validation.md`, and added a skip-fast guard that bypasses the 238-line `skill-detection.md` when a project has no generated skills — both cut per-invocation tokens with no behavior change.

## [3.1.4] — 2026-06-04

### Changed

- **build**: the implementation plan stays in the session (presented at Phase 3.6, tracked on Claude Tasks) and is no longer written into the story file.

## [3.1.3] — 2026-06-04

### Fixed

- **plan**: size every story to a single agent dispatch — removed the Coarse/Balanced/Fine granularity size-adjustment and the L/XL stories it produced, so `parallel-build` sub-agents no longer overflow their tool-call/token budget and stall mid-build (the `◐ incomplete` outcome). Larger work is split at a natural seam and connected with `Blocked by`; the ~8-task rule is now the single-dispatch guardrail.

## [3.1.2] — 2026-06-03

### Fixed

- **fix**: verdict C (NEW-FEATURE) now defers to `/ck-code:design` instead of jumping straight to `/ck-code:plan`, so a fix that turns out to be a new feature enters the normal flow (design → team → plan) and gets architecture docs before story planning.

## [3.1.1] — 2026-06-03

### Changed

- **team**: rebalanced expert vs. guide derivation. Guides now cover **idiomatic libraries** (Tailwind, i18next, PostHog, Firebase/FCM, auth/blockchain SDKs, forms/validation), not just languages, frameworks, and protocols — closing the gap where high-idiom libraries were dropped as "small utilities". Added a **guide-over-expert** rule so single-library or cross-cutting concerns become guides under an existing expert instead of standalone experts (no more `expert-analytics`/`expert-i18n`/`expert-styling`/`expert-api`), curbing expert proliferation at `--max`.

## [3.1.0] — 2026-06-03

### Added

- **convention**: new skill that captures a project's own conventions (code structure, naming, coding style, architectural rules) into a `guide-conventions` skill every expert reads, and can create custom experts/guides or adjust generated ones — covering the house rules `team`'s research-driven generation cannot.
- **team**: depth flags `--basic` / `--standard` / `--max` (default `--standard`) controlling how many skills are generated; new detection-gated specialist experts (`security`, `database`, `performance`, `api`, `mobile`, `data`, `docs`) plus a generic `derived-expert` template for project-specific roles.

### Changed

- **team**: Phase 2 now _derives_ the expert/guide set intelligently from the project context and generates only what the project genuinely needs, instead of matching a fixed catalog. Generated experts/guides carry self-describing `paths`/`keywords` frontmatter.
- **skill-detection** (build/fix/parallel-build): expert/guide loading is now manifest-driven — matched by each skill's `paths`/`keywords` frontmatter so dynamically-named experts auto-load (anchor tables kept as fallback); `guide-conventions` always loads when present.

## [3.0.5] — 2026-06-02

### Added

- **plan**: granularity is now persisted in `ROADMAP.md` (`<!-- Granularity -->` marker) so Continue Mode reuses the prior level instead of re-asking, and Fine plans are handed off to `/ck-code:parallel-build` (NEXT step + Phase 1.5 note) to realize the parallel-build payoff of the finer split.

## [3.0.4] — 2026-06-02

### Added

- **plan**: user-selectable epic/story granularity. New Phase 1.5 recommends a level (Coarse / Balanced / Fine) from spec signals and lets the user confirm or override, instead of always producing fewer, larger stories. Effort (depth) and granularity (count) are now explicitly orthogonal axes.

## [3.0.3] — 2026-06-02

### Changed

- **build, fix**: removed feature-doc write-back (phases 8.6b / 8.3b) — only `design` writes to architecture docs; `build` and `fix` write to the story file only.

## [3.0.2] — 2026-06-01

### Fixed

- **plan, fix, ship, parallel-build**: corrected shared-reference links that pointed one directory level too high (`../../../references/` → `../../references/`) — the same bug fixed for `build` in 3.0.1, which had silently broken every "follow the full procedure in …" link and forced a runtime filesystem search.

## [3.0.1] — 2026-06-01

### Changed

- **build**: cut per-run token cost — added a read-once rule for multiply-cited references, split `examples.md` into a compact `output-blocks.md` (happy-path templates) plus conditional worked dialogues, moved Phase 8.6b detail into `completion.md`, and de-duplicated phase prose (SKILL.md 413 → 363 lines, examples.md 226 → 98).

### Fixed

- **build**: corrected 8 shared-reference links that pointed one directory level too high (`../../../references/` → `../../references/`), which had silently broken every "follow the full procedure in …" link.

## [3.0.0] — 2026-06-01

### Removed

- **BREAKING — pre-v3 layout support**: every skill now reads only the v3 architecture-doc layout. Dropped all backward-compat for the legacy flat `features/<slug>.md`, the retired layer docs (`components.md`, `api-contracts.md`, `database-schema.md`, `data-flow.md`), and the `v1` `FEATURE_INDEX` — across `build`, `fix`, `plan`, `pre-spec`, `team`, `design` (+ templates), and the `feature-index`, `skill-detection`, `qa-validation` references. Inline `v1 → v2` index upgrades are gone; that conversion now happens only in `doc-optimizer upgrade`.

### Added

- **version gate** (`references/version-gate.md`): a hard, blocking pre-flight check in every change-producing skill (`design`, `plan`, `pre-spec`, `quick-story`, `build`, `parallel-build`, `fix`, `sync`, `ship`, `to-issues`, `team`); read-only skills (`explain`, `help`, `start`, `track`) hint only. It keys on a new `tasks/VERSION.md` stamp (`layout: v3`) for a one-read fast path, falling back to a filesystem scan only when the stamp is missing/stale. On a pre-v3 project it blocks and offers `/ck-code:doc-optimizer upgrade`.
- **doc-optimizer `upgrade` mode**: one-shot, idempotent pre-v3 → v3 converter — chains `migrate` + `sync` + the `FEATURE_INDEX` `v1 → v2` rewrite, scaffolds `DESIGN_LEDGER.md`, and stamps `tasks/VERSION.md` as its final step.
- **`DESIGN_LEDGER.md`** (`docs/architecture/`): a design → plan bridge. `design` appends a `pending` row + a dated design record (`features/<slug>/YYYY-MM-DD_design_<short>.md`) per added/changed feature; `plan` reads the `pending` rows as its work-to-plan list and flips them to `planned` with a plan ref. Build status stays in `FEATURE_INDEX`.

### Changed

- **design**: writes per-feature design records and `DESIGN_LEDGER.md` rows (Phase 3.11); runs the version gate first.
- **plan**: reads `DESIGN_LEDGER.md` to find unplanned design work (Phase 1.1c) and flips planned rows to `planned` (Phase 4.5c); the `FEATURE_INDEX` is always schema v2 (the gate guarantees it).

## [2.3.0] — 2026-06-01

### Changed

- **design, doc-optimizer**: architecture feature docs move to a subfolder-per-feature layout — the canonical doc is now `docs/architecture/features/<slug>/index.md`, and each `build` increment or `fix` is journaled as a dated sibling `features/<slug>/YYYY-MM-DD_<id>_<short>.md`. `index.md` stays the routed source of truth; the dated docs are an append-only history and are not auto-read.
- **build, fix**: on a change that touches the documented surface, update `index.md` and also write the dated delta doc (change narrative); legacy flat docs are updated in place.
- **feature-index, skill-detection, qa-validation, plan, pre-spec, team**: route to `features/<slug>/index.md` while still reading the legacy flat `features/<slug>.md` as-is — no project breaks.

### Added

- **doc-optimizer** (`sync`): migrates legacy flat `features/<slug>.md` into `features/<slug>/index.md`, fixes relative links, and sweeps loose dated delta docs into their parent feature folder.

## [2.2.1] — 2026-06-01

### Added

- **to-issues**: granularity modes via `--mode feature|epics|stories` — publish one issue for the whole feature, one issue per epic, or the full epic+story hierarchy; falls back to an interactive prompt when the flag is omitted.

## [2.2.0] — 2026-06-01

### Added

- **doc-optimizer**: new skill to keep `docs/architecture/` cheap to read — `migrate` decomposes legacy layer docs into per-feature docs + `_shared.md`, `sync` scaffolds docs for features missing one, and `optimize` (default) prunes/dedupes and reports per-feature token counts.

### Changed

- **design**: architecture docs are now **feature-scoped** — one self-contained `docs/architecture/features/<slug>.md` per feature (its components, API, data, flows) plus a single `_shared.md` for cross-cutting infra. The `components.md`, `api-contracts.md`, `database-schema.md`, and `data-flow.md` layer docs are no longer generated.
- **feature-index**: schema v2 adds a `Docs` column routing each feature to its doc; v1 indexes are upgraded in place with a graceful fallback.
- **build, fix**: read only the story's feature doc (+ `folder-structure.md`, + `_shared.md` when cross-cutting) instead of every layer doc, and append a lightweight write-back delta to the feature doc on completion.
- **plan, team, pre-spec**: read the global docs + feature index/summaries rather than the full architecture, opening a single feature doc only when directly relevant.

## [2.1.0] — 2026-06-01

### Added

- **feature-index**: New top-level `tasks/FEATURE_INDEX.md` (one row per epic, with description and rolled-up status) that `build` and `parallel-build` read before any story index — when more than two features are unfinished the user picks which feature to build, scoping the run to that epic. `plan` creates/extends the index, `build`/`parallel-build` roll a feature up to `DONE` when its last story completes, and `fix` bumps the rollup when adding stub stories. Shared spec in `references/feature-index.md`.

## [2.0.6] — 2026-06-01

### Added

- **plan**: each story now carries an ordered `## Implementation Tasks` checklist (Phase 2.2c) so large, consolidated stories stay precise without splitting them into more, smaller stories.

### Changed

- **build**: Phase 3.4 seeds its subtask board from the story's `## Implementation Tasks` when present, and falls back to the default breakdown unchanged when the section is absent.

## [2.0.5] — 2026-05-29

### Fixed

- **plugin**: removed the redundant `"hooks": "./hooks/hooks.json"` key from the manifest — the standard `hooks/hooks.json` is loaded automatically, so declaring it again triggered a "Duplicate hooks file detected" load error at startup. Also bumped the `ck-tools` marketplace ref to `v2.0.1` (same fix).

## [2.0.4] — 2026-05-29

### Fixed

- **parallel-build**: Recover sub-agents that stop early (e.g. XL stories exhausting their dispatch budget) by continuing the work in their existing worktree, since dispatched agents cannot be resumed in this harness (no `SendMessage`). Adds a third ◐ incomplete outcome distinct from failed (Phase 3.4 / 3.5), a Phase 6 "Continue in place" option separate from fresh re-dispatch, and a Continue-Incomplete sub-agent prompt that finishes only the remaining criteria instead of restarting and re-hitting the same budget wall.

## [2.0.3] — 2026-05-29

### Changed

- **parallel-build**: Scope wave mode to a single epic instead of a whole feature, and add a dynamic Wave Depth Guard. A feature with several epics is now built one epic per run (no feature-wide wave chains, no auto-chaining into the next epic), and the recommended wave ceiling scales with the epic's story count — when the natural dependency depth exceeds it, the operator gets a WARN + `PROCEED / SPLIT` confirmation, preventing long, token-heavy wave runs.

## [2.0.2] — 2026-05-29

### Changed

- **parallel-build**: Select each sub-agent's model by reasoning complexity instead of story `Size`. After the plan consolidation made L the default size, the old Size→model mapping sent nearly every story to Opus; now stories default to Sonnet (`balanced`) and escalate to Opus (`advanced`) only on a clear high-reasoning signal, cutting cost without losing quality on hard work.

## [2.0.1] — 2026-05-29

### Changed

- **plan**: Consolidate the planning output — minimize epics, target L-sized stories by default, add a consolidation pass that merges related/sequential/S stories, and make effort scaling add depth per story instead of more stories. Fewer, larger stories mean fewer downstream `build` sessions and lower token cost.

## [2.0.0] — 2026-05-29

### Added

- **hooks**: new `SessionStart` hook reloads skills so experts/guides generated by `/ck-code:team` become invocable without a restart, and injects a one-line `STORIES_INDEX.md` progress summary into context; new `PostToolUse(Write|Edit)` hook best-effort auto-formats touched files (prettier/rustfmt/ruff/black/gofmt/shfmt, no-op when the formatter is absent). Both are `command`-type — zero model-token cost.
- **subagentStatusLine**: ships a default subagent status row for `/ck-code:parallel-build` worktree implementers (status glyph · label · token count) via plugin `settings.json`.
- **native-commands** (new `references/native-commands.md`): maps Claude Code built-ins to ck-code phases — `/goal` for autonomous QA/manual-test loops (cheap verifier model), `/code-review --fix` pre-PR, and an intelligent `/fast` decision table (on for size-`S` stories, off for `L`/`XL`). Linked from `build`, `fix`, and `ship`.

### Changed

- **token efficiency**: added `effort:` to every skill (`low` for `explain`/`help`/`start`/`track`/`sync`, `high` for `design`/`plan`/`pre-spec`/`team`); added `disallowed-tools: Write, Edit, NotebookEdit` to the read-only skills (`explain`/`help`/`start`/`track`); `start` now pre-loads its project-state probes via dynamic context injection, saving ~5 tool round-trips per run. All additive — no interactive gate or existing behavior removed.

## [1.9.14] — 2026-05-29

### Changed

- **plugin.json**: added `$schema`, `displayName`, `homepage`, `repository`, and `keywords` metadata so the plugin presents richer info in the `/plugin` marketplace UI and validates under `claude plugin validate --strict` (additive only, no behavior change).

## [1.9.13] — 2026-05-22

### Fixed

- **build**: Phase 2 (expert/guide skill detection & loading) is now a hard blocking gate — it was a single delegating paragraph absent from the HARD GATES checklist, so it could be skipped, leaving the "follow loaded guide/expert skills" rules in Phases 5/6 as silent no-ops. It is now in HARD GATES, reframed as mandatory before any planning or code, and a Phase 5.1 guard re-runs it if the "Skills loaded" block was never shown. Ensures the necessary experts and guides are always loaded during implementation.

## [1.9.12] — 2026-05-22

### Fixed

- **build**: skill detection no longer skips the mandatory `ls` filesystem check when a project's CLAUDE.md says `/ck-code:team` generation is "deferred" — such prose notes go stale once skills are generated, so the `ls` output is now authoritative and runs first, before any doc note is read. Fixes generated `experts/` and `guides/` skills being reported as absent when they exist on disk.

## [1.9.11] — 2026-05-22

### Changed

- **build**: interactive selection (no story arg) now prefers parallel by default — when ≥ 2 ready stories are conflict-free, the parallel set is the recommended option and choosing it is a single confirm that auto-fans-out one worktree agent per story via `parallel-build` (no second prompt). An explicit story arg is always built as a single story, never auto-expanded. Phase 1.4 is reduced to an explicit-path-only epic-wave offer.
- **parallel-build**: the launch announcement is now informational and dispatches immediately (no "press enter to start" gate) and prints a per-agent → story → worktree mapping, so the main session shows which agent is implementing each story.

## [1.9.10] — 2026-05-22

### Changed

- **build**: the Phase 1.2 interactive story-selection menu now lists whole-epic wave options ("Build all of Epic NN in dependency-ordered waves") alongside the single stories, so the operator is offered the epic build at selection time — not only after a single story is already chosen. Picking an epic hands off to `parallel-build --epic NN`; the Phase 1.4 offer no longer re-asks the same epic.

## [1.9.9] — 2026-05-22

### Changed

- **build**: epic-build detection now runs first and unconditionally in Phase 1.4 — a purely sequential epic (no parallel-safe peer) now gets the `--epic NN` dependency-ordered wave offer, which the previous parallel-safe gate skipped.
- **parallel-build**: whole-epic wave mode is now surfaced as an explicit "implement whole epic NN in waves" option in interactive selection (Phase 1.5 / 2.2) instead of a buried `epic NN` parse string.

## [1.9.8] — 2026-05-22

### Changed

- **build**: token-efficiency refactor — offloaded Phase 8 completion mechanics into `references/completion.md`, the Phase 1.4 parallel-switch procedure into `references/parallel-switch.md`, and the JUCE test-runner rules into `references/tdd-walkthrough.md`; trimmed Phase 2 and Phase 7 to pointers. SKILL.md cut from 414 to 348 lines with all gates kept inline and no behavior change.

## [1.9.7] — 2026-05-22

### Changed

- **parallel-build**: offloaded the bash-level mechanics for Phases 3.1/3.5/4/6/7 (model resolution, integrity checks, conflict analysis, merge, cleanup) into `references/pipeline.md`, keeping the gates and decisions inline — SKILL.md trimmed from 453 to 323 lines with no behavior change.

## [1.9.6] — 2026-05-22

### Added

- **parallel-build**: `--epic NN` wave mode — implements a whole epic in dependency-ordered waves (e.g. `[01-01, 01-02]` → `[01-03]` → `[01-04]`), running the dispatch→QA→manual-test→merge pipeline once per wave and merging each wave before the next so dependents see their blockers `DONE`; confirms each wave, tracks one Claude Task per story grouped by wave, and holds stories whose blocker ends up blocked-from-merge (see `references/wave-mode.md`).

### Changed

- **build**: Phase 1.4 escalation now also offers `parallel-build --epic NN` when the selected story's epic needs more than one dependency wave.

## [1.9.5] — 2026-05-22

### Changed

- **build / parallel-build**: made the two skills switchable around Claude Tasks — `build` Phase 1.4 offers escalating to `parallel-build` when independent, non-overlapping ready stories exist, `parallel-build` recommends the conflict-free parallel-safe set (Phase 1.4) and tracks one Claude Task per dispatched story (Phase 3.2.5); both now state Task usage explicitly with graceful fallbacks.

## [1.9.4] — 2026-05-22

### Added

- **build**: skill detection now reports the loaded expert/guide skills to the user before implementation begins (shared `skill-detection.md` Step 5 — also applies to `fix` and `parallel-build`), so skill loading is never silent.

## [1.9.3] — 2026-05-22

### Added

- **design, plan**: effort-aware behavior via `${CLAUDE_EFFORT}` — `design` scales Q&A rounds and doc depth, `plan` scales story granularity, to the active effort level (low → minimal/coarse, high/xhigh/max → exhaustive/fine-grained).
- **team**: generated language/framework guides now emit a `paths` frontmatter field so they auto-load deterministically whenever Claude touches a matching source file, not only on description match.

### Changed

- **marketplace**: added a top-level `description` to `marketplace.json` (clears the validation warning) and bumped the ck-tools ref to v1.0.5.

## [1.9.2] — 2026-05-17

### Fixed

- **build**: removed `disable-model-invocation: true` from frontmatter — the flag blocked story-implementer agents and the parallel-build Phase 2.5 short-circuit from invoking the skill via the Skill tool; no actual recursion risk exists.
- **story-implementer**: added `Skill` to the agent tools list so it can call `Skill({ skill: "ck-code:build" })`; simplified workflow to make clear the agent's only action is to invoke the build skill; tightened constraints to forbid direct implementation.
- **parallel-build (agent-prompts)**: updated Per-Story Agent Call template to prefer `ck-code:story-implementer` as subagent_type instead of `general-purpose`.

## [1.9.1] — 2026-05-15

### Changed

- **skill-detection (used by build, parallel-build, fix)**: skill loading is now strictly scoped to the two ck-code-generated namespaces — `.claude/skills/experts/<role>/SKILL.md` and `.claude/skills/guides/<tech>/SKILL.md`. The `Skill` tool is no longer used inside the procedure (it resolved against the global plugin registry and could load unrelated plugin-namespaced skills like `superpowers:*` on a name collision). All loads now go through `Read` against absolute project paths, batched in a single parallel tool-call message after the filesystem check. The "always-loaded" rule for `experts/qa` and `experts/analyst` is now gated on filesystem presence — a missing file is reported as missing, never silently assumed.

## [1.9.0] — 2026-05-15

### Changed

- **build, fix**: independent reads now prescribed as parallel batched tool-call messages instead of sequential reads. Removes ~8–14s of avoidable latency per build/fix invocation. Affected sites: `build` Phase 1.3 (story + parent EPIC.md), `build` Phase 1.4 (two `gh issue list` queries), `build` Phase 2 / `fix` Phase 3.1 (architecture-doc reads and skill loads via `skill-detection.md` Step 1 and Step 4b), `fix` Phase 1.3 (two-batch sequence: story+EPIC, then arch docs after parsing). Phase ordering, gates, agent dispatch, and acceptance criteria untouched.
- **fix**: Verdict A (single-story bug, no stubs, no sync work) now uses a single combined confirmation prompt — Phase 2.5.5 is skipped when the story set adds no information beyond the verdict itself. One fewer user gate on single-story fixes. Verdicts B and D continue to use both gates separately because the story set adds real information (stubs to create, EPIC.md files to sync).

### Added

- **parallel-build**: new Phase 2.5 short-circuit — when the selected story set has exactly one story (Phase 1.2 resolution, Phase 2 selection, or `$ARGUMENTS`), the skill now delegates directly to `/ck-code:build` via the Skill tool, skipping worktree creation, sub-agent dispatch, conflict analysis, and per-story cleanup. Parallel orchestration overhead is only paid when there are ≥ 2 stories to run concurrently.

## [1.8.2] — 2026-05-15

### Changed

- **fix, quick-story, sync, start**: tightened skill descriptions to trigger-only phrasing (≤292 chars), removing workflow summaries that bloated every plugin-list context. No behaviour change.
- **build, fix**: replaced trailing `## IMPORTANT GUIDELINES` / `## RULES` blocks with concise `## HARD GATES` pointers that reference the phase numbers where each gate is enforced — drops ~12 lines of duplicate rule text per skill while keeping cross-cutting invariants (scope discipline, minimal-fix rule, index purity, language) explicit.
- **fix/references/qa-dialogue.md**: compressed from 349 → 280 lines (~26% character reduction) by removing prose duplications of `SKILL.md` instructions; every Phase NN template block is preserved verbatim.
- **build/references/examples.md**: compressed from 266 → 200 lines (~27% character reduction) by consolidating the near-identical RED/GREEN/REFACTOR phase-complete blocks into one parameterised template and tightening the bug-fix sub-loop worked example.
- **qa-validator agent**: added explicit `Never commit or push` constraint to match the safety boundary already in `story-implementer` and `conflict-analyzer`.

## [1.8.1] — 2026-05-15

### Changed

- **build**: new Phase 3.7 (Branch Strategy) — after plan confirmation and before any test or implementation file is touched, asks the user to either create a `story/<EE>-<SS>-<slug>` (or `fix/...`) branch or stay on the current branch. Protected branches (`main`, `develop`) force the new-branch path.
- **parallel-build**: Phase 6 Option 1 merge target now resolves to the orchestrator's current branch (`git branch --show-current` in the main checkout) instead of hardcoded `main`. Detached HEAD stops the flow. Lets operators roll all parallel stories into a feature branch they're already iterating on.
- **ship**: Phase 0.2 now detects any open PR on the current branch via `gh pr list --head`. Phase 4 routes accordingly — when a PR exists, 4.A pushes to the current branch and appends a dated entry to the PR body's `## Updates` section via `gh pr edit` (preserving the original body and prior entries); otherwise 4.B runs the original create-PR flow. Phase 5.1 distinguishes between newly-created and updated PRs when commenting on the linked issue.

## [1.8.0] — 2026-05-08

### Added

- **quick-story**: new `/ck-code:quick-story` skill — scaffolds a single small story inside an existing tasks plan when a full `/ck-code:plan` cycle is overkill (e.g., adding a database column or tweaking a config). Generates the story file plus matching `STORIES_INDEX.md` row and `EPIC.md` story-table row in `TODO` state, ready for `/ck-code:build`. Requires an existing epic — redirects to `/ck-code:plan` otherwise. AI-drafts title/description/acceptance criteria; user confirms via `CONFIRM | EDIT | ABORT` before any write. Phase 5 suggests next steps but never auto-launches `build` or `to-issues`.

## [1.7.4] — 2026-05-07

### Added

- `CHANGELOG.md` — full release history in Keep a Changelog format, from v1.0.0 to present.

## [1.7.3] — 2026-05-07

### Changed

- **build**: Phase 8.5 enforces a strict bug-fix sub-loop on `ISSUES` — regression test → fix → mandatory Phase 6 (Refactor) + Phase 7 (QA) → re-prompt. New `## Manual-Test Bugs` story-file section provides an audit trail. Cap = 3 cycles, escalation `FIX MANUALLY / ACCEPT AS-IS / ABORT`.
- **parallel-build**: new Phase 5.5 runs per-story manual testing at the orchestrator level. On `ISSUES`, dispatches a bug-fix sub-agent into the existing worktree. Stories without `MANUAL-TEST PASS` are not merge-eligible.
- **fix**: Phase 6.4 Refactor changes from "optional, deliberate" to **required** (bounded SOLID verification on changed lines — minimal-fix rule still binds). Phase 8.6 becomes a strict three-branch loop (`PASS / STILL BROKEN / NEW ISSUE`) where every `STILL BROKEN` cycle re-runs Phase 4.2 → Phase 6 → Phase 6.4 → Phase 7 before re-prompting. Cap = 3 cycles per Bug ID.

## [1.7.2] — 2026-05-06

### Added

- **fix**: defer the fix when a future TODO story already plans it. Phase 2.5 now scores TODO rows in addition to DONE/IN PROGRESS; if a TODO story matches (≥ 0.7), verdict E (PLANNED-IN-FUTURE) stops the flow and recommends `/ck-code:build <future-story-path>`. User can override with `PROCEED ANYWAY`.

## [1.7.1] — 2026-05-06

### Added

- **build, fix**: `## Unplanned Changes` story-file section — any code change outside the planned files list must be logged at the moment it happens (`- <path> — <what> — <why>`). Implementation Summary and Resolution blocks record an unplanned-changes count.

## [1.7.0] — 2026-05-06

### Added

- **fix**: Phase 2.5 scope analyzer that auto-matches the best story (or stories) for a bug. Verdicts: `SINGLE-STORY`, `MULTI-STORY`, `NEW-FEATURE` (defers to `/ck-code:plan`), `MIXED` (creates stub stories in the right epic). Multi-story bugs share a `Bug ID` across every touched story and the parent epic + `STORIES_INDEX.md` are kept in sync. Three mandatory user-confirmation gates before any write.
- **sync**: new skill — reconciles `STORIES_INDEX.md`, each `EPIC.md` story list, and story files when they drift apart. Read-only diff first; story files are the source of truth.

## [1.6.1] — 2026-05-06

### Changed

- **ship**: rewrites commit & PR templates for stakeholder readability — drops story IDs, epic names, AC checkbox lists, and test-count tallies from commit bodies, PR bodies, and GitHub issue comments. Subject lines stay in conventional-commit format.

## [1.6.0] — 2026-05-05

### Changed

- **publish → to-issues**: renamed `/ck-code:publish` to `/ck-code:to-issues` to make the direction explicit (`tasks/` → GitHub Issues) and to pair symmetrically with `ck-tools:gh-issue`. All cross-references in README and skill files updated.

### Breaking

- Users who scripted `/ck-code:publish` must update to `/ck-code:to-issues`. Phases, frontmatter behaviour, and output are unchanged.

## [1.5.2] — 2026-05-04

### Fixed

- **parallel-build**: enforce index-first discovery in Phase 1 — "FIRST ACTION" imperative opens the section before any glob, "Do NOT glob" prohibition moved above the bootstrap check, new RULES entry explicitly forbids reading individual story files unless bootstrap is triggered.

## [1.5.1] — 2026-05-04

### Fixed

- **parallel-build**: removed double story-file read in dispatch prompt.
- **parallel-build**: Phase 3.5.1 now reads story status from each agent's worktree path instead of the main checkout.
- **build**: reordered Phase 8 so the manual testing gate (8.5) runs before the DONE status update (8.6).

## [1.5.0] — 2026-05-04

### Added

- **start**: new `/ck-code:start` read-only orchestrator — inspects project state (specs, architecture, generated skills, tasks/, story statuses, GitHub issues) and recommends the next workflow step. Recommends only — never auto-launches.
- **workflow-map**: single source-of-truth reference covering the workflow graph, hand-off rules, output locations, and a "when to use which" decision tree.
- **NEXT hand-off blocks**: every workflow skill now ends with an explicit `## NEXT` block naming the recommended follow-up skill.

### Changed

- **skill-detection**: shared reference at `references/skill-detection.md`, used by build + fix. Cuts ~100 lines of duplicated detection logic.
- **qa-validation**: shared reference at `references/qa-validation.md`, used by build (Phase 7) + fix (Phase 7). Cuts ~80 lines of duplicated QA loop boilerplate.
- **no-ai-references**: shared reference at `references/no-ai-references.md`, cited by ship.
- **build/SKILL.md**: 424 → 335 lines (under the 350-line house limit).
- **help/SKILL.md**: workflow grid offloaded to `workflow-map.md`; gains an inline "When to Use Which" decision tree.

## [1.4.0] — 2026-05-04

### Added

- **stories-index**: new `tasks/<slug>/STORIES_INDEX.md` — single project-level summary of every story's status, size, and dependencies. `build`, `parallel-build`, and `track` now read this one file to find ready stories instead of globbing every story file. `plan` generates the index after writing stories.

### Changed

- **build**: architecture-doc reading is now scoped to the paths each story actually touches.
- **all skills + agents**: descriptions trimmed to single trigger sentences ("Use to/when…"), 122–191 chars.

## [1.3.0] — 2026-04-30

Internal version bump. No feature changes.

## [1.2.6] — 2026-05-04

### Fixed

- **team**: add auto-detection of missing skills and `--check` flag — on subsequent runs, compares current tech stack against existing generated skills, reports missing/extra, and generates only what's needed.

## [1.2.5] — 2026-04-30

### Added

- **parallel-build**: Phase 3.5 — Story File & Code Integrity Verification after all parallel agents complete. Checks story file updated to `Status: DONE`, detects empty diffs, flags unexpected file deletions and pure-deletion files. Issues escalated to warnings (proceed, flagged) or BLOCKED (removed from merge-eligible set, worktree kept for fix).

## [1.2.4] — 2026-04-29

### Fixed

- **ship**: set `disable-model-invocation: false` so `/ck-code:ship` can be invoked via the Skill tool from a conversation, not only as a direct slash command.

## [1.2.3] — 2026-04-29

### Changed

- Marketplace: bumps ck-tools plugin entry in `ck-marketplace` from v0.1.0 to v0.1.1.

## [1.2.2] — 2026-04-29

### Added

- Marketplace: `ck-marketplace` now lists `ck-tools` as a second plugin (pinned to v0.1.0). Users with the marketplace already added can run `/plugin marketplace update ck-marketplace` then `/plugin install ck-tools@ck-marketplace`.

## [1.2.1] — 2026-04-29

### Changed

- **pre-spec**: token optimization — `SKILL.md` 494 → 212 lines (−50% always-loaded). Templates and GitHub publishing procedure moved to `references/templates.md`. No behavior change.

## [1.2.0] — 2026-04-29

### Added

- **pre-spec**: new `/ck-code:pre-spec` skill — generates a stakeholder-ready feature specification before any architecture work. Two auto-detected modes: `CREATE` (capture intent, read project context, run Q&A rounds, generate spec) and `ADJUST` (apply targeted edits to an existing spec, re-sync linked GitHub issue). Per-feature folder at `docs/specs/YYYY-MM-DD_<slug>/`. Supports multi-language output and GitHub publishing.

## [1.1.1] — 2026-04-28

### Fixed

- **parallel-build**: Phase 1.1 _Parse Story Files_ now carries a zsh shell-pitfalls note listing reserved names (`status`, `path`, `cdpath`, `manpath`, `prompt`) to avoid on assignment, preventing a first-run failure in zsh.

## [1.1.0] — 2026-04-28

### Added

- **team, design, plan, build**: `ctx7` CLI (`npx -y @upstash/context7`) added as fallback when context7 MCP is unavailable. Resolution order: MCP tools → `ctx7` CLI → WebSearch.

## [1.0.0] — 2026-04-28

### Added

- 11 skills with trigger-based descriptions: `design`, `plan`, `team`, `track`, `publish`, `build`, `parallel-build`, `fix`, `ship`, `explain`, `help`.
- Token-efficient skill bodies — bulky templates and examples live in per-skill `references/` subfolders (53% reduction in always-loaded skill content).
- Capability-tier model selection — `parallel-build` picks `fast` / `balanced` / `advanced` / `advanced-extended-context` tiers per story size.
- Dedicated subagents: `qa-validator`, `conflict-analyzer`, `story-implementer`.
- TDD enforcement — red/green/refactor cycle; no production code without a failing test first.
- SOLID checks — applied at design time and verified at QA time.
- Auto-generated expert team — `/ck-code:team` reads architecture and generates per-project expert and language-guide skills, refreshed via context7.
- GitHub Issues integration — `/ck-code:publish` and `/ck-code:ship` keep stories, branches, commits, PRs, and Issues linked end-to-end.
- Parallel multi-story builds — fan out unblocked stories across git worktrees with conflict analysis before merge.
