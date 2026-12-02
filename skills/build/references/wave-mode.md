# Wave Mode — Dependency-Ordered Epic Builds

Wave mode runs PARALLEL MODE once per **wave** and merges each wave before the next, so a
dependent story always sees its blockers already `done`. Entered by `--epic NN`, or by the
whole-epic option in the SKILL.md 1.2 menu (the 1.4 hint names the same `--epic NN` command).

**Scope is exactly one epic — never a whole plan.** A multi-epic plan is built one
epic per `--epic` run; after an epic completes, the operator picks the next (no
auto-chaining). Never plan a wave that spans epics.

Example: epic 01 has 01-01, 01-02, 01-03 (blocked by 01-01+01-02), 01-04 (blocked by
01-03). Waves: `[01-01, 01-02]` → `[01-03]` → `[01-04]`.

## Plan the waves (from the index)

`ck-view waves --epic NN` implements everything in this section and prints the finished
table — run it rather than working the ordering out by hand. What follows is the algorithm
it implements, kept here as the contract:

Take the epic's rows in `STORIES_INDEX.md`, restricted to this epic and `Status ∉ {done,
skip}` (what `ck-view waves` does — a done or skipped story needs no wave and blocks
nothing). Order them into dependency phases by `Blocked by`:

- **Wave 1** = stories whose every blocker is `done` or `skip` (or that have none). A `BUG` story always
  qualifies for wave 1 regardless of its `blocked_by` — Bug-Fix Mode outranks dependency
  ordering, same as the Ready rule elsewhere.
- **Wave k+1** = stories whose every blocker is `done`, `skip`, or scheduled in a wave ≤ k (one
  scheduled in the wave being filled right now does not count — it has not landed yet).

Within one dependency level, stories are further split into **sub-waves** so no two
stories sharing a `files:` path ever land in the same wave — a level with `01-05` and
`01-06` both touching `server/src/lib.rs` becomes two sub-waves even though neither
blocks the other. This is why the printed wave numbers can outnumber the dependency
depth implied by `blocked_by` alone.

A story whose blocker never resolves — a dependency cycle, or a blocker (in this epic or
any other) that is not `done` and never becomes scheduled — is `UNSCHEDULABLE`: excluded
from every wave and reported at the end, never silently dropped and never mistaken for a
reason to stop planning the rest of the epic. Only when **no** story in scope can start at
all does the epic report un-startable instead of a wave plan; when every story in scope is
already `done`/`skip`, it reports nothing left to build.

The wave plan table ([dashboard-templates.md](../../track/references/dashboard-templates.md#waves))
labels each wave `(parallel)` when it holds ≥ 2 stories and `(solo)` when it holds one —
that label is the dispatch shape P4 will use, so the operator sees up front which waves cut
worktrees. A deep chain means many sequential merge+dispatch cycles and heavy token use —
if the plan runs more than ~3 waves, `ck-view` notes that and the operator should consider
re-scoping. Create one Claude Task per scheduled story prefixed by wave (`W1 · Implement
01-01: …`) when the Task tools are available.

## The wave loop

Each wave is one pass of [parallel-mode.md](parallel-mode.md) P3–P9 (dispatch, per-story P5/P7, P6 barrier,
P8 merge and one background run, P9 re-resolve); the next wave starts while the previous run is pending, the
one after only when it is green. A reverted story returns to `in-progress`, holds its dependents, and its
branch is kept. A wave of one story is dispatched solo (no worktree, no P6).

## Blocked dependencies & summary

A story left BLOCKED from merge holds every downstream story depending on it — those cannot
dispatch (blocker not `done`). Report held and `UNSCHEDULABLE` stories in the final
summary, then the P9 hand-off (one ask) to `/ck-code:ship --promote --epic NN` — never
`/ck-code:ship` per story. When more not-`done` epics remain, list them and ask which to
build next (`--epic NN`) — never auto-continue.
