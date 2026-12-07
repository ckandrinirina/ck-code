# Test trim — `--tests`: a smaller, faster suite that catches the same bugs

Read by `migrate --tests` (Phase T). Works on any repository with a test suite, ck-code or not.
Its goal is **the same protection in less time**: fewer tests, faster tests, and slow suites kept
out of the build loop. It never edits production code. The bar is
[`test-craft.md`](../../../references/test-craft.md), applied to tests the project already has.

## T1 — Baseline (read the suite, then run it once)

1. Find the fast suite's command: `_ck-code/docs/architecture/dev-guide.md` `## Testing`, else
   the manifest's `test` script ([qa-scope.md § Per-stack commands](../../build/references/qa-scope.md#per-stack-commands)).
   No test command → stop: there is nothing to trim.
2. `ck-heavy detect && ck-heavy list`, same call: slow suites nobody declared, and those already declared.
3. Run the fast suite **once**, with a per-file timing reporter, through `ck-qa`:

   | Runner | Timing form |
   |---|---|
   | vitest | `npx vitest run --reporter=json --outputFile=.ck-trim.json` |
   | jest | `npx jest --json --outputFile=.ck-trim.json` |
   | pytest | `pytest --durations=0 -q` |
   | go | `go test -json ./... > .ck-trim.json` |
   | cargo, ctest, other | the plain command; per-binary time from its log |

   ```bash
   ck-qa run trim-before test='npx vitest run --reporter=json --outputFile=.ck-trim.json'
   ```

   When the runner has coverage (`--coverage`, `pytest --cov --cov-report=json`,
   `go test -coverprofile`), add it to this run: it is the guard T4 compares against.
4. **A red baseline stops the trim.** A failing test is a bug signal, never a trim candidate:
   name the failures and suggest `/ck-code:fix`. `.ck-trim.json` and coverage output are scratch,
   deleted before the commit.

Record: test files, test cases, wall time, and the 15 slowest files with their time.

## T2 — Findings, highest payoff first

Read the test files, slowest first. Above 30 files, fan out one read-only subagent per test
directory ([subagent-fanout.md](../../../references/subagent-fanout.md)), each returning findings in
the table below and nothing else. Every finding cites `file:line` and its saving.

| # | Class | Finding | Fix |
|---|---|---|---|
| 1 | **Heavy, undeclared** | a `CANDIDATE` from `ck-heavy detect`: DB, container, server, browser suites in the fast run | declare it in `.ck-heavy-tests` ([heavy-tests.md](../../../references/heavy-tests.md)) — nothing is deleted, it runs once per PR |
| 2 | **Serial runner** | `--runInBand`, `maxWorkers: 1`, a large pytest suite without `-n auto` (xdist), `ctest` without `-j`, `t.Parallel()` missing on independent Go tests | parallel form, kept only if T4 passes with it; tests sharing a fixed file, port or DB get a per-run unique name first |
| 3 | **Slow setup** | a fixed `sleep`/`setTimeout` wait, real timers for a timeout, the app or a DB rebuilt in `beforeEach` when no test mutates it | wait for the condition, fake timers, `beforeAll` — the assertions unchanged |
| 4 | **Duplicate** | two tests drive the same path to the same outcome | keep the clearer; or merge same-behaviour cases into one parameterised test |
| 5 | **Trivial** | a *Never write* item, or a test of a criterion [checked by review](../../../references/test-craft.md#which-criteria-get-a-test): a constant, config, static copy, a render of given props, a framework doing what it documents | delete |
| 6 | **Implementation-coupled** | asserts mock-call order, private fields or a large snapshot, and a behaviour test covers the same path | delete; with no behaviour test covering it, rewrite it against the public surface instead |
| 7 | **E2E sprawl** | more than 5 journey specs, or e2e specs for edge cases a unit test of the logic already proves | keep the 3–5 critical journeys; delete edge-case specs whose unit test is cited |

**Deletion guards — never remove, merge away or weaken:**

- the **only** test of a logic behaviour (a rule, validation, permission, state change,
  algorithm). A deletion names the test that still covers the path, by `file:line`
- a regression test: a name or comment citing a bug, issue or ticket, or a file a `fix:` commit
  added (`git log --diff-filter=A --format=%s -- <file>`)
- a test a project skill or conventions guide requires (contract, smoke, security)
- a red, skipped or flaky test — they are reported, never trimmed
- anything unsure — it stays, and the report says why

## T3 — Report and confirm

One table: class, count, files, estimated saving (from the T1 timings), and the guard-kept count.
Then the projected line: `Suite: 412 tests, 184 s → ~260 tests, ~70 s (heavy: 2 suites out of the build)`.

`--dry-run` stops here, ending with `Dry run — no file was written. Re-run /ck-code:migrate --tests to apply.`
Otherwise ask once (`AskUserQuestion`): **Apply all** (recommended) / **Speed only** (classes 1–3:
no test removed) / **Cancel**.

## T4 — Apply and prove

1. Apply the chosen classes. Production code is never touched. Never `.skip`, `xit` or
   `@pytest.mark.skip` a test, loosen an assertion, or raise a timeout.
2. Run the fast suite once more, the same command as T1 (`ck-qa run trim-after …`). It must be
   green. A failure → revert the change that caused it (a class-2 parallel switch first), re-run.
3. **Coverage guard.** With a T1 coverage run, compare per source file: a file whose line or
   branch coverage dropped names the deletion that dropped it — restore that test, re-run. No
   coverage tool → the T2 citations are the guard, and the report says so.
4. One commit, scratch files deleted first:
   `test: trim the suite — <N> removed, <M> merged, <T1 s> → <T4 s>`. `.ck-heavy-tests` goes in it.

## T5 — Report

Before → after: test files, cases, wall time, heavy suites declared, coverage (or `not measured`),
the guard-kept tests with their reason, and the rollback `git reset --hard <sha>`.
