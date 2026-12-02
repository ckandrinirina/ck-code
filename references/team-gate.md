# Team gate — no project skills yet

Read by the **interactive orchestrators** (`build`, `fix`) when [`skill-detection.md`](skill-detection.md)
Step 4a returns an empty `ls`. A dispatched sub-agent never reads this file: it reports the empty set and continues.

## The gate (mandatory, blocking)

An empty 4a result means `/ck-code:team` has never run for this project: there are no
experts and no guides, so the phases that say "follow the loaded skills" have nothing to
follow and the build falls back to generic, un-tailored code.

First check the project's standing answer:

```bash
awk '/^---$/{n++; next} n==1 && /^experts:[[:space:]]*none[[:space:]]*$/{f=1} END{exit !f}' _ck-code/tasks/SETTINGS.md 2>/dev/null && echo "experts: none"
```

- **`experts: none`** → the gate never fires. Proceed to Step 5 and report the empty set
  as a choice, not a gap.
- Otherwise **never proceed silently.** Warn, then ask (`AskUserQuestion`, single-select):

```
⚠️  No project skills found — /ck-code:team has not run for this project.
    team generates the expert + guide skills (architecture, stack conventions,
    QA rules) that shape TDD, SOLID review, and QA for THIS codebase.
    Building without them produces generic, lower-quality results.
```

- **Run /ck-code:team first** (Recommended) → `Skill({ skill: "ck-code:team" })`, per the
  hand-off prompt in [`skill-invocation.md`](skill-invocation.md). When it returns, re-run 4a
  from the top and continue this procedure with the generated skills. Never hand-write a
  skill file here as a substitute.
- **Continue without experts this time** → proceed to Step 5 and report the empty set. The
  user accepted the trade-off; do not re-ask later in the same run.
- **Never ask in this project** → add `experts: none` to the `_ck-code/tasks/SETTINGS.md`
  frontmatter with a normal `Edit` (create the file with a `---`/`---` frontmatter block when
  it does not exist), then continue as above. The caller commits it with its own work.
  Removing the line re-enables the gate.

**Non-interactive callers** (a dispatched sub-agent — no user to ask): skip the question,
state the warning in the returned report, and continue. The orchestrator gates instead —
it runs this check once before dispatching.
