# REVIEW.md template

`/code-review` follows the `REVIEW.md` at the root of the default branch (Claude Code ≥ 2.1.333).
Write the block below as is, then replace the two bracketed lines with what this repo shows: its
real test command, and the generated folders it commits. Drop a line that has no answer.

```markdown
# Review guide

## Judge against
- The story named by the branch or the PR (`_ck-code/tasks/**/stories/`): each acceptance criterion is met by the code, with a test that would fail without it.
- The feature's design in `_ck-code/docs/architecture/`: a departure from it is a finding unless the story says so.

## Report
- Wrong behaviour, missing error handling on an external call, a security hole, a broken contract between components.
- A helper written again when the repo already has one: name the existing file.
- A test that cannot fail, or that asserts the mock.

## Leave out
- Style a formatter or linter already settles.
- `_ck-code/tasks/` and `_ck-code/docs/`: the plan, not code under review.
- [generated or vendored folders]

## Check with
- [test command]
```
