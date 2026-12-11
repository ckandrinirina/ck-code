# Auto Mode — `/ck-code:fix … --auto --onto <branch>`

Passed by `/ck-code:verify --auto`, whose user already said yes to fixing what it finds. The same
diagnosis, with **no `AskUserQuestion`**: each gate takes its row here, announced in one line
(`Auto: <decision>`). Needs a story path and a `--report`; without both, say so and stop.

| Gate | Auto decision |
|---|---|
| 2.1, 2.2 questionnaire | answered from the report. It names the checklist item: read its steps, its browser test and the screenshot the failing run printed |
| 2.5.2, 2.5.5 scope | **A** or **B** → go on. **C**, **D** or **E** (something was never built, or a future story plans it) → `NEEDS YOU` |
| 3.1 team gate | continue without experts |
| 4.2 reproduction | a failing test, as always. When the defect shows only in a browser and the project has no test that reaches it, the item's browser test is the reproduction: record its full `ck-browse run <file> --base <url>` command as the `Reproduction test`, after seeing it fail |
| 4.6 diagnosis | a single root cause with `file:line` evidence → go on. Competing causes after 4.1.5 → `NEEDS YOU` |
| 5.3 Fix Plan | recorded. Risk `HIGH`, or a change to auth rules, payments, a migration or a public API → `NEEDS YOU` |
| 6.2 eligibility | the two rows above replace it: several files or stories never force a manual hand-off here |
| 6.3 route | announce, then invoke `/ck-code:build <story> --auto --onto <branch>` without asking. Verdict B: one run per story, the primary one first |

`NEEDS YOU` ends the run with one line — `NEEDS YOU: <the decision, and the command that takes it
on>` — and leaves the tree as it found it: the story keeps its status, and a test written on the
way is removed. Return the same one-line shape on success: `FIXED: <Bug ID> <commit>`, or what
`build` reported when it did not land.

Never push, and never widen the fix past the reported symptom: other defects found on the way are
listed in the last line for `verify` to record.
