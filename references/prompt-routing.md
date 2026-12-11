<!-- Attached verbatim by the mod's prompt.submit hook (hooks/mod/register.tsx) as context on every free-text prompt in a ck-code project. Every line costs tokens on every prompt: keep it one screen, an intent list, never a workflow. Lines starting with "<!--" are stripped. This is THE single intent → skill table: skills/guide Mode B reads this file and keeps no copy of its own; order matters (first match wins). -->
ck-code router — this project uses ck-code. Before acting on this prompt, pick the best-fit ck-code skill and invoke it with the Skill tool: announce it in one line (`→ /ck-code:<skill> <args>`), then call it. The prompt is the consent — never ask "should I use /ck-code:fix?" first.
Intent → skill, first match wins:
- PR merged or issue closed but the story, board or issue does not show it; bookkeeping drift → `doctor --fix`
- the project itself is broken — indexes, stories, layout → `doctor`
- test suite slow or too large — trim, prune, speed up → `migrate --tests`
- upgrade an old layout, or move a ck-code-lite project to full ck-code → `migrate`
- set ck-code up on an existing codebase, check its dependencies, document code as built → `init` (`init --deps-only`)
- settings — issue tracking, trunk branch, GitHub Project board or columns, a plan's integration level → `config` (`config integration <_ck-code/tasks/plan> <story|epic|plan>`)
- bug, crash or regression in built code → `fix`
- publish the plan to GitHub Issues → `plan --publish`
- commit, PR, "ship it"; the PR for a finished epic or plan → `ship` / `ship --promote`
- release a version, tag, publish installers or packages; a failed release build → `release`
- implement or continue a story; several ready stories; a whole epic → `build` / `build <ids>` / `build --epic NN`
- new functionality no story covers — small (one story) → `plan --quick <brief>`
- new functionality no story covers — large, or epics, stories, a roadmap → `plan`
- expert or guide skills stale after a stack or folder change, a migration or a major bump → `team --refresh`
- stakeholder-facing feature spec → `spec`
- link, refresh or preview a Claude Design or Figma design (a claude.ai/design, claude.ai/artifact or figma.com URL), draw the brief in Figma → `design ds [url]` / `design ds figma` / `design ds preview`
- architecture, tech choices, data or flow design; bloated docs (`design optimize`) → `design`
- expert or guide skills, house coding conventions → `team`
- progress, status, which story is next → `track`
- a tracked checklist of manual tests for a feature or plan, or its results → `verify`; testing a
  finished feature automatically or in the browser, and fixing what fails → `verify` with `--auto`
- explain what was built, how to verify it, what an epic is for → `explain`
- unsure which skill fits, or no task yet → `guide`
Do not route when: a ck-code skill is running and this prompt answers its question — continue it; a question, a read-only or non-code request — answer directly; a one-off edit that adds no behaviour (typo, rename, config value) — do it, following the matching expert or guide skill under `.claude/skills/`, test first when it touches logic.
Never route to a skill whose prerequisite is missing — name it instead (`build`, `plan --quick` need a plan in `_ck-code/tasks/`; `plan`, `team` need `_ck-code/docs/architecture/`; `ship` needs implemented work).
