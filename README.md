# ck-code — Spec-Driven Workflow Plugin for Claude Code

> Turn a project specification into architecture docs, an implementation plan, and a TDD-driven build/ship loop — all from inside [Claude Code](https://www.anthropic.com/claude-code).

**ck-code** is a free [Claude Code plugin](https://www.anthropic.com/claude-code) that brings spec-driven development to AI-assisted software engineering. Feed it a project specification and it will:

1. **Design** — refine your spec into a complete set of architecture documents (global docs like folder structure and tech stack, plus one self-contained doc per feature covering its components, APIs, and data), plus an optional Claude Design or Figma cache the build reproduces exactly
2. **Plan** — break the architecture into epics and single-dispatch stories (each sized S/M so one agent finishes it in a pass) with explicit dependencies
3. **Team** — derive a project-tailored team of expert and language-guide skills from your architecture, generating only the roles the project needs, at a depth you choose (`--basic` / `--standard` / `--max`), and capture your own house conventions in the same run (offered at the plan prompt — no second command)
4. **Build** — implement each story using test-driven development (TDD), SOLID principles, and a built-in dev-QA validation loop
5. **Ship** — commit with conventional commits, open a pull request, and auto-update linked GitHub Issues

Whether you're building a new project from scratch or adding a feature to an existing codebase, ck-code keeps the architecture, plan, and implementation in lock-step — so AI-generated code stays grounded in your real design.

## One source of truth, and nothing to commit but the work (v8)

A story's state lives in **one** place: the YAML frontmatter of its story file
(`id, title, epic, status, size, blocked_by, files, issue, pr, delivery, prior_status`).
A plan's own state (its integration level, branch, PR and issue) lives in the frontmatter
of its `OVERVIEW.md`. Everything else is derived.

`STORIES_INDEX.md` and `EPICS_INDEX.md` are **generated views**, and in v8 they are never
committed. `_ck-code/tasks/.gitignore` keeps them out of git. The session-start hook regenerates
them from frontmatter, and so does every reader that finds one missing or older than the
stories it projects. Your history holds the work and its state changes, not a
"regenerate indexes" commit after every story: on a real 12-epic project those made up
113 of 277 commits.

The version stamp is stable too. `_ck-code/tasks/VERSION.md` says `layout: v8` and
`requires: ck-code >= 7.36.0`, and nothing rewrites it except a migration, so updating the
plugin never leaves your tree dirty.

## Done is not shipped

Two independent axes describe a story, because "finished" and "on the trunk branch" are
different facts:

- **`status`** — `todo → in-progress → done` (plus `skip`, `bug`). The work itself.
- **`delivery`** — empty `→ pr → merged`, or `direct`. How far it travelled toward the trunk.

So a story can be `done` with no PR (**Ready to Ship**), `done` with an open PR
(**In Review**), or `done` and merged (**Done**). `ship` records the PR number in `pr:`;
`ck-project sync` asks GitHub what became of it and updates `delivery` — which is why a
PR merged in the browser, with nothing running locally, still lands correctly on the next
sync. It works with or without a GitHub Projects board, and it makes no network call at
all when no recorded PR can still change. Set `trunk_branch:` in `_ck-code/tasks/SETTINGS.md` when your integration branch is not the
repo default.

**Skipped the PR entirely?** Merge a finished story into `main` yourself and push, and
there is no PR for any of that to hang on — before, the card sat in *Ready to Ship* with
the code already shipped. That story is now `delivery: direct` and goes straight to
**Done**, skipping *In Review* and *Ready to Ship*, because both are states a PR passes
through and there was no PR. Every sync finds it: the proof is that `main`'s own copy of
the story file already reads `status: done`, having arrived alongside code — so it still
works after you delete the branch. Work with no such proof (committed straight onto `main`,
no branch left) is reported as a candidate and applied only when you confirm it.

You rarely run it yourself. `ship` reconciles **before** it stages, so a merge that
happened while you were away rides the next commit instead of needing a chore PR of its
own. The session summary counts anything still awaiting confirmation, and
`/ck-code:doctor --fix` runs the whole reconciliation on demand. A story that ships
through an epic or plan PR has that PR's number written onto it, not just inherited.
A plan PR opens as a **draft** when the first epic merges into the plan branch, and turns
ready for review only once every epic is in. Until then, only finished stories carry its
number.

Dependencies resolve against `status` alone: a blocker is released when it is `done`, or
`skip` (work the plan decided not to do). Work you can build on is finished work, not
merged work.

## One id, one story

**Epic numbers are unique across every plan in your project**, so a story id (`EE-SS`)
names exactly one story anywhere in `_ck-code/tasks/`. Point at work directly and nothing has to
ask you which plan you meant:

```bash
/ck-code:build --epic 07      # the whole epic, in dependency-ordered waves
/ck-code:build --epic 07 --auto   # the same, unattended — manual test deferred to a checklist
/ck-code:build 07-02          # one story
```

Through v5, numbering restarted at `01` in each new plan folder, so a second plan could
own the same `01-01` as the first — and `--epic NN`, `blocked_by`, and the
`epic/<NN>-*` branch lookup would quietly pick whichever they found first. Each new epic
is now allocated from the project-wide maximum, so a plan added later starts at `05`
rather than restarting at `01`. A dependency may also point at a story in another
plan, because its id is unambiguous.

**Unique across branches and teammates too.** A plan sitting in an open PR, or planned at
the same moment on someone else's machine, is not in your checkout — so `plan` never
numbers from your folders alone. `ck-epic` takes the maximum over your working tree, every
fetched branch and the numbers already reserved on the remote, then reserves the new ones
with one atomic, create-only push of hidden `refs/ck-code/epics/<NN>` refs (stories added
by `plan --quick` get `refs/ck-code/stories/<EE>-<SS>`). The git remote is the only thing
collaborators share, and the server decides each race: two people planning at once get
`37` and `38`, never two `37`s — the loser simply takes the next number, nobody waits.
Numbers are reserved only after you confirm the plan, so a cancelled plan costs nothing; an
abandoned one leaves a harmless gap. Offline, with no remote, or on a host that refuses
custom refs, `plan` still numbers from every fetched branch and prints a warning — it
never blocks. `/ck-code:doctor` reports any number already clashing with another branch
(`ids in flight`).

**And if a clash still happens, it fixes itself.** A plan made offline can
still collide. `plan`, `build` and `doctor --fix` first run `ck-epic resolve`, which settles each clash
the same way on every machine: the plan holding the remote reservation keeps the number,
else the one already on the trunk, else the one with work started, else the older plan.
The other side's epic moves to the next free number — folder, story ids, `blocked_by` and
roadmap — as long as nothing on it has started yet. An epic with branches or PRs is never
renumbered behind your back; it stays a doctor warning for `/ck-code:migrate`.

If your project already has two plans with colliding numbers, `/ck-code:migrate`
renumbers them — the oldest plan keeps its numbers, so its merged branches and published
issues stay valid.

## Features

- **Spec-driven development workflow** — single source of truth from specification to merged PR
- **Frontmatter-driven story state** — one writable location per story and one record per plan; the views are generated, never hand-maintained, and never committed
- **Deterministic work runs in scripts, not in the model** — the progress dashboards, the next-story pick, the project-state routing and the dependency/file-conflict wave plan are rendered by `ck-view`; a story state change goes through `ck-story`, which writes the frontmatter *and* regenerates the views *and* syncs the board in one call; a plan's record goes through `ck-plan`; new epic and story numbers go through `ck-epic`, which reserves them on the git remote; a manual-test checklist and its session go through `ck-checklist`; QA commands go through `ck-qa`, which runs each one once per code state, runs independent checks concurrently, and runs the suites in the background. Test scope is computed by `ck-affected`, never by the model: a story's background run covers only the tests its diff can reach — a changed service's test, the test of the controller that uses it, and on up the import chain, for any runner. The backstop runs every test of each **area** the diff reaches (a workspace package, or an area declared in `.ck-test-areas` such as a backoffice and a client inside one app), never an area it does not reach, once per wave in parallel builds and on a single-story build for the story that completes its epic; the whole suite runs only for repo-root config, migrations, fixtures or env files. A re-run after a failure reaches back to the last commit that passed; the v6 → v8 conversion is `ck-migrate`. None of it costs model tokens, one shared library holds every rule the scripts share, and `tests/smoke.sh` drives all of it, the GitHub side included, through a fake `gh`
- **Automatic architecture documentation** — split markdown docs in `_ck-code/docs/architecture/` (overview, folder structure, tech stack, configuration, dev guide, `_shared.md`, plus a self-contained `features/<slug>/index.md` per feature)
- **Epic and story planning** — S/M-sized stories with dependency graphs in `_ck-code/tasks/`
- **GitHub Issues integration** — `plan --publish` pushes the plan, its epics or its stories to GitHub Issues in one `ck-issues` call (rate-limit pacing, `issue:` write-back, epic→story relinking, and native **sub-issue** links that give each epic a progress bar); the created issue number is stored in each story's `issue:` frontmatter, so `ship` links by number (never by fragile title matching). Re-running finishes an interrupted publish — nothing is ever created twice. Starting a story assigns its linked issue to whoever runs `build` (an `--epic NN` run claims the epic issue too), so GitHub shows who owns the work in flight — additive, so an existing assignee is never removed
- **GitHub Projects board sync** — the board is a *generated view* of story frontmatter, like the indexes: `ck-project sync` computes the column each card belongs in from `status` **and** `delivery`, and pushes only the differences, so it can't drift and is safe to re-run. Each sync re-asks GitHub what happened to every recorded PR, so a merge you clicked in the browser lands on the board with nothing running locally — and a story you merged straight to the trunk with no PR at all is detected from git and moved to Done, instead of sitting in Ready to Ship forever. ck-code adapts to whatever columns your board already has (an unmapped role is skipped, never an error) or provisions a seven-column board — Blocked · Todo · In Progress · Ready to Ship · In Review · Bugs · Done — for a new project. `/ck-code:config board` sets it up; `build` and `ship` keep it current, and `/ck-code:doctor --fix` repairs any drift
- **Test-Driven Development (TDD) enforcement, where it pays** — red/green one behaviour at a time, then refactor; no logic (rules, validation, permissions, state, algorithms, every bug fix) without a failing test first, and never the whole suite written up front. Criteria with no logic — static UI, copy, config, wiring, pass-through CRUD — get no unit test: the typecheck, the reviewer and the manual test check them. End-to-end specs cover only the 3–5 critical journeys of a plan. Fewer, stronger tests, so the build spends its time building
- **Minimal test suite** — `build` writes only the tests a real regression would need (`references/test-craft.md`): behaviour through the public surface, and edge cases only where the code branches on them. The refactor phase prunes the story's duplicate, scaffolding, implementation-coupled, trivial and oversized tests, but never the only test of an acceptance criterion or a bug's regression test, and QA verifies the prune ran
- **SOLID + redundancy checks** — every implementation is reviewed against the five principles, then its diff is scanned for code the repo already has: reimplementations, copy-paste, dead code, single-caller wrappers, and options no acceptance criterion asked for
- **Clean-code and comment standard** — `build` writes to one shared bar (`references/code-craft.md`): self-explaining names, small functions, idiomatic error handling, and comments only where they say *why*. The refactor phase scans the diff for restating comments, missing rationale, missing doc comments and readability, and QA verifies the scan ran; generated tech guides refine the standard per project, never lower it
- **Project-tailored expert skills** — auto-generated per-project experts and language guides, researched via [context7](https://context7.com). Each one records which version of your tech stack it was written against, so `/ck-code:doctor` and the session start name the ones a stack change made stale, and `/ck-code:team --refresh` regenerates just those. A change made in code alone — a package migration, a major bump, a removed library — is caught too: `/ck-code:ship` notices it and offers the refresh, which shows one plan and changes nothing without your approval. A new dependency or a minor bump never triggers it. Regeneration is non-destructive: hand-authored and convention skills, and every `MANUAL` block, are preserved
- **Design first with Claude Design** — a UI project is offered a design-first step once, before anything is built: `/ck-code:spec` (or `/ck-code:design` when there is no spec) writes a **design brief**, a complete prompt with real screens, real content, every empty, loading and error state, and output conventions ck-code extracts cleanly. It is copied to your clipboard, ready to paste into [claude.ai/design](https://claude.ai/design); when the system is ready, hand its URL back with `/ck-code:design ds <url>` (a `claude.ai/design` link, or the `claude.ai/artifact` link a project has once it moved to claude.ai) — a design system, a regular design project (each page a screen card, its CSS variables the tokens), or both paired — from any session, days later, since the pending link lives on disk and is surfaced at session start. ck-code then caches its tokens and component sources into the repo, generates a `guide-design-system` skill that auto-loads on UI stories, and builds components exactly against it — each screen's card first, then every component's, with no value rounded to a token, no library default and nothing added or dropped. After GREEN every UI story screenshots the card and the built screen at the same viewport, diffs them and fixes what differs (up to 3 passes); a difference left over fails QA. A build that reaches a UI story while the link is still pending asks once: paste the URL to link now, build without it, or stop. Fully offline after one sync, and entirely absent from projects that never opt in
- **Figma, imported exactly** — `/ck-code:design ds <figma.com URL>` links a Figma frame, page or file into the same cache. With a personal access token (saved once to `~/.config/ck/figma-token`, or `FIGMA_TOKEN`) every frame gets Figma's own 1× render as the fidelity reference, its raw layer tree, every layer's CSS derived by fixed rules (auto-layout → flex, exact px, gradients, strokes, shadows), a static HTML rebuild checked against the render, SVG icons and image fills, and named styles as tokens — nothing estimated, no icon swapped. Without a token the official Figma plugin gives the MCP tier. `/ck-code:spec` offers **Design first in Figma**, and `/ck-code:design ds figma` draws the brief in a new Figma file through that plugin, then links it
- **Design preview** — `/ck-code:design ds preview` serves the cached design on `127.0.0.1`: tokens as swatches, every card, each Figma frame beside its rebuild, and the last build's design · app · diff with an overlay slider and a difference blend
- **Replicate an existing app** — `/ck-code:design replicate <source>` captures software you want copied — a website or web app (sign-in included via `ck-replicate login`), an Electron app's real DOM, a native macOS app's UI tree, strings and named colors, Android and iOS Simulator screens, a CLI's whole `--help` tree, a source tree or plain screenshots — with nothing but Node ≥ 22 and an installed Chrome. It writes `_ck-code/docs/replica/<slug>/REPLICA.md` (screens with reference screenshots, flows, captured tokens, components, data, and the states it could not see) and designs from it; someone else's product is replicated as reference only, never its logo, name, imagery or copy. `plan` gives every screen a story, and each such story shoots the running app, diffs it against the reference and fixes what differs, once
- **Parallel multi-story builds** — implement multiple unblocked stories at once in isolated git worktrees (native isolation, structured returns, resumable agents) with conflict analysis before merge. A wave that narrows to a single story drops the worktree and runs one agent straight on the target branch — same delegation, none of the isolation overhead. Each builder agent reads only the lean story cycle (`story-cycle.md`), never the orchestrator's skill, so its context stays small on every turn. `--auto` runs a whole epic unattended: every question takes its recommended answer, clean QA-passed branches merge without a prompt, and the manual test is deferred to one checklist that hands off to `/ck-code:verify`
- **Quick builds for cosmetic stories** — a size `S` story whose whole change is a label, copy, a style or token, an icon or a constant takes the **QUICK** route on its own, announced in one line: its builder (on the fast tier) skips the expert skills, the SOLID write-up and the refactor scans, and the orchestrator verifies QA with one `ck-qa --reuse` line instead of a second QA agent. The checks stay: a test asserting the old value is updated first and seen failing, the affected tests, lint, typecheck and build all run, and the manual gate is one or two steps. The builder steps back to LEAN by itself the moment the diff passes three files or 40 lines or needs a behaviour test. `--full` forces the normal route; `--quick` asks for QUICK but still checks the story qualifies
- **You never wait for a test run** — a builder runs only its own story's tests, its changed-file lint and one typecheck. The suite, full lint, typecheck and build run **once, in the background** (`ck-qa start`), on the committed code in a checkout of its own (the *lane*, `~/.ck-qa/lanes`, with copy-on-write `node_modules`), while the review, the manual test and the next wave go on — one wave ahead at most. You are told when it ends, and a red run is fixed forward. A failure that was already there before the work is reported as `BASELINE`, and a test that timed out on a busy machine runs once more when it is calm. The only place that waits is `/ck-code:ship`: nothing is pushed or promoted without `ck-qa gate` green. A `.ck-qa-lane` file adds a `setup:` command, or `off` to run in your checkout
- **Slow suites wait for the PR** — a database, container or end-to-end suite declared in `.ck-heavy-tests` never runs inside a build or a QA pass. Each story runs only the spec file it wrote, marked with its story (`// ck-heavy: 69-03`), and `/ck-code:ship` asks once per PR: the specs linked to this story or epic, every spec the change affects, the whole suite, or skip. A skip is written in the PR. `build` offers to declare the suites it finds, once; a `none` line keeps them in the build
- **Tests never take your focus** — no test run opens a browser or an app window in front of you. `ck-qa` runs every command with `E2E_HEADLESS=1`, and before any story code `build` runs `ck-headless`, which lists the setups that would show a window (`headless: false`, `--headed`/`--ui`/`--debug`, `cypress open`, an Electron e2e suite whose app never hides). Each is converted at once, without asking, in its own `test(e2e)` commit; an Electron app keeps its window hidden and out of the Dock under `E2E_HEADLESS`, while `npm run dev` still shows it. Recipes in `references/background-tests.md`; a line marked `ck-headless: allow` is left alone
- **Parallel builds share the CPU** — every `ck-qa` run on the machine (any project, any worktree, and ck-code-lite's `ck-lite-qa`) takes one of `CK_QA_SLOTS` CPU slots first (default cores ÷ 8, at least 1; `0` turns it off), so three worktrees building at once take turns instead of each using every core. A run that has waited 30 s starts anyway when the machine is half idle (`CK_QA_OVERFLOW`), and a command still running after an hour (`CK_QA_TIMEOUT`, default 3600 s) is stopped with its processes and fails as timed out, so a hung run never holds a slot for hours. Inside a slot a CMake or cargo build gets the slot's share of the cores unless you set `CMAKE_BUILD_PARALLEL_LEVEL` / `CARGO_BUILD_JOBS`, commands run under `nice -n 10` (`CK_QA_NICE`), and an installed [ccache](https://ccache.dev) serves every worktree's cold C/C++ build from one cache (`brew install ccache`). Inner-loop runs that compile go through `ck-qa` too. `ctest` runs with `-j "${CK_QA_JOBS:-4}"` once a parallel run has passed like a serial one (82 s → 10 s on a 590-test suite), and an older line without it is checked once. On Catch2, story-scope runs execute each test binary once filtered by file (`-# {tags}`) instead of one ctest process per case; `ck-affected` traces C/C++ through `#include`.
- **Bug triage that hands off to the backlog** — `fix` diagnoses a bug, writes a failing test + Fix Plan into its story, flips it to `bug`; an easy single-story fix auto-runs `build` (Bug-Fix Mode), while a complex one is recorded for a manual `build` run
- **ck-code is required, and the repo says so** — a ck-code project keeps its plan, stories and architecture in a layout only the `/ck-code:*` commands maintain, so a clone on a machine that never installed the plugin has nothing that can read or write that state — and nothing able to *say* so, because the plugin is what is missing. `ck-bootstrap install` commits a ~1 KB guard (`.claude/ck-code-required.sh`, wired as the project's own `SessionStart` hook) that is silent wherever ck-code is present and stops the session with the install command wherever it is not. It is written automatically the first time a session starts in a stamped project
- **An in-session mod** — a band above the prompt with the active story, the plan's counts and the recommended next command; a live agents pane during a parallel build; the manual-test checklist as a pane with Pass/Skip buttons; dashboard commands (`/ck-status`, `/ck-next`, …) that print at once with no model turn; a per-skill time and token profile; guards on generated views and `git clean -x`; and no AI attribution in a ck-code project's commits and PRs. See [The ck-code mod](#the-ck-code-mod)
- **Native Claude Code integration** — `SessionStart`/`PostToolUse` hooks (auto-reload generated experts, inject project status + migration notice, config-gated auto-format), the mod's prompt router (every free-text prompt goes to the best-fit skill), a subagent status line for parallel builds, and built-in `/goal`, `/code-review`, `/fast`, `/steward` pairings documented in `references/native-commands.md`
- **Tests leave no disk behind** — `ck-qa` prunes its own logs and records after 7 days (`CK_QA_KEEP_DAYS`), and after each run removes the Docker containers its test commands created in this checkout once they have stopped, with the volumes only they used (`CK_QA_DOCKER=0` turns that off). A container still running is listed, then removed by `ck-qa tidy`, the last step of every build, which also stops the compose services the tests started (data kept) and frees the background test checkout in `~/.ck-qa/lanes`. Removing or parking a worktree goes through `ck-reclaim`, which also removes that worktree's containers and its own compose volumes, so a worktree's test database never outlives it in the Docker VM. `/ck-code:doctor` warns on containers whose worktree is gone. For a machine-wide cleanup, use ck-tools' `/ck-tools:disk-clean`
- **Parallel runs clean up after themselves** — a merged worktree is removed even while Claude Code's session-long `claude agent` lock is on it (`ck-worktree unlock` lifts that lock only when its session is gone or is this one). Agent worktrees earlier runs left behind, merged and clean, are offered for retirement in one question (retired by default under `--auto`), and the wait loops an agent wrote by hand are stopped at the end of a run (`ck-qa reap`). Fresh worktrees fill their submodules from the main checkout instead of cloning them again
- **Sub-sessions lose nothing** — when the desktop app starts side sessions from a run, their finished work is merged into the branch you are on, tested, then each session is archived. `ck-sub check` must first prove every commit landed and no file is unsaved, whatever branch the session worked on. A conflict, unsaved files, an open PR or a session still working keeps it open, and the report says why. Merging never targets the trunk; the app may still ask you to approve an archive
- **Bugs in ck-code get reported** — a crash in ck-code's own scripts is spotted by a hook and turned into a GitHub issue draft; `/ck-code:report` does the same for anything you notice. Private paths, names and tokens are scrubbed, duplicates are found first, and nothing is filed without your yes
- **RTK-aware command forms (optional)** — [RTK](https://github.com/ckandrinirina/rtk) is a third-party `PreToolUse` hook that filters command output before it reaches context, returning a full test suite as its failures alone. ck-code writes the command forms its hook recognizes (`npm run test`, never the unfilterable `npm test` alias) so the savings need no setup, never hardcodes an `rtk` prefix, and never requires the tool. `/ck-code:doctor` reports whether it is installed and wired. Suites, lint, typecheck and e2e run through `ck-qa`, once per code state, capped by its 40-line failure tail. See `references/rtk.md`

## Install

```bash
# 1) Add this marketplace inside Claude Code
/plugin marketplace add ckandrinirina/ck-code

# 2) Install the ck-code plugin
/plugin install ck-code@ck-marketplace
```

Restart your Claude Code session and the `/ck-code:*` commands are available.

## Update

```bash
/plugin update ck-code@ck-marketplace
```

Then restart your Claude Code session for the updated commands to take effect.

## ck-code is required in a ck-code project

Once a project is planned with ck-code, its state lives in `_ck-code/tasks/` and
`_ck-code/docs/architecture/` in a shape only the `/ck-code:*` commands maintain. Open that repo on
a laptop that never installed the plugin and none of those commands exist — and nothing in
ck-code can point that out, because ck-code is exactly what is absent.

So the project carries the warning itself:

```bash
ck-bootstrap install
```

That writes `.claude/ck-code-required.sh` (~1 KB) and wires it as the project's own
`SessionStart` hook in `.claude/settings.json`, which it also opts into the plugin.
**Commit both.** You rarely run this by hand: the plugin's own session-start hook installs
it the first time a session opens a project carrying `_ck-code/tasks/VERSION.md`, and says so.

The guard reads `_ck-code/tasks/VERSION.md` and looks for ck-code on `PATH`, in the plugin cache and
in `installed_plugins.json`. Where it finds it, it prints nothing at all. Where it does not,
the session opens with:

```
⛔ ck-code is REQUIRED in this project and is not installed. … STOP before doing
   anything else here: do not plan, implement, commit, edit _ck-code/tasks/ or
   _ck-code/docs/architecture/, and never improvise a stand-in for a /ck-code:* command.
   /plugin marketplace add ckandrinirina/ck-code
   /plugin install ck-code@ck-marketplace
   /reload-plugins
```

### Local, SSH, Remote Control and cloud sessions

Where the session runs decides where ck-code has to be installed:

| Session | Plugins come from | What the guard does |
|---|---|---|
| Local (terminal, Desktop) and **Remote Control** | this machine's `~/.claude` | nothing once installed |
| Desktop **SSH** | the remote host's `~/.claude` | the committed `extraKnownMarketplaces` entry makes a trusted session there offer the install; otherwise it asks for it |
| **Cloud** (claude.ai/code, Desktop or mobile cloud sessions) | nothing: a cloud session never installs the plugins a repo enables | installs `ck-code@ck-marketplace` itself (`CLAUDE_CODE_REMOTE=true`), then asks you to type `/reload-plugins` once |

The cloud install needs the environment to reach github.com, which the default network level
allows. A project thread in the cloud runs no repo hooks, so it gets no ck-code.

| Command | What it does |
|---|---|
| `ck-bootstrap install` | write the guard, wire the SessionStart hook, opt the project into the plugin and declare where `ck-marketplace` lives (idempotent; an explicit `false` is kept) |
| `ck-bootstrap check` | guard version, whether it is wired, and whether it is actually committed |
| `ck-bootstrap remove` | delete the guard and unwire it |

`/ck-code:doctor` reports the same thing as a `bootstrap` row — including the case that
quietly defeats it, a `.claude/` line in `.gitignore` that keeps the guard from ever being
committed.

> **Vendoring was removed in 6.11.0.** Earlier releases could copy the whole plugin into
> `.claude/skills/ck-code/` (`/ck-code:vendor`). That copy loads as `ck-code@skills-dir`, a
> different plugin id from `ck-code@ck-marketplace` — neither shadows the other, so both
> ran and every `/ck-code:*` command appeared twice, one of them frozen at whatever version
> was vendored. If your project still has that folder, delete it along with the
> `ck-code@skills-dir` key in `.claude/settings.json`, then
> `/plugin install ck-code@ck-marketplace`.

## Upgrading to v8

v8 keeps everything ck-code writes under one visible folder, `_ck-code/` (`_ck-code/tasks/`,
`_ck-code/docs/architecture/`, `_ck-code/docs/specs/`, …), so its docs never collide with your
own `docs/` or `tasks/`. The underscore, unlike a dot, keeps it visible to search.
`docs/RELEASE.md` and the root dotfiles (`.ck-heavy-tests`, `.ck-test-areas`, `.ck-qa-lane`)
stay where they are. A project created by ck-code 7.35 or earlier upgrades in one step:

```bash
/ck-code:migrate
```

`migrate` shows you exactly what will change (`ck-migrate v8 --dry-run`), asks once, and
lands the whole conversion in a single revertable commit. The conversion is a tested
script, not prose the model re-derives:

- `tasks/`, `docs/architecture/`, `docs/specs/`, `docs/replica/` and `docs/design-brief.md`
  move into `_ck-code/` with `git mv`, so history follows, and the paths written inside them
  follow too. A v7 project needs nothing more;
- for a 6.x project, each plan's `PROJECT_OVERVIEW.md` or `FEATURE_OVERVIEW.md` becomes `OVERVIEW.md`, with a
  frontmatter record of the plan's integration level (the widest its epics used), its
  branch and its PR. An existing `feat/…` branch is kept, not renamed;
- every `EPIC.md` loses `integration:`, which is a plan property now, and keeps its
  `## Dependencies` prose;
- the views leave git, and `FEATURE_INDEX.md` is regenerated as `EPICS_INDEX.md`;
- `pre-spec.md` becomes `spec.md`, and the design-system metadata moves into
  `manifest.json`;
- `_ck-code/tasks/VERSION.md` becomes `layout: v8` and `requires: ck-code >= 7.36.0`.

It refuses a dirty tree, keeps each file's own formatting, and a second run does nothing.

**A slow test suite** — on any project, migrated or not — trims in one revertable commit:

```bash
/ck-code:migrate --tests
```

It times the suite, declares the database and browser suites as heavy (they run once per PR,
not on every story), parallelises a serial runner, removes fixed sleeps, and deletes or merges
duplicate, trivial and implementation-coupled tests. It never touches production code, never
removes the only test of a logic behaviour or a regression test, and commits only when the
suite is green and coverage has not dropped. `--dry-run` shows the before → after estimate first.

Every change-producing skill blocks an older project until it is migrated, and the session
start says so.

**A v6-or-older project is refused.** Install ck-code 7.36.x, run `/ck-code:migrate` there, then
update to ck-code 8.

**A teammate on an older ck-code** opening your migrated project is told to update the plugin,
never to migrate: the stamp's `requires:` line is what an older session sees first. A layout
newer than the plugin can never be converted down.

## Moving up from ck-code-lite

Same command. When a project outgrows [ck-code-lite](https://github.com/ckandrinirina/ck-code-lite)
— the task list no longer fits one file, or more than one person is planning the work —
run it inside that project:

```bash
/ck-code:migrate
```

A project from before ck-code-lite 1.28.0 (`tasks/PLAN.md` at the root) works the same way, and
so does a `/ck-oneshot:shot` run that stopped before its hand-over (`.ck-oneshot/PLAN.md`): its
files are gathered first, and the one-shot run ends there.

It converts the flat `_ck-code-lite/tasks/PLAN.md` into epics and stories (proposing a grouping you
confirm before anything is written), splits `_ck-code-lite/docs/ARCHITECTURE.md` into `_ck-code/docs/architecture/`,
writes the v8 plan record, and marks the lite artifacts superseded rather than deleting them — a banner on
top, every line kept (`ck-migrate lite --retire` checks it). Status, acceptance
criteria and ticked checkboxes are carried over, so finished work stays finished; task IDs
change from `T-NN` to `EE-SS`, and the full map is written at the top of
`_ck-code-lite/tasks/PLAN.superseded.md`, so an old ID in a story or a commit still leads somewhere.
ck-code-lite itself suggests this move once its plan grows past 40 open tasks, 150 in all, or 8 areas. Feature docs are written
as stubs — run `/ck-code:design` afterwards to fill them in.

## Per-project opt-in

Enable the plugin explicitly per project in that project's `.claude/settings.json`:

```json
{
  "enabledPlugins": {
    "ck-code@ck-marketplace": true
  }
}
```

Without this entry the plugin stays dormant in that project. `ck-bootstrap install` writes it for you — see [ck-code is required in a ck-code project](#ck-code-is-required-in-a-ck-code-project).

## Settings

Run `/plugin` → ck-code → **settings** to set these; they are stored in your user
`settings.json`, never in the repo, and never need to be exported as environment
variables.

### Model tiers

Context gathering and research never run in the main agent: `fix`, `design`, `plan` and
`init` hand them to the `context-scout` and `researcher` agents (haiku, low effort), which
return a compact brief ([subagent-fanout.md](references/subagent-fanout.md#cheap-delegates--the-main-agent-never-explores-or-researches)).
No skill or agent runs above `high` effort.

The three keys below live in [`.claude-plugin/plugin.json`](.claude-plugin/plugin.json)'s
`userConfig`, so they show up as plugin settings rather than needing an env var.

| Setting | Key | Default | What it changes |
|---|---|---|---|
| **Fast tier model** | `model_fast` | `haiku` | model dispatched for trivial mechanical stories and QA command runs |
| **Balanced tier model** | `model_balanced` | `sonnet` | default model for a story implementer in `build` PARALLEL MODE |
| **Advanced tier model** | `model_advanced` | `opus` | model for stories with a high-reasoning signal (novel algorithm, concurrency, security- or perf-critical path) |

Each accepts one of `haiku`, `sonnet`, `opus`, offered as fixed choices in `/plugin`
(Claude Code ≥ 2.1.271). Raise the balanced tier for a codebase
where Sonnet consistently underperforms; lower the advanced tier to cap spend on a large epic.

## Permissions and guardrails

Every skill declares `allowed-tools`, so the `git`, `gh`, and `ck-index` calls it makes during
a run are pre-approved for that turn instead of prompting one command at a time. The grant is
narrow (a `build` run cannot `git push`; only `ship` can) and it expires with your next message.

`ship`, `build`, `fix`, `plan`, `migrate`, `spec`, and `doctor` additionally register a skill-scoped
`PreToolUse` hook that blocks any commit, PR, or issue command carrying an AI-authorship
trailer or footer. It matches the trailer *forms* only, so a commit that legitimately
discusses Claude Code is untouched. The rule is
[documented here](references/no-ai-references.md) and enforced by `scripts/no-ai-guard.sh`
— the hook is active only while one of those skills is running.

**SessionStart hook** (`scripts/session-start.sh`) puts the running version's `bin/` first on
the session's `PATH` (so a session begun before a plugin update still finds a newly added
`ck-*` command), reloads generated skills, regenerates the views, checks the layout stamp in both directions (an older project is sent to
`migrate`, a newer one or an unmet `requires:` asks you to update the plugin), names
expert or guide skills a stack change made stale, injects the one-line workflow summary,
and — only in a project already stamped `_ck-code/tasks/VERSION.md` —
may run `ck-bootstrap install` when the committed guard is missing or stale. That writes
`.claude/ck-code-required.sh` and adds its `SessionStart` entry to `.claude/settings.json`;
it never touches an unstamped project, so cloning ck-code itself does not trigger it. It
never rewrites a tracked file. See
[ck-code is required in a ck-code project](#ck-code-is-required-in-a-ck-code-project).

**Prompt router** (the mod's `prompt.submit` hook, [The ck-code mod](#the-ck-code-mod)) makes the workflow the
default for every prompt, not only for the ones typed as `/ck-code:*`. In an adopted project
(one with `_ck-code/docs/architecture/`, `_ck-code/docs/specs/`, `_ck-code/tasks/VERSION.md` or a `_ck-code/tasks/*/epics`
folder) it injects [`references/prompt-routing.md`](references/prompt-routing.md) — a
one-screen intent → skill table — as context for each free-text prompt, so "the login form
crashes on submit" runs `/ck-code:fix`, "ship it" runs `/ck-code:ship`, and a one-off edit
no story covers is still made under the project's expert/guide skills. It announces the
chosen skill in one line and invokes it; the prompt is the consent. It stays silent on a
slash command (you already chose), on a reply shorter than 12 characters ("yes", "2" — an
answer to a running skill, which routing would derail), on anything that is not your own
prompt (a task notification, another session's message), and in any repo that has not
adopted ck-code, so a scratch project never has its prompts routed. Pure local read; a
failure lets the prompt through unchanged.

**`format.sh`** (`PostToolUse` on every `Write`/`Edit`) best-effort formats the file just
touched: `gofmt` and `rustfmt` run whenever installed, no configuration needed — they are
the language standard. `prettier`, `ruff`/`black`, and `shfmt` run only when the project
has opted in (a prettier config file or `package.json` key; a `pyproject.toml`/`ruff.toml`/
`.ruff.toml`/`setup.cfg` carrying `[tool.ruff]`/`[tool.black]`; an `.editorconfig` or
`.shfmt`), so a repo that never asked for one of those formatters never has its style
silently rewritten. Always exits 0 — a missing formatter or an unformattable file never
fails the turn.

**Dispatched subagents** — `story-implementer`, `qa-validator`, `conflict-analyzer`,
`context-scout`, `researcher` — run
with the full tool set, not a narrowed `allowed-tools` list. Their "never commit, never
push" boundary is a stated constraint in the dispatch prompt, verified by the orchestrator
afterward, not a permission the tool layer enforces for them.

**Nothing leaves the machine** except the `git` and `gh` calls each skill's `allowed-tools`
already names — no telemetry, no other network call, from any skill or hook.

**One plan tree per repo.** `_ck-code/tasks/` must sit at the git root; ck-code does not support more
than one `_ck-code/tasks/` directory in the same repository (a multi-repo project with code and
`_ck-code/tasks/` in different repos is fine — see [Status bar](#status-bar-opt-in-zero-tokens)).

## Troubleshooting

- **Every story in a parallel wave fails QA on a missing `.env` or credential file.** Worktrees
  are bare checkouts with no gitignored files. List those files in `.worktreeinclude` at the
  repo root (gitignore syntax), and Claude Code copies them into each new worktree.
  `/ck-code:doctor` flags the case as a `worktree` WARN.
- **Keep getting a permission prompt for a command a skill runs.** The skill's own
  `allowed-tools` should have pre-approved it — update the plugin (`/plugin update
  ck-code@ck-marketplace`); an older version may be missing that command form.
- **The status line shows nothing on a fresh clone.** The views are not committed; the
  next session start regenerates them, or run `ck-index` now.
- **A story sits at `blocked` and never becomes ready.** Its `blocked_by` ids must
  resolve to `done` or `skip` stories — `/ck-code:doctor` reports one that does not.
- **A PR was merged but the story still shows it in review.** Run `/ck-code:doctor --fix`.
  It asks GitHub about every recorded PR, records work merged with no PR, moves the board
  cards and closes delivered issues, with or without a Projects board.
- **`gh` is unauthenticated.** GitHub calls are skipped with a warning; the local,
  commit-only half of `build`, `ship` and `doctor --fix` still completes.
- **Two plans got the same epic number (e.g. two `37`s).** One was planned offline. The next `plan`, `build` or `doctor --fix` renumbers the losing
  side automatically (`ck-epic resolve`) while its epic is unstarted. If work on it has
  already started, `/ck-code:doctor` keeps it as an `ids in flight` warning; once both plans
  are on one branch, `/ck-code:migrate` renumbers it.
- **The project is on an older layout.** Run `/ck-code:migrate` — every change-producing
  skill blocks until the project is v8.
- **"This project requires ck-code >= …" or "uses a newer ck-code layout".** A teammate
  migrated it with a newer plugin. Run `/plugin update ck-code@ck-marketplace` and
  restart; never migrate it.
- **Every `/ck-code:*` command is listed twice.** Two enabled copies of the plugin —
  usually `ck-code-lite` left enabled alongside `ck-code`, or a leftover vendored copy
  (see [ck-code is required in a ck-code project](#ck-code-is-required-in-a-ck-code-project))
  — are both registered. Disable the one you are not using.
- **No warning ever appears for an AI-authorship trailer.** `python3` is required for
  the no-AI guard; when it is missing, the session prints one warning and the guard is
  disabled for that session rather than blocking silently.

## The ck-code mod

ck-code ships a **mod** — an in-process hooks module (`hooks/mod/register.tsx`, Claude Code
≥ 2.1.334) beside its shell hooks. It runs in every session that loads the plugin and, apart
from the cost guard, acts only in a ck-code project (the prompt router's adoption markers), found from the session's folder up to the repository's top, so a shell `cd` into a subfolder keeps it. Nothing in it is
load-bearing: it calls the same scripts the skills call, so under `--bare`, `--safe-mode`
or `disableAllHooks`, or on an older Claude Code, every skill still does the whole job.

| What | Where it shows | Notes |
|---|---|---|
| **Band above the prompt** | terminal, Desktop | `◆ ck-code ▰▰▰▰▰▰▰▱▱▱ 42/60 70% ▸ <story>`, the counts `4 ready · 13 blocked · 42 done`, then `→ /ck-code:track next` with **Run** (runs it), **Use** (fills the prompt, never sends it) and **Hide**; that action row folds away 8 s after a turn ends, leaving the progress line until the next turn. Refreshed after every turn from `ck-view.sh state` and `statusline.sh`; while Claude works, only the story and the task board. `/ck-band` toggles it, and the choice is kept. Outside the fullscreen layout (`/tui default`, tmux) no click reaches it: **ctrl+x tab** focuses it, then **r** (Run), **u** (Use) or **h** (Hide) |
| **Chat names** | Desktop, terminal | Names the chat after what it works on: `E02-S03 · Login form`, `Epic 02 · Payments`, `Fix · Cart total is wrong`, `Verify · Billing`, `Plan · …`. It follows the last `build`, `fix`, `verify`, `plan`, `design` or `spec` run; a bare `build` is named once its story has a branch. A name you typed is kept. No tokens. The `chat_titles` setting turns it off |
| **Summary panel** | terminal, Desktop | **Summary** on the band, or `/ck-summary [EE-SS \| NN]`: what this chat builds — status, description, acceptance criteria, steps and files of a story (its bug report first when it is a `bug`), or an epic's goals and stories — read from the plan files with no model turn. Esc or **Close** leaves it. With no panel to open, the command prints it |
| **Cheers** | toast | A toast when a story is done (`✦ 02-05 done — 43/60 (71%)`), and a bigger one when every story is (`★ Plan complete — 60/60 stories done!`) |
| **The ck look** | terminal | In a ck-code project, flat one-cell glyphs replace the default tool rows: `⌕` searches (Grep, Glob, WebSearch), `≡` reads, `✎` writes, `±` edits, `❯` shell, `⇣` fetches, `◈` agents, `✦` skills, `☐`/`▣` tasks, `⌁` MCP, each with what it is about and its state (`◌` running, `✓` done, `✗` failed). A folded run of reads and searches is one line (`✓ ≡ 3 · ⌕ 2 (ctrl+o)`); ctrl+o and `--verbose` still unfold it. The spinner and the turn's last line use workflow words (*Test-driving…*, *Shipped for 12s*). Desktop keeps its own rows. The `theme` setting turns it off |
| **Task board** | band | A story builder's own `TaskCreate`/`TaskUpdate` list lives in its sub-agent and never reached the session's task list. The mod mirrors it: one band line per running builder, `◈ Build 03-02 ▰▰▱▱ 2/4 ▸ Running the failing test`, gone once the builder ends. Claude 5 models offer the task tools only with `CLAUDE_CODE_ENABLE_TODO_TOOLS=1` in your `settings.json` `env`; without it the board stays empty |
| **Commands with no model turn** | everywhere | `/ck-status`, `/ck-next`, `/ck-progress` (`[_ck-code/tasks/<plan>]`), `/ck-waves <NN>`, `/ck-check` (`ck-doctor --quiet`): the script's output, printed at once — even mid-turn — at zero tokens of model output |
| **Agents pane** | terminal, Desktop | A progress header (`2 running · 3 done ▰▰▰▰▰▰▱▱▱▱`), then a live row per ck-code agent (build · qa · merge) with its elapsed time: a turning `◐` while it runs, a green `✓` or a red `✗` once it ends, and a builder's [progress](#per-agent-progress) (`5/8 63% · +214/-18`). Opens by itself when two story builders run at once in the fullscreen layout on a wide terminal (≥ 144 columns), never again once you close it, and never by itself on the main screen (`/tui default`), where it would sit inline above the prompt; `/ck-agents` opens it, or prints the rows where nothing draws. Press a row to open that agent's transcript in the main view. A status-line entry counts running and done agents |
| **Verify pane** | terminal, Desktop | `/ck-verify-pane [_ck-code/tasks/<plan>]`: the next three checklist items with **Pass**, **Skip**, **Steps** (shows the item's steps) and **Fail…** (fills `/ck-code:verify … failed:` so the skill takes your words and the fix hand-off). It opens with the keyboard on it, over the whole window in the fullscreen layout (Esc leaves): Tab walks the buttons, and **p**/**s**/**f**/**t** press the first item's Pass/Skip/Fail…/Steps, so it works with no click in `/tui default`. Records through `ck-checklist.sh`; commit with `/ck-code:verify` or `/ck-code:ship` |
| **Profile** | everywhere | `/ck-profile`: per ck-code skill, turns, wall time, tool calls, agents dispatched, the main loop's tokens (output and cache read) and the agents' tokens, over this project's last 200 turns. `/ck-profile reset` clears it |
| **Cost guard** | every project | Caps every model request and every subagent dispatch at `high` effort (`xhigh`/`max` become `high`); refuses a `fable` dispatch until you approve it in an `AskUserQuestion`, a workflow's agents included; gives an `Explore` or `claude-code-guide` dispatch with no `model:` `haiku`, and a `general-purpose` one `sonnet`, instead of your session model. Registered agents keep their own tier. The only part active outside a ck-code project — it is a spending rule, not a workflow rule |
| **Guards** | everywhere | Refuses a hand edit of `STORIES_INDEX.md`/`EPICS_INDEX.md` (generated views) and a model-run `git clean -x`/`-X` (it deletes `.env` and every gitignored file; `ck-reclaim` frees a worktree's build output safely). `! git clean …` typed by you is never refused. Fails open |
| **No AI attribution** | everywhere | The engine's commit and PR attribution text is dropped in a ck-code project ([`no-ai-references.md`](references/no-ai-references.md)), so there is nothing left for `no-ai-guard.sh` to catch |
| **Merged-PR watch** | toast + band | Every 5 minutes, `gh pr list --author @me --state merged`; a PR merged since the last look gets a toast and a band line pointing at `/ck-code:doctor --fix`. Silent without `gh` or a GitHub remote |
| **Story-id completion** | terminal | Typing `10-` in the prompt offers the plan's unfinished stories `10-01 Session assembler …` |
| **One command list** | everywhere | With ck-code-lite installed too, a ck-code project hides `ck-code-lite:*` from the typeahead, and a lite project hides `ck-code:*` but `migrate`, `guide` and `init`. A hidden command still runs when typed; the list follows a `migrate` or `design` that changes the project's kind |
| **Hand-off across `/clear`** | everywhere | The last `/ck-code:*` command run before a `/clear` is given to the next conversation once, within 6 hours |
| **Update check** | toast + band | When the marketplace serves a newer ck-code than the one loaded, one toast per new version and a band row until you update: `▸ ck-code 7.20.0 is out (you have 7.17.0) · /plugin update ck-code@ck-marketplace, then restart`. Checked at most every 6 hours (the answer is cached), never for a `--plugin-dir` checkout, and never under `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` or `CK_UPDATE_CHECK=off` |
| **Build-run notification** | terminal, Desktop | A desktop notification when a run of two or more story builders finishes (`Build run finished — 5/8 stories done`), needs you (a failed QA, a held story, a question: `Build run needs you — 2 still in progress`) or stops on an API error. Once per run; Desktop holds it 5 s and drops it if you are back first, a terminal follows your `preferredNotifChannel`. The `notify` setting turns it off |
| **Compaction at the right moment** | everywhere | Compacts between turns from 400K tokens, when a story or a wave run has finished or just before the prompt cache expires, and from 500K in any case; tells every compaction, the engine's own included, what to keep ([below](#when-the-session-is-compacted)) |
| **Next command in the empty prompt** | terminal | A new session's dim example line is the recommended next command |
| **What a push or a PR does** | terminal | One line above the permission prompt of a plain `git push` or `gh` write: `◆ ck-code · Opens a pull request on GitHub; it merges nothing.` A chained or piped command gets none |

Ten settings (in `/plugin` → ck-code → configure, or `pluginConfigs` in settings) turn
parts off or tune them: `guards`, `band`, `pr_watch`, `compact_after_waves`, `notify`, `cost_guard`, `theme`, `chat_titles`, `update_check`, all on by default, and `compact_at` (`500`, thousands of tokens). The rest costs nothing until
you use it. `--safe-mode` starts a session with no mod at all (and none of your other
customizations).

### When the session is compacted

Every request reads the whole context again, so spent detail is paid for on each call until a
compaction drops it. But a compaction loses detail too, so under 400K tokens (80 % of `compact_at`)
the mod never compacts. From there it does when the detail is already in the story files and git:

| Moment | When |
|---|---|
| **A story is finished** | a story was done (or planned) since the last compaction, and nothing is in progress |
| **A wave run is over** | two or more builders have ended with nothing left in progress |
| **The context is large** | past `compact_at` (500K by default), even with a story in progress or a question open |
| **The prompt cache is about to expire** | idle, with nothing in progress: compacting now reads the cache; the next prompt after the expiry would write the whole context again |

It never compacts under a running agent, after an interrupt or an error, or once you have typed the
next prompt. A question waiting for you holds a finished story's compaction until `compact_at`. On a
model whose window is smaller than that, only Claude Code's own auto-compact runs; it has its own
threshold (the `autoCompactWindow` setting) and can also run before the mod does. Every compaction is told to keep, word for word, the skill and phase,
the story, branch and worktree, your decisions, any open question, the last failing test and the
next step, and to name the files to read again before going on. `compact_after_waves` turns the
mod's own compactions off; what to keep is still said to the engine's.

Developing it: `claude --plugin-dir ./ck-code` hot-reloads the module on save;
`claude plugin validate ck-code` and `claude plugin test ck-code` check it offline
([`tests/README.md`](tests/README.md#mod-tests)).

## Status bar (opt-in, zero tokens)

`scripts/statusline.sh` renders ck-code state in the Claude Code status bar — the plan
you're in, the story you're on (derived from the git branch), and how far each has got:

```
ck-code password-reset 2/5 60% 2⚡ 1✗ · epic 01 auth 2/5 40% · ⚡ 01-03 Password reset flow 5/8 · → epic/01 · ⚙ 01-04, 02-01
```

The line reads **top-down, one level of the plan per segment**, each counted in the unit
below it and each narrower than the last — plan in epics, epic in stories, story in
criteria. Scanning left to right answers *which plan, which epic, which story, how far*
in that order, and no segment repeats what a wider one already said. **Percentages belong to
the plan and the epic only** — the two levels whose ratios summarise many rows; below
them the ratio's own numbers are small enough to read directly.

- **Plan** `password-reset 2/5 60% 2⚡ 1✗` — the plan the branch belongs to, its
  **epics** done / total, and its open (`⚡`) and bug (`✗`) stories. The plan folder's date
  stamp (and the `feature-` prefix older plan folders carry) are dropped; an epic counts as done when every story in it is.
  The percentage is story-weighted, so it moves between epics instead of jumping in fifths.
- **Epic** `epic 01 auth 2/5 40%` — the epic in context, by number and name, counted in
  **stories**.
- **Story** `⚡ 01-03 Password reset flow 5/8` — the story you're on, read from the branch
  name (`story/<EE>-<SS>-…` or `fix/…`), counted in **acceptance criteria**. On an
  `epic/<NN>-…` branch — where an `integration: epic|plan` session sits while its stories
  are built — the epic's own open story is resolved from the index instead (in progress
  before bug). With no story in play the segment is simply absent: this line says where you
  *are*, and `/ck-code:track next` is what recommends where to go. Glyphs: `⚡` in progress ·
  `✓` done · `○` todo · `✗` bug.
- **Target** `→ epic/01` — where a finished story merges, shown only when the plan's
  `integration` is `epic` or `plan` (the `story` default merges to the default branch,
  which everyone already assumes). `→ plan` is appended at `plan` level, and on the epic
  branch itself only that promotion target is shown — naming the branch you are on is noise.
- **Live work** `⚙ 01-04, 02-01` — every story a worktree is building right now, sorted by
  id. Named rather than counted: `2 wt` says work is happening somewhere, the ids say which
  stories are moving. The session's own checkout is excluded — its story is the segment just
  before — and only `story/`/`fix/` worktrees count, since a checkout parked on an epic branch
  is somewhere you work, not something running. `+N` marks worktrees whose branch carries no
  story id (`⚙ 1 wt` when none can be named), so the segment never under-reports what is
  checked out.

**One colour per role, identical at every level** — dim for structure (the `ck-code` mark,
the `epic` / `⚙` labels, separators) and for every percentage, cyan for identity
(plan, epic, story id and title, merge target, worktree ids), green for every done /
total ratio, and yellow or red for status alone (`⚡` open, `✗` bug, and the story glyph).
Colour says what *kind* of value you are looking at, never which level it came from — the
level is already carried by position — so the eye learns the line once instead of once per
segment, and the only thing that interrupts a scan is a real status.

**The branch picks the plan, never the directory alone.** A multi-repo project, whose
code repo sits under the repo that owns `_ck-code/tasks/`, may check out a code repo carrying a
stale plan of its own. Every
ancestor holding a plan is a candidate; the one the branch confirms (matching epic slug, or
a story id backed by the branch slug) wins, and all counts are then scoped to it. A branch
naming work no visible plan owns renders **nothing** — a confident wrong number is worse
than an empty status bar.

With no ck-code branch to go on (`main`, a detached HEAD) there is no one plan to
report, so an idle session falls back to project-wide story counts: `ck-code 12/20 60% 2⚡`.
Only `awk` and `git` are required; the whole line costs ~50ms to draw, and a fan-out now adds
nothing beyond one `git worktree list` — the per-worktree story-file reads are gone.

### Per-agent progress

Claude Code 2.1.323 removed the `subagentStatusLine` setting, so a builder's progress now
shows on its row in the mod's agents pane (`/ck-agents`), read by `scripts/agent-progress.sh`
about every 9 seconds while builders run:

```
◐ build  4m12s story-02-01 · 5/8 63% · +214/-18
```

`5/8 63%` is that story's acceptance criteria, counted in the agent's own worktree copy of
the story (found by its `id:`, since a worktree carries no view); `+214/-18` is its
diff against the branch the fan-out was cut from. **A row with no diff field has written no
code** — the failure `build` P5 otherwise only catches after the agent claims success.

The row resolves its story the same way the status bar does: the agent's own branch slug
decides which plan's `02-01` is meant, and plans above the worktree are searched too, so a
multi-repo layout (or a stale `_ck-code/tasks/` beside the code) cannot substitute another plan's
story — and with it, another plan's progress.

A percentage can only ever mean "boxes ticked": criteria are the sole progress signal with
a denominator, and the implementing agent ticks them as it goes, so read it as direction,
not as a measurement.

**It costs nothing.** The status bar is drawn by the terminal, never by the model, so
progress stays visible without spending output tokens or filling the context window —
which is exactly why ck-code keeps its *printed* per-phase output to one line each.

Claude Code only reads `statusLine` from user or project settings, never from a plugin,
so this one is opt-in:

```bash
CK=$(find ~/.claude/plugins -type d -name ck-code | head -1)

"$CK"/scripts/statusline.sh --install              # ~/.claude/settings.json
"$CK"/scripts/statusline.sh --install --project    # .claude/settings.json
"$CK"/scripts/statusline.sh --install --force      # replace an existing statusLine
```

Install writes an absolute path, keeps every other setting, and backs the file up;
without `--force` it refuses to overwrite a `statusLine` you already have. It sets
`refreshInterval: 5` so `/ck-code:build` PARALLEL MODE worktrees show up while the
main session is idle.

Already have a status line? Pipe the same stdin JSON into the script and interpolate its
output as one segment — it prints nothing outside a ck-code project, so the segment simply
disappears. Outside a ck-code project, or before `plan` has generated an index, it stays
silent. `jq` is optional and only `--install` requires it.

## Quick start — first-time setup in a new project

```bash
/ck-code:spec     docs/notes.md            # 1. (Optional) stakeholder-ready feature spec
/ck-code:design                            # 2. Architecture docs (finds the spec spec just wrote)
/ck-code:team                              # 3. Create project-tailored experts + guides
/ck-code:plan                              # 4. Epics and stories; asks the integration level once
/ck-code:plan --publish                    # 5. (Optional) push the plan to GitHub Issues
/ck-code:track    next                     # 6. Find the first story to implement
/ck-code:build                             # 7. Start building (TDD + QA)
/ck-code:ship                              # 8. Commit, PR, close Issue
```

Each step offers the next one as a single question, so after `spec` you normally answer
"Run it" four times rather than typing these commands. Not sure what to run? `/ck-code:guide` recommends the next step from project state,
`/ck-code:guide "add a login screen"` routes a plain-language task to the right skill, and
`/ck-code:guide --command build` prints a command's syntax.

## Quick start — an existing codebase

```bash
/ck-code:init                              # 1. Dependencies, stamp, guard + architecture docs read off the code
/ck-code:team                              # 2. Experts + guides from those docs
/ck-code:design "new feature"              # 3. New work as usual (or /ck-code:plan --quick)
```

`init` writes no spec. It checks the tools ck-code needs (installing none of them), stamps
`_ck-code/tasks/VERSION.md` and installs the committed guard. It then inventories the project's own
docs (README, `docs/`, ADRs, OpenAPI files, schemas), confirms a feature list with you, and
writes `_ck-code/docs/architecture/` as built, one feature doc per feature, in parallel from three
features up. Those docs carry `design: built`, so `plan` never re-plans code that already
exists. On a repo with no code yet, `init` only sets up the dependencies and hands off to
`spec`. `init --deps-only` re-checks the dependencies on any project.

## The full workflow

```
/ck-code:spec  →  /ck-code:design  →  /ck-code:team  →  /ck-code:plan  →  /ck-code:plan --publish  →  /ck-code:track
  (optional)                                                                                 ↓
                                                                              /ck-code:build  →  /ck-code:ship
                                                                                         ↑
                              /ck-code:fix  (diagnose bug → bug status)  ─────────────────┘
                              (easy fix auto-runs build; complex hands off to build)
```

| Skill | Purpose | Input | Output |
| --- | --- | --- | --- |
| `/ck-code:init` | Bring ck-code into a project: check its tool dependencies, stamp the layout, install the committed guard; on an existing codebase, inventory the project's docs and write the architecture docs as built (`design: built`, no spec) | optional `--deps-only` | `_ck-code/tasks/VERSION.md`, `.claude/`, `_ck-code/docs/architecture/` |
| `/ck-code:spec` | Generate a stakeholder-ready feature spec for review (descriptive, no code/jargon); CREATE + ADJUST modes; offers design-first on a UI project and writes the Claude Design brief | feature description or notes file | `_ck-code/docs/specs/<date>_<slug>/spec.md` and/or GitHub issue |
| `/ck-code:design` | Refine a spec into feature-scoped architecture docs (one self-contained doc per feature + `_shared.md`); with no argument it picks up the spec marked ready for design; also `sync`/`optimize` maintenance modes, `ds [url]` to link a Claude Design project or Figma file (`ds figma` to draw the brief in Figma, `ds preview` to browse the cache), and `replicate <url|app|cli cmd|path>` to copy an existing app into a `REPLICA.md` spec and design from it. In New Project Mode it offers design-first and writes the Claude Design brief when no spec did. A tech-stack change hands off to `team --refresh` | spec file (optional) | `_ck-code/docs/architecture/` |
| `/ck-code:team` | Derive per-project expert + guide skills from the architecture (depth `--basic`/`--standard`/`--max`); offers house-rules capture inline (`--conventions` re-runs it alone); `--refresh` regenerates only the skills a stack change made stale — in the docs, or in the code (package migration, major bump) — after one approval, `--regenerate` all of them; `--workflow` runs the big fan-outs as resumable scripted workflows; never overwrites protected skills or `MANUAL` blocks | `_ck-code/docs/architecture/` | `.claude/skills/expert-*/`, `.claude/skills/guide-*/` |
| `/ck-code:plan` | Create epics ordered demo-first (the first epic makes the app runnable over fixture seams, every later epic is demoable on merge), single-dispatch S/M stories a human verifies through the surface, a mandatory final Integration & E2E epic, and a roadmap. Asks the plan's **integration level** once — a PR per story, per epic, or one for the plan. `--quick [brief] [--epic NN]` adds one small story and hands it to `build`; `--publish [--mode plan\|epics\|stories]` pushes the plan to GitHub Issues and stores every issue number in frontmatter | spec or feature doc (optional) | `_ck-code/tasks/YYYY-MM-DD_<slug>/` with an `OVERVIEW.md` record |
| `/ck-code:build` | Implement stories (TDD + QA), each built by a sub-agent so the main context stays small: one on its own branch, several at once in parallel worktrees (story IDs), or a whole epic in dependency-ordered waves (`--epic NN`), unattended with `--auto`; a cosmetic `S` story takes the lighter **QUICK** route (`--full` refuses it); a `bug`-status story runs in **Bug-Fix Mode**. No e2e run ever opens a window in front of you. Derives the base branch from the plan's integration level and shows it before cutting, records every file a story touched in its `files:`, and hands a finished parallel epic to `ship --promote` | story file (optional `--quick`/`--full`) / story IDs / `--epic NN`, optional `--auto` | source code + tests; story frontmatter; in PARALLEL MODE a branch per story plus a conflict report for waves of ≥ 2 |
| `/ck-code:fix` | Diagnose a bug tied to a story, write a failing test + Fix Plan, flip it to `bug` — then auto-run `build` for an easy fix or hand off when complex. Never writes the source fix itself | story file (optional) | failing test + Bug Report + `bug` status → `build` |
| `/ck-code:verify` | Whole-feature testing, by hand or automatic: builds one checklist from every story's human check plus the feature doc's cross-story flows, walks you through it a few items at a time, and records each result. A pass ticks the story's human-check box; an issue is recorded in your words and handed to `fix` with the right story. The checklist is optional and lives beside the stories, each item a file with YAML frontmatter written only by `ck-checklist`, grouped in a folder per epic like the stories; the session is saved, so re-running — even in a new chat — resumes at the next item; `--all` retests every item, passed ones included; `--recheck` resets the whole checklist (passes inherited from ticked story checks too) so you retest from step 1, previous results kept as history; `--auto` has Claude start the app and test everything itself — scripts, API calls and data by command, the screens in a headless browser (`ck-browse`) — record every issue, then fix each one through `fix` and `build` and retest, up to three rounds, with no question and nothing pushed; it leaves you only what needs a person (taste, a real device, 2FA, a real payment) and issues that need a decision; and `ship --promote` warns while items are open | `[_ck-code/tasks/<plan>]` / `--epic NN` / `<feature name>`, plus `--all` or `--recheck`, and `--auto` | `_ck-code/tasks/<plan>/CHECKLIST.md` + `checklist/` (committed), ticked human checks |
| `/ck-code:ship` | Commit, PR, update GitHub Issues, after one confirmation that shows the files, the message and the PR target together (likely secrets are never staged). Honours the plan's integration level — a PR per story, per epic, or one for the plan — and `--promote` opens the epic or plan PR when a rollup completes (a plan PR stays a draft until every epic is merged). Reconciles merged PRs before staging and generates the `Closes` footer from frontmatter | story file (optional) | commit + PR + issue updates |
| `/ck-code:release` | Publish a new version the way the project does it: follows `docs/RELEASE.md` (drafted from the project's facts on the first run), bumps every version file and the changelog in a release PR, asks you to merge it (it never merges a PR itself), tags the merge commit, starts the build where it really runs (on the tag, or a dispatch in a public build repo) and watches it in the background. Lessons from other projects on this machine (`~/.claude/ck-lessons.md`) are applied when they match | `X.Y.Z` or `patch`/`minor`/`major` (optional) | release PR + tag + verified release |
| `/ck-code:track` | Progress dashboard + `next` ready-story finder (reads the generated indexes) | — | status, next story, completion % |
| `/ck-code:guide` | Router: no arg → next step from state; free text → best-fit skill; `--command <name>` → syntax (read-only, recommends only) | plain-language task / `--command` | recommended command + prerequisite + next step |
| `/ck-code:migrate` | Upgrade a v7 **or ck-code-lite** project to the v8 layout: previews the tested `ck-migrate` conversion, asks once, lands one revertable commit | — | converted project (one commit) |
| `/ck-code:explain` | Explain what was just implemented + manual verification steps; a free-text feature request explains that feature and gives a full manual test guide; `--epic NN` explains that epic's goal and the goal of every story in it | `[file-or-concept]` / `<feature description>` / `--epic NN` | walkthrough + verification steps, feature + test guide, or epic + story goals |
| `/ck-code:report` | Report a bug in ck-code itself — a skill, script, hook or the band doing the wrong thing. Drafts a GitHub issue on this repo with home paths, project names, emails and tokens scrubbed, finds an existing report first, and files only after your one yes (`gh` not signed in → a saved draft and a prefilled link). A crash in ck-code's own scripts is spotted by a `PostToolUse` hook and handed to it automatically (`--auto <signature>`) | what you saw (optional) | a GitHub issue, or a comment on the existing one |
| `/ck-code:doctor` | Health report — layout stamp (older, newer, or an unmet `requires:`), story frontmatter that will not parse, committed or stale views, unresolvable `blocked_by` ids, feature-doc slug drift, stale or invalid team skills, orphan epic branches, board mapping, the ck-code-required guard. `--fix` reconciles delivery, the board and GitHub Issues in one pass (with or without a board), confirms any unproven direct merge, and commits the story files | `[_ck-code/tasks/<slug>] [--quiet] [--fix]` | findings + fixes; with `--fix`, one bookkeeping commit |
| `/ck-code:config` | Project settings in `_ck-code/tasks/SETTINGS.md` — GitHub issue tracking on or off, the trunk branch every PR targets, the GitHub Projects board (create, adopt, re-map, reorder), a plan's integration level, and whether build asks about expert skills | `show` / `board` / `trunk <branch>` / `integration <plan> <level>` / `experts ask\|none` / `on` / `off` | `_ck-code/tasks/SETTINGS.md`, the plan record, board mapping |

### Releases that follow the project's own process

`release` publishes a version the way **this project** does it. The steps are written once in
`docs/RELEASE.md`: which files carry the version, where the release PR goes (you merge it), where the build
runs, and how to check what was published. The first run drafts that recipe from facts it
gathers in one call and shows it for approval. Every later release follows it without asking,
except for one version question. A step only you can do, such as a merge, a secret or a store
upload, is asked and then checked, never waited on in silence. Running `release` again resumes
a release that stopped half way.

A project whose private repo has run out of Actions minutes, with installers built in a public
repo started by hand, is handled: the tag is pushed, the public workflow is dispatched, and its
build is watched in the background down to one result line. What one project learns is kept as a
one-line lesson in `~/.claude/ck-lessons.md`, which every project on the machine and both ck
plugins read. A lesson is printed only when it matches the project's facts or the error at hand,
so it costs nothing until it applies.
The build reuses them too: when a QA command fails, `ck-qa` prints up to three lessons whose
error matches the log, and a failure fixed in the environment (a missing browser, a busy port,
a stopped service) rather than the code is recorded with `ck-release learn`, so the next project
skips that debugging.

## Hand-offs — one click, never a retype

Every arrow in the diagram above is a **hand-off**, and every hand-off asks you exactly
once. You decide whether it happens; what you don't do is retype the command.

Before, saying yes to "next, run build" meant reading the path out of the output and typing
`/ck-code:build _ck-code/tasks/2026-07-11_auth/stories/03-login.md` by hand — then approving a
permission prompt on top. Now it is a single question with the path already filled in:

```
→ [fix → build] /ck-code:build _ck-code/tasks/2026-07-11_auth/stories/03-login.md
  reason: fix plan recorded, story at status: bug

  Run it            takes the reproduction test RED → GREEN per the recorded Fix Plan
  Skip              the story stays at status: bug; run it later
  Change arguments  same skill, different story or flags
```

Three things this guarantees:

- **Skip is always safe.** A skill reaches a valid, resumable state *before* it offers a
  hand-off, so declining never leaves the project half-done.
- **Chains cannot run away.** Maximum depth 5 (enough for spec → design → team → plan →
  publish), and a skill may never invoke one already on
  the chain — so `fix → build → fix` is structurally impossible, not merely discouraged.
- **Read-only stays read-only.** `guide`, `track`, `explain` and `doctor` run with no
  write tools (`doctor --fix` writes only through the ck-code scripts and `git`). They never launch anything themselves; they end with a
  `NEXT:` line the session offers you as the same one-click run.

The biggest win is the version gate. An older project used to cost *two* retypes — type
`/ck-code:migrate`, then retype your original command from memory once it finished. It now
offers migration once and resumes what you were doing, with the arguments you already gave.
A ck-code-lite project (`_ck-code-lite/tasks/PLAN.md`, no stamp) is the exception: that usually means
the wrong plugin was typed, so a ck-code skill with a lite counterpart runs it for you
(`/ck-code:build T-03` → `/ck-code-lite:build T-03`, `ship` → `ship`, `spec`/`plan`/`init`/`fix`
→ `start`, `design ds <url>` → `design <url>`) and never offers migration. The rest
(`explain`, `guide`, `track`, `verify`, `doctor`, `config`, `team`) stop with a ⛔ wrong-plugin
warning. Converting stays your own explicit `/ck-code:migrate`.

The full contract lives in [`references/skill-invocation.md`](references/skill-invocation.md);
which hand-offs exist is the invocation matrix in
[`references/workflow-map.md`](references/workflow-map.md).

## Why ck-code?

If you've used Claude Code on a real project, you've felt the friction: the AI works at file-level but humans plan at architecture-level, and the two drift apart. Specs go stale. Stories get re-implemented. Tests are skipped under deadline pressure.

ck-code closes that gap. The architecture docs, the story plan, the expert skills, and the implementation are all generated from the same spec — and the build loop refuses to ship code without a failing test, a SOLID check, and an explicit story status update. That status lives in exactly one place, so the plan you read is always the plan that's true.

## Layout

```
ck-code/
├── .claude-plugin/
│   ├── plugin.json
│   └── marketplace.json
├── agents/                        # ck-code-specific subagents
│   ├── qa-validator.md
│   ├── conflict-analyzer.md
│   ├── context-scout.md           # haiku: finds the code a task touches, returns file:line
│   ├── researcher.md              # haiku: versions, idioms, docs — sourced answers
│   └── story-implementer.md
├── references/                    # cross-skill shared contracts (version gate, data model,
│                                  # skill detection, subagent fan-out, QA, workflow map, …)
├── hooks/
│   ├── hooks.json                 # SessionStart + PostToolUse(format) + the mod's module
│   └── mod/                       # the mod: register.tsx (hooks, band, panes, commands) + logic.ts (pure rules)
├── types/index.d.ts               # the mod's $.state contract
├── CHANGELOG.md
├── bin/                           # added to the Bash tool's PATH while the plugin is enabled
│   ├── ck-index                   # → scripts/ck-index.sh   (skills call the bare command)
│   ├── ck-view                    # → scripts/ck-view.sh
│   ├── ck-stamp                   # → scripts/ck-stamp.sh
│   ├── ck-story                   # → scripts/ck-story.sh
│   ├── ck-doctor                  # → scripts/ck-doctor.sh
│   ├── ck-issues                  # → scripts/ck-issues.sh
│   ├── ck-project                 # → scripts/ck-project.sh
│   ├── ck-plan                    # → scripts/ck-plan.sh
│   ├── ck-epic                    # → scripts/ck-epic.sh
│   ├── ck-checklist               # → scripts/ck-checklist.sh
│   ├── ck-affected                # → scripts/ck-affected.sh
│   ├── ck-qa                      # → scripts/ck-qa.sh
│   ├── ck-reclaim                 # → scripts/ck-reclaim.sh
│   ├── ck-worktree                # → scripts/ck-worktree.sh
│   ├── ck-sub                     # → scripts/ck-sub.sh
│   ├── ck-report                  # → scripts/ck-report.sh
│   ├── ck-team                    # → scripts/ck-team.sh
│   ├── ck-migrate                 # → scripts/ck-migrate.sh
│   └── ck-bootstrap               # → scripts/ck-bootstrap.sh
├── workflows/                     # registered Workflow scripts, invoked by name (resumable)
│   ├── team-research.js           # /ck-code:team --workflow, Phase 1.6a
│   └── team-generate.js           # /ck-code:team --workflow, Phase 3.1
├── scripts/
│   ├── lib/ck-common.sh           # the one implementation of every shared rule (sourced)
│   ├── ck-index.sh                # regenerate the views from story frontmatter
│   ├── ck-stamp.sh                # the layout stamp, plan markers and trunk skills inject at load time
│   ├── ck-view.sh                 # render the dashboards / state / wave plan (zero model tokens)
│   ├── ck-story.sh                # set story state + regenerate + sync, in one call
│   ├── ck-doctor.sh               # read-only project health check (/ck-code:doctor)
│   ├── ck-issues.sh               # publish a plan to GitHub Issues (plan --publish)
│   ├── ck-project.sh              # reconcile delivery, the board and GitHub Issues
│   ├── ck-plan.sh                 # read and set a plan's OVERVIEW.md record
│   ├── ck-epic.sh                 # epic/story numbers unique across branches and clones (remote reservations)
│   ├── ck-checklist.sh            # a plan's manual-test checklist: items, answers, session
│   ├── ck-affected.sh             # the areas and tests a diff can reach (import and #include trace, workspace areas, .ck-test-areas)
│   ├── ck-qa.sh                   # run QA commands once per code state, or in the background lane (start, gate)
│   ├── ck-reclaim.sh              # free a kept worktree's build output (target/, node_modules/…), keep its source
│   ├── ck-worktree.sh             # lift Claude Code's agent lock, sweep merged agent worktrees, fill submodules
│   ├── ck-sub.sh                  # land a desktop sub-session's work, prove it is safe to archive
│   ├── ck-report.sh               # bug reporter: crash hook, scrub, dedupe, file (identical in all three plugins)
│   ├── ck-team.sh                 # the team-skill refresh contract (SOURCES digest)
│   ├── ck-migrate.sh              # deterministic v7 → v8 conversion
│   ├── ck-bootstrap.sh            # the committed ck-code-required guard
│   ├── session-start.sh           # SessionStart hook (reload skills, views, layout check, status)
│   ├── format.sh                  # PostToolUse auto-format (config-gated)
│   ├── no-ai-guard.sh             # PreToolUse guard: blocks AI trailers in commits/PRs
│   ├── statusline.sh              # opt-in status bar: active story + plan counts
│   └── agent-progress.sh          # a live builder's ticked criteria and diff, for the agents pane
├── skills/
│   ├── init/                      # adopt a project: dependencies + as-built architecture
│   ├── spec/                      # stakeholder-ready feature spec (create + adjust)
│   ├── design/                    # spec → feature-scoped architecture docs (+ optimize/sync)
│   ├── team/                      # derive per-project experts + guides (+ conventions)
│   ├── plan/                      # architecture → epics/stories (+ --quick, --publish)
│   ├── build/                     # TDD story implementation (single, parallel, waves — always sub-agents)
│   ├── fix/                       # bug triage → hands off to build
│   ├── verify/                    # whole-feature manual test checklist → fix on issues
│   ├── ship/                      # commit + PR + Issue updates (+ --promote)
│   ├── track/                     # progress dashboard
│   ├── guide/                     # state/intent/command router
│   ├── migrate/                   # v7 and ck-code-lite projects → v8
│   ├── doctor/                    # project health report (+ --fix reconciliation)
│   ├── report/                    # report a ck-code bug as a scrubbed GitHub issue
│   ├── config/                    # _ck-code/tasks/SETTINGS.md, board, integration level
│   └── explain/                   # post-implementation walkthrough
├── tests/                         # smoke.sh (scripts, CI) + evals.sh (skill routing, local)
└── README.md
```

Each skill folder is self-contained: the main `SKILL.md` is the entry point, and any bulky templates or examples live in a `references/` subfolder that loads on demand.

## Per-feature spec folder

```
_ck-code/docs/specs/YYYY-MM-DD_<slug>/
├── spec.md                # Stakeholder-friendly spec (from /ck-code:spec)
├── design-brief.md        # Optional — paste into claude.ai/design to build the design system
└── .metadata.json         # Canonical: eleven keys, fixed order, closed set
                           # (linkedDesign points at _ck-code/docs/architecture/features/<slug>/ after a design pass;
                           #  designSystem tracks the Claude Design link across sessions)
```

`/ck-code:spec` creates these on first run and re-uses them on subsequent invocations to
apply adjustments — keeping the local file and the linked GitHub issue in sync.
`.metadata.json` is generated to one fixed shape every run; `/ck-code:doctor` reports any
file that has drifted from it.

## Compatibility

> **v8 — breaking (layout).** The generated views leave git and regenerate from
> frontmatter; `FEATURE_INDEX.md` is now `EPICS_INDEX.md`. Each plan carries an
> `OVERVIEW.md` record holding its integration level (`story`, `epic` or `plan`, which
> replaces `feature`), branch, PR and issue. `_ck-code/tasks/VERSION.md` is stable
> (`layout: v8`, `requires: ck-code >= 7.36.0`). `/ck-code:sync` became
> `/ck-code:doctor --fix`, `ship --to-issues` became `plan --publish`, and
> `ship --integration` became `config integration`. `/ck-code:migrate` converts a v7
> project in one commit (see [Upgrading to v8](#upgrading-to-v8)).
>
> Earlier breaking releases (v6 and older) are converted only by ck-code 7.36.x. The details are in `CHANGELOG.md`.

- **Claude Code** — required (CLI, IDE extension, or desktop app). **ck-code 7.35.0 is built
  and tested against Claude Code 2.1.337** (checked 2026-12-11). Its newest version-gated
  features, and the release each first appeared in:

  | Feature | Used by | Claude Code |
  |---|---|---|
  | Code Mode (`REPL` in an agent's `tools`) | `context-scout`, `researcher`, `qa-validator`, `conflict-analyzer` | 2.1.327 |
  | `engines` in `plugin.json` | the plugin asks for Claude Code ≥ 2.1.334 | 2.1.323 |
  | Mod `turn.step` effort rewrite | the cost guard's effort cap | 2.1.299 or earlier |
  | Mods (`modules` in `hooks/hooks.json`) | the ck-code mod: prompt router, band, panes, commands, guards | 2.1.287 |
  | `omitClaudeMd` agent field | `conflict-analyzer` | 2.1.271 |
  | `AGENTS.md` as the project instructions file | `spec`, `team` | 2.1.277 |
  | `experimental.cacheTtl` agent field | all three agents | 2.1.248 |
  | `background` with `context: fork` | `track`, `guide`, `explain`, `doctor` | 2.1.218 |
  | `userConfig` fixed `options` | the three model-tier settings | 2.1.271 |
  | `.worktreeinclude` (project file, optional) | `build` PARALLEL MODE worktrees | 2.1.280 or earlier |
  | `/goal` (recommended, user-typed) | `build` NEXT | 2.1.139 |

  **Code Mode** (experimental, opt-in, terminal only): needs 2.1.327 with ck-code enabled, because
  2.1.323 to 2.1.326 refuse to start Code Mode beside a mod that hooks tool calls. The guards and
  the formatter match the usual tool names, which calls made from a script carry too. Built to
  Claude Code's documented contract; not yet exercised in a live Code Mode build.

  On an older release, update with `claude update`. The Claude Code version each release was
  checked against is recorded here and in the `CHANGELOG.md` entry that raised it.
- **gh CLI** — required for `plan --publish`, the GitHub side of `ship` and `doctor --fix`, and the board
- **git** — required for `build` PARALLEL MODE (uses worktrees)
- **[context7](https://context7.com)** — recommended for `team`, `design`, `plan`, and `build` to fetch up-to-date framework documentation. Either the MCP server or the `ctx7` CLI (`npx -y ctx7 setup`) works.

## Contributing

Issues and pull requests welcome at [github.com/ckandrinirina/ck-code](https://github.com/ckandrinirina/ck-code). If you use the plugin and find a rough edge, please open an issue describing your project type and the command that misfired — concrete examples make the workflow better for everyone.

## License

Proprietary © 2026 ckandrinirina. All rights reserved. Free to install and use; modifying, forking for redistribution or republishing needs written permission. See [LICENSE](LICENSE). Versions released before this license remain under MIT.

## Keywords

Claude Code plugin · spec-driven development · AI coding workflow · TDD with AI · automated architecture documentation · GitHub Issues integration for AI · parallel AI agent builds · Claude agent skills · context7 best practices · AI-assisted software engineering
