# Native Claude Code commands — when to reach for them

These are **built-in Claude Code commands** (not ck-code skills). ck-code skills
can recommend them, but cannot toggle them on your behalf — you type them. Use this
map to combine ck-code's structured workflow with Claude Code's native power.

## `/goal` — autonomous, criteria-driven completion (CC ≥ 2.1.139)

`/goal` sets a verifiable completion condition and keeps Claude working across turns
until a fast/cheap verifier model confirms it holds — no manual re-prompting. A story's
**Acceptance Criteria** are already a goal condition.

| ck-code phase | Suggested `/goal` |
|---|---|
| `build` QA / manual-test loop (Phase 7–8) | `/goal "all acceptance criteria in <story> pass and the full test suite is green"` |
| `build` Bug-Fix Mode (a `bug` story's recorded fix) | `/goal "the fix-written reproduction test passes and the full suite stays green"` |
| `build` PARALLEL MODE wave | `/goal "every story in epic NN reaches done with green tests"` |

Token note: the verifier runs on a cheap model, so `/goal` is *cheaper* than re-prompting
each turn yourself. One goal per session, up to 8,000 characters (CC ≥ 2.1.354); run `/goal` with
no argument to see turns/tokens spent.

## `/fast` — faster Opus output (user toggle only)

`/fast` (or `"fastMode": true` in `~/.claude/settings.json`) routes through a faster
serving path — same Opus model, quicker output. Opus 5.6 runs fast only where your provider serves it fast:
elsewhere a new session with fast mode on stays on Opus 5.5 until you pick Opus 5.6 in `/model`
(CC ≥ 2.1.354). **A plugin
cannot enable it for you.** Use it intelligently:

| Situation | `/fast`? |
|---|---|
| Small / mechanical: size `S` story, simple `fix`, `plan --quick`, `track`, `guide`, `explain` | ✅ **On** — deliberation not needed |
| Big / complex: `design`, `plan`, `spec`, size `M` SOLID-heavy `build`, architecture | 🧠 **Off** — keep full reasoning |

The skill-side lever that *is* automatic is `effort:` frontmatter — every ck-code skill sets
it: `low` for `track`/`guide`/`explain`/`doctor`/`config`, `medium` for
`ship`/`migrate`/`verify` and for the orchestrators whose heavy work runs in sub-agents
(`build`/`init`/`team`), `high` for `design`/`plan`/`spec`/`fix`. Nothing runs above `high`.
The read-only skills additionally pin `model: haiku`, so they cost a cheap model regardless
of your session model. Neither lever can reach `/fast`, which is a serving path, not a model.

## `/code-review` — the review pass before `ship`

`/code-review` (alias `/review`) reviews the current diff, or a PR by number, and now takes an
**effort level**: `low`/`medium` return fewer high-confidence findings, `high`/`max` widen
coverage, and `ultra` runs a deep multi-agent review in the cloud. With no level it reuses the
last one you typed, so you set it once per session.
Below `max`, on Opus 5.5 and later and on Fable, it looks for missed bugs and hides minor and
pre-existing findings: `--include-nits` and `--include-pre-existing` bring them back. A finding is
labelled when it is about security or your `REVIEW.md`; any finding with no label is important.
`--stack` reviews a stacked branch and the branches under it in one run (CC ≥ 2.1.352).

| ck-code phase | Suggested call |
|---|---|
| before `ship` on a size `S` story | `/code-review low --fix` |
| before `ship --promote` on an epic | `/code-review high` |
| a merged epic branch you want audited hard | `/code-review ultra` |

`--fix` applies the findings to the working tree; `--comment` posts them as inline PR comments.
It is user-triggered — a ck-code skill cannot launch it for you. It follows the `REVIEW.md` on
your default branch, which `/ck-code:init` writes when there is none.

## `/steward` — watch the PR `ship` opened (CC ≥ 2.1.330, terminal)

`ship` stops once the PR is open. `/steward` takes over from there: in this session it fixes
failing checks, merges the base branch on a conflict and answers review comments, pushing each
fix, until the PR is merged or closed. It never merges, but GitHub auto-merge would merge the PR the moment the watch turns it green, so
**keep auto-merge off**: every merge stays the person's decision. Type it after `ship` reports a PR. It
starts only from a line you type, never from a skill. In the desktop app, turn on the PR's
**Auto-fix** instead.

Reach for `/steward`, never the built-in `/ship`, after `ship`. `/ship` commits *every*
uncommitted file with no confirmation, including what `ship` listed as Excluded, and runs a
second review the QA gate already covered. Its fix commits carry no AI attribution here: the
mod drops the engine's attribution text in a ck-code project.

## `/simplify` — the redundancy pass, applied

`/simplify` reviews the changed code for reuse, simplification, efficiency and altitude, then
**applies** the fixes. Quality only — it does not hunt for bugs, which is `/code-review`'s job.
It is the native equivalent of `build` Phase 6.1's redundancy scan
([`reuse-first.md`](reuse-first.md#redundancy-scan-implementation)), run over the whole working
diff instead of one story's.

| Situation | Reach for it? |
|---|---|
| one story just built | ❌ skip — Phase 6.1 + QA Step 3.5 already scanned that diff |
| a wave of stories merged, before `ship --promote` | ✅ `/simplify` — cross-story duplication is what no single 6.1 could see |
| a long-lived epic branch where the same helper grew twice | ✅ `/simplify` |

User-triggered like `/code-review` — a ck-code skill cannot launch it for you.

## `/tasks` — verify a fan-out actually used the right tiers

`/tasks` (and the agent detail dialogs) now show **the model and effort level each subagent ran
on**. That is the direct check on `subagent-fanout.md`'s tier table: after a `build` PARALLEL
MODE wave, open `/tasks` and confirm the mechanical units really landed on `haiku` and only the
escalated ones on `opus`. A wave where every row says `opus` means `model:` was omitted on
dispatch.

## `/loop` — repeat a command on an interval or self-paced

`/loop <interval> <command>` re-runs a prompt or slash command on a schedule; omit the interval
and Claude paces itself. Useful for watching a long `build --epic` wave or re-running
`/ck-code:doctor` while a migration settles. Its cost shows up per-loop in `/usage`.

A skill that declares `allowed-tools` or hooks, as most ck-code skills do, asks for your approval at
each scheduled run (Claude Code ≥ 2.1.325). To let one run unattended, add it to
`permissions.allow` first, e.g. `"Skill(ck-code:doctor)"`. A loop ends after 30 days, or with its session.

## Other native commands worth pairing

- **`/context`** — visual context-usage grid; run it before a long `build`/`plan` if you suspect bloat.
- **`/rewind`** — roll code+conversation back to a checkpoint; useful before a risky refactor in `build` Phase 6.
- **`/compact`** — compress history with a focus hint. The mod already runs it at good moments
  ([README](../README.md#the-ck-code-mod)) and adds what a ck-code session must keep to every compaction.
- **`/effort`** — your baseline level, saved **per model**, so switching models keeps each one's
  setting. Opus 5.6 and Sonnet 5.6 start at `medium`: a level saved for 5.5 does not carry over
  (CC ≥ 2.1.354). Shift+Up/Down sets it from the prompt. A skill's own `effort:` frontmatter still overrides it for that turn.
- **`/config` → Output style "Concise"** — built-in style that leads with results and skips
  narration. Pairs well with `track`, `guide`, and `explain`, which are already terse by design.
- **`/plugin`** — where ck-code's own settings live (model-tier overrides; see `userConfig` in
  `plugin.json`). Set them there rather than exporting `CK_MODEL_*` by hand.

## RTK — a third-party hook that shrinks command output

Not a Claude Code built-in, but it plugs into one. [RTK](https://github.com/ckandrinirina/rtk)
registers a `PreToolUse` hook on `Bash` that filters command output before it reaches
context — a full test suite comes back as its failures alone. Install with `rtk init`;
check savings with `rtk gain`.

ck-code emits command forms the hook recognizes (`npm run test`, not `npm test`), so the
savings need no configuration on the skill side. Full contract, the rewrite table, and the
reason a skill must **never** hardcode an `rtk` prefix: [`rtk.md`](rtk.md).

## What ck-code already does for you (do not re-do it manually)

| You might reach for | ck-code already does it |
|---|---|
| Approving each `git`/`gh` call during `build`/`ship` | `allowed-tools` pre-approves them for the invoking turn |
| `cat _ck-code/tasks/VERSION.md` before a skill runs | injected into the skill at load time via `` !`…` `` — Phase 0 costs no turn |
| `git commit` without an AI trailer | a skill-scoped `PreToolUse` hook blocks the commit if one is present |
| Tracking which build phase you are in | a task list (`TaskCreate`) — one task per phase, updated as it runs. Claude 5 models have no task tools unless `CLAUDE_CODE_ENABLE_TODO_TOOLS=1` is set in `settings.json` `env`; without it the skills skip the list |
| Setting a subagent's effort or cache TTL | ck-code's registered agents pin `effort:` and `experimental.cacheTtl:` in their own frontmatter — `story-implementer` and `qa-validator` hold a 1-hour prompt cache so a repeated wave dispatch does not re-cache; `conflict-analyzer` also sets `omitClaudeMd: true`, since a git-only dry-run needs no CLAUDE.md |
| Re-running a slow suite to see more of its output | `ck-qa` logs each suite, lint, typecheck or e2e run once and reuses a pass on an unchanged tree; agents read slices of the log ([`rtk.md`](rtk.md#qa-runs-go-through-ck-qa)) |
