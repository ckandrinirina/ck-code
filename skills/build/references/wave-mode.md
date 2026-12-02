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

For each wave, in order:

1. **Plan** — print this wave's plan, then dispatch. Ask the P3 question call only when P3
   already needs one ([parallel-mode.md P3](parallel-mode.md) — the wave plan alone never
   triggers it); `PROCEED / DROP A STORY / ABORT` rides along only then.
2. **Dispatch** this wave's stories through [parallel-mode.md](parallel-mode.md) P4, then walk
   each through P5 (integrity/resume) → P7 (review) **as its agent returns** — those two are
   per-story and pipelined, never barriered on the wave. P6 (conflict, intra-wave only) is the
   barrier: it starts once every branch has cleared P5.
   - **A wave of ≥ 2 stories** fans out one worktree agent per story. The worktrees are cut
     from the target branch's current HEAD, which already carries prior waves' merged code.
   - **A wave of exactly 1 story** — including the last wave of a deep chain, where the shape
     usually narrows to one — is dispatched **solo**: one agent, no worktree, working in the
     main checkout on the wave's `$WORKBRANCH` (P4 § Solo). Still an agent, never inline: the
     orchestrator's context stays free of build output either way. P6 is skipped for it.
3. **Merge** this wave's merge-eligible branches into the target (P8 Option 1) — a solo wave
   already on the target has nothing to merge — then **regenerate the views**,
   `ck-index _ck-code/tasks/<Plan>` followed by `ck-project sync _ck-code/tasks/<Plan>`, so the next wave's
   re-resolve sees these stories as `done` and their cards land in Done. Both are local;
   the views are gitignored and never committed. Start the
   wave's background run on the target (P8) and go on without waiting for it.
4. **Verify** the merged wave on the target (the P8 manual gate) before the next wave builds
   on it. Its background run may still be going: the next wave starts anyway, the one after that
   only once it is green ([qa-lane.md](../../../references/qa-lane.md)). A reverted story returns to `todo`/`in-progress`, holds its dependents, and its
   branch is kept.
5. **Update Tasks** — this wave's merged, verified stories `completed`; a blocked or
   reverted story stays open with the reason recorded.
6. **Re-resolve** the next wave (P9) from the freshly regenerated index and loop until no
   scheduled story remains.

## Blocked dependencies & summary

A story left BLOCKED from merge holds every downstream story depending on it — those cannot
dispatch (blocker not `done`). Report held and `UNSCHEDULABLE` stories in the final
summary, then the P9 hand-off (one ask) to `/ck-code:ship --promote --epic NN` — never
`/ck-code:ship` per story. When more not-`done` epics remain, list them and ask which to
build next (`--epic NN`) — never auto-continue.
