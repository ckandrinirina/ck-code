# Auto Mode — `/ck-code:verify --auto`

Claude tests the feature itself — commands for the backend, a headless browser for the screens —
records **every** issue, then fixes and retests them without asking. The user gets only what
needs a person. Read this only when `--auto` was passed. Everything it does not mention works as
in `SKILL.md`.

Order: sort → prepare → test everything → fix everything → the user's items → close. Nothing is
fixed while tests are still running, so one broken screen never hides the next.

## A.1 Sort the items

After Phase 2 and the session start (3.1), list what nobody sorted yet, then what an earlier run
left to the user:

```bash
ck-checklist next _ck-code/tasks/2026-01-10_billing -n 999 --tester unset
ck-checklist next _ck-code/tasks/2026-01-10_billing -n 999 --tester human
```

Give each one a tester from its criterion, with
`ck-checklist set _ck-code/tasks/2026-01-10_billing C-04 tester=auto`:

| `tester` | The item is proved by |
|---|---|
| `auto` | **a command**: a script, CLI or job, an API call, a database row, a migration, a queue, a log line, a generated file, a local webhook |
| `auto` | **a screen**: a page, a form, a sign-in with a test account, a list, a message, a redirect, a phone-size layout — anything a browser can click, type and read |
| `human` | a person only: taste (does it look or read well), a real phone or other device, a native app, a CAPTCHA or 2FA code, another company's sign-in page, a real payment, email or SMS |

An item that needs both a command and a screen is `auto`. When unsure, choose `auto`: A.3 hands
over what turns out to be unprovable. A `human` item is sorted again **unless** its body has a
`- **Needs you:**` line or the user chose it: those stay. Every item you leave `human` gets that
line, with the reason.

## A.2 Prepare the app

Run the `## Before you test` steps yourself, servers in the background, and wait for the sign
that it is ready. Note every process, container and temp file you start. When a step cannot
run here, say which and why, and set the items that depend on it to `human`.

**Local or test targets only.** Before the first command, check where the app points: its env
file names, database host and API base URL, without printing a secret. Anything that is not
local, or a staging host the user named in this conversation, is never touched: its items
become `human`. The same goes for an item whose steps drop or overwrite data that the project's
own seed cannot restore, charge money, or message a real person.

With a screen item in the list, `ck-browse doctor`. No browser → drive the screens with the
session's own browser tools when it has some (same steps, same proof), else they are `human`,
and say once that installing Chrome makes them automatic.

## A.3 Test everything, record everything

Detail each item as in 3.2, then run all of them. Commit after every batch, as in 3.3. Never stop
to ask between items, and never start a fix here.

**Commands** — `ck-checklist next … -n 2 --tester auto`. Run every step and read the real output.
An API call that needs a user uses the project's seeded test account or token, never a real one.

**Screens** — `Read` [browser-tests.md](browser-tests.md) once. Write the item's test beside it
when there is none, then run an epic's tests in one call with `ck-browse run`:

| Line | Do |
|---|---|
| `PASS` | record it. `Read` the screenshot first only when Expected is something text cannot prove: a layout, an image, a colour |
| `WARN` | every step worked, but the page threw an error or a request failed. The app's own error (its code, its API) is an issue: record `fail`. Someone else's (an extension, a blocked tracker) → record `pass` and name it |
| `FAIL` | `Read` the screenshot. **The test was wrong** (another label, a missing seed, a step too early) → correct it from the code and the screen, run it again, twice at most. **The app is wrong** → record `fail` |

Record the proof, not a claim:

```bash
ck-checklist record _ck-code/tasks/2026-01-10_billing C-04 pass "npm run invoices:close → exit 0, 3 rows closed in invoices" --auto
ck-checklist record _ck-code/tasks/2026-01-10_billing C-05 fail "browser: clicked Pay on /invoices/12, stays on the form, POST /api/pay → 500; expected Paid" --auto
```

- **pass** — every step ran and the result matched **Expected** and none of **Fail if**.
- **fail** — it ran and did not match. Repeat a command once from a clean start first: a wrong
  command or a missing seed is your mistake, not a bug.
- **Neither** (a missing tool, key or service, an output that proves nothing) → record nothing.
  `set C-06 tester=human` and add `- **Needs you:** <what blocked it>` to its body.

Something broken that no item covers (a dead link, an error on the way to a screen) is an issue
too: `ck-checklist new` for the story that owns it, `tester=auto`, then `record … fail --auto`.

Reading the code, or a passing automated test, is never evidence. Undo the data a step created.

## A.4 Fix and retest — no question asked

Print the list first: one line per item (`C-05 fail — Pay answers 500`), then
`N issues found, fixing them now`. No `fail` → A.5. A `fail` left by an earlier run joins the list.

1. **The branch.** `git branch --show-current`. On the trunk (`main`, `develop`, the
   `trunk_branch` of `SETTINGS.md`) → `git switch -c fix/verify-<plan slug>`. Otherwise stay. Name it
   once: every fix lands there, locally.
2. **Group.** Failures with one visible cause (the same story and the same error) are one fix.
   Take the ones other items depend on first (sign-in before checkout).
3. **Per group**, with the checklist committed and the app left running, invoke and go on:

   ```
   → [verify → fix] /ck-code:fix _ck-code/tasks/2026-01-10_billing/epics/02_pay/stories/03_pay-invoice.md --auto --onto feat/billing --report "C-05 — expected Paid — saw the form again, POST /api/pay → 500 — browser test: _ck-code/tasks/2026-01-10_billing/checklist/02_pay/C-05_pay-an-invoice.json --base http://localhost:3000"
   ```

   `fix` diagnoses it and hands it to `build`, which lands the fix on that branch. A story already
   at `status: bug` with a diagnosed report (a stopped run) skips `fix`:
   `/ck-code:build <story> --auto --onto <branch>`.
   Then `ck-checklist set _ck-code/tasks/2026-01-10_billing C-05 fix=02-03` and commit.
4. **Retest after the last group**, not after each: restart what A.2 started when the change needs
   it, then run the failed items again **and every browser test of the plan in one call**. A fix
   that broke another screen shows up here. Record each result that changed.
5. Still failing, or newly failing → the next round, from 2, with what the last fix changed in the
   report. **Three rounds per item**, then it stays `fail`.

`fix` or `build` answered `NEEDS YOU` (a missing feature, a high-risk change, a cause it could not
prove), or three rounds passed → add `- **Needs you:** <the reason>` to the item, and go on with
the next group. One issue that cannot be fixed never stops the others.

## A.5 Hand over the rest

Say what is left for the user: `human` items, then the issues that need a decision. None → A.6.

Walk the items as in 3.2 and 3.3, from `ck-checklist next … -n 2 --tester human`, with the app still
running. Run the steps that are only commands (a seed, a job) yourself first and say so in one
line, so the user only clicks and looks. Put items sharing a sign-in in one go when `next`
gives them together. An ISSUE the user reports goes through A.4 like the others, their words as
the report.

## A.6 Close

Close as in Phase 4, and report in this order: issues found and fixed (item, cause, commit),
issues still open with the decision each needs, items Claude passed (`Passed by --auto:` in
`ck-checklist summary`) apart from the user's, and the branch the fixes are on. Nothing is pushed.

`ck-browse clean`, stop what A.2 started and delete its temp files, also when the run stops early.
Never stop a process that was already running.
