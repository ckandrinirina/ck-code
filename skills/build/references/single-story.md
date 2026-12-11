# Single-Story Dispatch and the QUICK Route

Read **only** for a build of exactly one story (an explicit path, a lone 1.2 pick, a
`/ck-code:fix` or `/ck-code:plan --quick` hand-off), after Phase 1 in [SKILL.md](../SKILL.md). Two or
more stories read [parallel-mode.md](parallel-mode.md) instead. 3.5, 8.5 and 8.7 stay in SKILL.md.

## SINGLE-STORY DISPATCH

One story, from any entry point — an explicit path, a single 1.2 pick, a `/ck-code:fix`
AUTO-BUILD, a `/ck-code:plan --quick` hand-off. This context ran Phase 1 (1.1–1.6) and now
**decides, verifies and gates**; one `ck-code:story-implementer` agent runs the
[story cycle](../SKILL.md#the-story-cycle-phases-1786) delegated, on the story's own branch. Its source reads, TDD loop and suite output stay in
its context and are discarded on return; this one sees only the verdict. It is PARALLEL MODE's
solo dispatch with a story branch in place of `$TARGET`, so the level is never switched — at
level `story` the branch still ships its own PR into `<trunk>`.

**Fallback, the only inline path:** when this context has no `Agent` tool (this `build` is
itself running inside a sub-agent), `Read` [story-cycle.md](story-cycle.md) and run
it here, as its **Inline fallback** line says. Never fall back for any other reason.

**S1 — Clean start.** `git status --porcelain`. Uncommitted paths are allowed only under
`_ck-code/tasks/` (the story file — 1.6's flip, or a story `plan --quick` just wrote), ck-code's own
guard (`.claude/ck-code-required.sh`, `.claude/settings.json` — `ck-bootstrap` writes them and
never commits) and, in Bug-Fix Mode, the reproduction test the Bug Report names (`fix` leaves
it for build to commit). Any other dirty path stops the run — list the paths and ask the user
to commit or stash them; the integrity gate (S5) needs a tree only the agent changes.

In the same call, `ck-qa gate --base <trunk>`: `RED` or `UNCHECKED` is work an earlier session left
([qa-lane.md § The gate](../../../references/qa-lane.md#the-gate)). And `ck-headless`. Its `FOREGROUND` lines go into the dispatch prompt as
`Background:`, and the builder converts them first, without asking
([background-tests.md](../../../references/background-tests.md)). `ck-headless: OK` adds nothing.

Also `ck-heavy detect && ck-heavy list`, in each code repository the story's `files:` touch: the
suites become the dispatch's `Heavy:` lines, and `CANDIDATE` lines become S2's question
([heavy-tests.md](../../../references/heavy-tests.md#undeclared-suites-once-per-repository-before-the-first-dispatch)).

**S2 — Route, then one question.** Fix the route first ([QUICK ROUTE](#quick-route)) and
announce it in one line. Then resolve the base exactly as [Phase 3.5](../SKILL.md#35-base-branch--confirm-plan--base-branch-single-gate) does (same batched call,
`resolve_base`, same four signals, same level rule — an objection to the derived base is a
level change: name `/ck-code:config integration` and stop). Then **one `AskUserQuestion`, at
most 4 questions** — the agent cannot ask anything, so everything is settled here:

- **Where the work lands** — the [3.5 option table](../SKILL.md#35-base-branch--confirm-plan--base-branch-single-gate), with **Cancel** in place of *Adjust plan*.
  There is no plan to confirm: the agent plans at Phase 3 itself, as in PARALLEL MODE.
- **Team gate** — QUICK never asks it. Otherwise, when no `expert-*`/`guide-*` skill exists and `_ck-code/tasks/SETTINGS.md` does not say
  `experts: none` (the three options of [team-gate.md](../../../references/team-gate.md)).
- **Criteria ambiguity** (Story Mode) — only a genuinely vague acceptance criterion; the
  answer goes into the dispatch prompt.
- **Design pending** — a UI story while the Claude Design link is still pending: the question
  and its three answers from [`design-system.md` § Pending at build
  time](../../../references/design-system.md#pending-at-build-time). A pasted URL links it here,
  before S3.
- **Heavy suites** — S1's `CANDIDATE` lines: keep them out of the build, or run them in it.

**`--auto`:** S1 still stops on a dirty path, but it reports the paths and asks nothing. S2
asks no question. It takes the recommended base option, continues without experts when the
team gate would fire (named in the final report), takes the narrowest reading of a vague
criterion that matches the existing code (passed as `Settled: assumed <reading>`), and builds
a pending-design UI story without the design.

**S3 — Cut and record the base.** Run the chosen option's branch command (`story/…`, or
`fix/…` for a bug story); the S1-allowed uncommitted paths travel with the checkout.
Commit them as the branch's first commit, and skip the commit when nothing is staged:

```bash
git add <the S1-allowed paths: story file, guard files, reproduction test>
git commit -m "chore(tasks): start EE-SS"     # Bug-Fix Mode: test(EE-SS): reproduce <Bug ID>
git rev-parse --abbrev-ref HEAD && git rev-parse HEAD   # the branch, then the Base SHA
```

**S4 — Dispatch.** Announce `Single: EE-SS → dispatching 1 agent on <branch>.`, then one
`Agent` call per [§ Single-story dispatch prompt](#single-story-dispatch-prompt-s4)
— model tier by reasoning complexity, never `size`: `sonnet` by default, `opus` only on a clear
high-reasoning signal (novel algorithm, concurrency, security- or perf-critical path), `haiku` for
trivial mechanical work — the alias, never the tier name
([tier map](agent-prompts.md#tier-map--write-the-alias-never-the-tier-name)); QUICK takes `haiku`, plus the `Route:` line and any `Background:` lines.
Never edit a file in this context while it runs.

**S5 — Verify, then start the checks — and wait for neither.** Verify from git, never the agent's
word, against the S3 Base SHA (`$WORKBRANCH` = the S3 branch):

```bash
git rev-parse --abbrev-ref HEAD            # ≠ $WORKBRANCH → 🚫 branch drift: hard stop, report the branch it landed on
git status --porcelain                     # non-empty → ◐ uncommitted work
git diff --shortstat <base-sha>..HEAD      # empty → 🚫 no implementation
grep -cE '^\s*-\s*\[ \]' "<story path>"    # >0 → ◐ criteria unmet (Bug-Fix Mode: the Bug Report's `**Status:** FIXED` line replaces this grep)
git diff --name-only --diff-filter=D <base-sha>..HEAD   # any → ⚠ unexpected deletion
```

◐ → `SendMessage` the same agent ([agent-prompts.md](agent-prompts.md)), re-run the gate, cap 2
resume rounds, then flag `too large / stuck`. 🚫 empty diff → one fresh dispatch. ⚠ → print the
deleted paths and ask **Accept the deletions** / **Exclude this story** (`--auto`: exclude, branch kept,
reported). The full classification is [parallel-mode.md § P5](parallel-mode.md#p5--integrity-and-resume).
On ✓ complete, in **one message**:

1. `ck-qa start EE-SS …` on the branch's commit, at the single-story scope of
   [qa-scope.md](qa-scope.md#affected-tests--the-story-level-test-command), and its
   `ck-qa wait EE-SS --end` as a background Bash call
   ([qa-lane.md § Start it](../../../references/qa-lane.md#start-it));
2. the reviewer, per [agent-prompts.md § Reviewer](agent-prompts.md#reviewer-s5-and-p7)
   (`route: QUICK` → no reviewer: read the few-line diff against the criteria here).

`QA: FAIL` from the review, or a red run
([§ When it ends](../../../references/qa-lane.md#when-it-ends)), is **NEEDS FIXES**: `SendMessage` the
same agent, then S5 again on the new commit. Never hold a finding back for the run. Cap = 3
iterations, then escalate `FIX MANUALLY / ACCEPT AS-IS / ABORT` (wording in
[output-blocks.md](output-blocks.md)). Under `--auto` the cap ends the run instead:
the branch is kept, the story goes back to `in-progress` — its builder already committed `done`,
so run `ck-story set <story-path> status=in-progress --no-sync` (Bug-Fix Mode: `status=bug
prior_status=<prior_status>`) and commit it on the branch as `chore(tasks): EE-SS back to
in-progress — QA failed` — and the report says why.

**S6 — Manual gate and hand-off, here.** As soon as the review passes, whatever the background
run is doing: the user tests while the suite does. Run Phase 8.5 in this context (both questions,
one call). On QUICK the prompt is one or two steps that show the change, such as the screen and
the label it should now read. **PASS** — the agent already wrote `done` (or the restored `prior_status`) and `files:`
with `--no-sync` and committed them, so only regenerate and sync, then apply the 8.7 answer:

```bash
ck-index _ck-code/tasks/<Plan> && ck-project sync _ck-code/tasks/<Plan>
```

**ISSUES** — `SendMessage` the same agent the report; it runs the 8.5.3 Bug-Fix Sub-Loop on its
branch and commits. Then S5 again and re-ask; cap = 3 cycles. `/ck-code:ship` then pushes the
already-committed branch — it has nothing left to stage — once `ck-qa gate` is green.

**`--auto`:** the gate is deferred, never dropped. Regenerate and sync as on PASS, print the
8.5.1 manual-testing steps as the run's checklist, and end with `/ck-code:ship <story-path>` as
the next step. The ship answer is always SKIP, and nothing is pushed. Last, `ck-qa wait EE-SS`
until the run ends; a red one takes the S5 route above.

### Onto a branch — `--onto`

Only with `--auto`. `/ck-code:verify --auto` fixes several bugs in a row, each one on top of the last,
and retests them together, so a fix may not stay on a branch of its own. The `--auto` rules above hold, with
three changes:

- **S2** — the base is `<branch>`, with no `resolve_base` and no level change. `<branch>` is the
  trunk, or is not checked out → stop and say so.
- **S6, the run is green** — on the story's branch, after `ck-qa wait EE-SS` and `ck-qa tidy`:

  ```bash
  git switch feat/billing && git merge --ff-only fix/02-03-pay-invoice && git branch -d fix/02-03-pay-invoice
  ```

  Print `FIXED: <Bug ID> <commit>` as the last line. No checklist and no `/ck-code:ship` line: the caller
  retests.
- **The cap ends it** — nothing is merged. Go back with only the bug record, so the story reads
  `bug` there and not `done`, and keep the fix branch:

  ```bash
  git switch feat/billing && git checkout fix/02-03-pay-invoice -- _ck-code/tasks/2026-01-10_billing/epics/02_pay/stories/03_pay-invoice.md
  git commit -m "chore(tasks): 02-03 still open — QA failed"
  ```

  Print `NEEDS YOU: <why> — work kept on fix/02-03-pay-invoice` as the last line.

---

## QUICK ROUTE

For a story whose whole change is cosmetic: a label, copy, a style or token, an icon, a
constant. It keeps every check that can catch a broken change and drops the ceremony that
cannot. It runs only through SINGLE-STORY DISPATCH, never in PARALLEL MODE.

**Eligible only when all of these hold**, read from the 1.3 load (no extra read):

- `size: S`, Story Mode. A bug story is never QUICK.
- Every acceptance criterion changes a literal or presentational value: text, a label, a
  class, a style, a token, an icon, a constant. None adds behaviour, a branch, state, an API
  or data shape, persistence, an auth or permission rule, a dependency or a migration.
- `files:` names at most 3 paths, and none is a manifest, lockfile, CI, test-runner config
  or migration.
- Not a UI story whose design link is pending (S2 still has to ask about it).

**Who decides.** `--full` → never QUICK. `--quick` on a story that fails a condition →
`Route: FULL — --quick refused: <condition>`. Otherwise an eligible story takes it unasked:
`Route: QUICK — <what changes>, size S, N files (pass --full to override).` `--auto` changes
nothing here.

**S2 – S4.** The team gate is never asked. The dispatch carries `Route: QUICK`, on the fast
tier. The builder's QUICK deltas live in
[story-cycle.md § 1.7](story-cycle.md#17-effort-route-from-frontmatter-size). It
steps up to LEAN itself when the change grows, and returns its final route.

**S5 — no reviewer.** When the verdict says `route: QUICK`, start the same background run and
read the diff here against the criteria. A verdict with any other route gets the reviewer as
usual.

---

## Single-story dispatch prompt (S4)

`build` SINGLE-STORY DISPATCH (S4) sends the **solo** dispatch of [agent-prompts.md](agent-prompts.md#per-story-implementer-solo-p4-wave-of-exactly-1), with these deltas — the
return object and the resume below are unchanged:

1. **Branch.** `Placement: solo on <branch>` names the story's own `story/…` or `fix/…` branch
   from S3, not an epic `$TARGET`; `Base SHA:` is the S3 `git rev-parse HEAD`.
2. **Put the S2 answers in `Settled:`** — each acceptance criterion the user clarified and their
   reading of it (or the `--auto` assumption). The agent cannot ask; this is all it gets.
3. **Add the route and any foreground hits** after `Settled:`:
   `Route: QUICK` (or `LEAN`/`FULL`, the route S2 announced), then one
   `Background: FOREGROUND <file>:<line> <kind> — <text>` line per S1 `ck-headless` hit (the
   cycle converts each before RED, per its `Background:` row).
4. **Add one `Heavy: <suite> — <globs>` line per suite** S1's `ck-heavy list` printed. A
   fan-out or solo wave dispatch carries the same lines.

A review finding, a red background run or a manual-test report goes back to the **same agent** by `SendMessage`, worded
like the [resume](agent-prompts.md#resume-an-incomplete-story-p5) with the findings, the failing labels with their excerpt and log path, or the user's report in place of
`remaining`, and on the same branch in the main checkout.
