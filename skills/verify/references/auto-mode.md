# Auto Mode — `/ck-code:verify --auto`

Claude runs the backend items itself and records them. The user gets only the frontend ones.
Read this only when `--auto` was passed. Everything it does not mention works as in `SKILL.md`.

## A.1 Sort the items

After Phase 2 and the session start (3.1), list what nobody sorted yet:

```bash
ck-checklist next _ck-code/tasks/2026-01-10_billing -n 999 --tester unset
```

Give each one a tester from its criterion, with
`ck-checklist set _ck-code/tasks/2026-01-10_billing C-04 tester=auto`:

| `tester` | The item is proved by |
|---|---|
| `auto` | a command and its output: a script, CLI or job, an API call, a database row, a migration, a queue, a log line, a generated file, a local webhook |
| `human` | a screen or a person: a click, a form, a visual, a sign-in page, a CAPTCHA or 2FA code, a phone or other device, a real payment, a real email or SMS |

An item that needs both is `human`. When unsure, choose `human`. A tester already set stays,
so a retest goes back to whoever tested it first. Change it only when the user asks or A.3 hands it over.

## A.2 Prepare the app

Run the `## Before you test` steps yourself, servers in the background, and wait for the sign
that it is ready. Note every process, container and temp file you start. When a step cannot
run here, say which and why, and set the items that depend on it to `human`.

**Local or test targets only.** Before the first command, check where the app points: its env
file names, database host and API base URL, without printing a secret. Anything that is not
local, or a staging host the user named in this conversation, is never touched: its items
become `human`. The same goes for an item whose steps drop or overwrite data that the project's
own seed cannot restore, charge money, or message a real person.

## A.3 Run the `auto` items

`ck-checklist next _ck-code/tasks/2026-01-10_billing -n 2 --tester auto`, until nothing is left. For each item:

1. Detail it as in 3.2. Its steps are exact commands, its Expected the exact output or state.
2. Run every step and read the real output. An API call that needs a user uses the project's
   seeded test account or token, never a real one.
3. Compare with **Expected** and **Fail if**, then record the command and what it printed:

```bash
ck-checklist record _ck-code/tasks/2026-01-10_billing C-04 pass "npm run invoices:close → exit 0, 3 rows closed in invoices" --auto
ck-checklist record _ck-code/tasks/2026-01-10_billing C-05 fail "POST /api/refunds twice → second call 200, expected 409" --auto
```

- **pass** — every step ran and the output matched Expected.
- **fail** — it ran and the output did not match. Repeat it once from a clean start first: a
  wrong command or a missing seed is your mistake, not a bug.
- **Neither** (a missing tool, key or service, an output that proves nothing) → record nothing.
  `set C-06 tester=human` and add `- **Needs you:** <what blocked it>` to its body.

Reading the code, or a passing automated test, is never evidence. Undo the data a step
created. Commit after every batch, as in 3.3. Never stop to ask between `auto` items.

## A.4 Hand over the rest

Print one line per `auto` item (`C-04 pass — 3 rows closed`), then how many are left for the
user. With none left, go to A.5.

Walk them as in 3.2 and 3.3, from `ck-checklist next … -n 2 --tester human`, with the app still
running. Run the steps that are only commands (a seed, a job) yourself first and say so in one
line, so the user only clicks and looks. Put items sharing a sign-in in one go when `next`
gives them together.

## A.5 Failures, then close

Hand each `auto` failure to `fix` as in 3.4, once the user's items are answered, one at a
time. In the report, "saw" is the recorded evidence. Then close as in Phase 4, and name the
items Claude passed (`Passed by --auto:` in `ck-checklist summary`) apart from the user's.

Stop what A.2 started and delete its temp files, also when the run stops early. Never stop a
process that was already running.
