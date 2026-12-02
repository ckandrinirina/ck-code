---
name: spec
description: Use when the user wants a stakeholder-ready feature specification (descriptive, no code, no file paths, no tooling jargon) before any design or architecture work, or wants to revise an existing spec identified by a slug or a GitHub issue URL. Produces a reviewable feature-spec document, optionally published as a GitHub issue, that `/ck-code:design` later consumes. Runs before `/ck-code:design`.
argument-hint: "[feature-description | notes-file | existing-slug | issue-url]"
effort: high
allowed-tools: Bash(ck-bootstrap*) Bash(awk*) Bash(git ls-files*) Bash(gh auth status*) Bash(gh issue view*) Bash(gh issue create*) Bash(gh issue edit*) Bash(gh repo view*) Bash(gh label list*) Bash(gh project list*) Bash(gh project item-add*) Bash(mkdir*) Bash(mktemp*) Bash(diff*) Bash(rm -f*) Bash(find*) Bash(grep*) Bash(ls*) Skill
hooks:
  PreToolUse:
    - matcher: Bash
      hooks:
        - type: command
          command: "\"${CLAUDE_PLUGIN_ROOT}\"/scripts/no-ai-guard.sh"
---

# Feature Spec

Stakeholder-ready feature specification: descriptive, no code, no file
paths, no tooling jargon. PMs, designers, and leadership can read,
comment, and validate before any architecture work begins.

The OUTPUT must avoid: code blocks, type definitions, schemas, file paths, internal tool
names, architectural primitives (Redis keys, locks, polling), "validated by X" lines, and
walls of `MUST`/`SHALL` directives.
The OUTPUT must include: numbered objectives, tables of rules and decisions, narrative
behaviors with concrete defaults inline, illustrative timelines at human granularity,
plain-language operational knobs, and an open "Next step" inviting comments from anyone.

## ROUTING CHECK (do first)

This skill drafts a **stakeholder-friendly spec** before any technical work.
If the request is actually something else, STOP and recommend the better skill:

- A spec already exists / ready for architecture → `/ck-code:design`
- One tiny tweak to an existing `_ck-code/tasks/` plan → `/ck-code:plan` (single-story `--quick` mode)

Full matrix: [`workflow-map.md`](../../references/workflow-map.md#misuse-redirects--am-i-the-right-skill).
**Next step after this skill:** `/ck-code:design`.

**Reuse-first:** read the existing project context first and surface only genuinely relevant
gaps — don't pad breadth or re-ask what's already clear. See
[`reuse-first.md`](../../references/reuse-first.md).

---

## STORAGE

Per-feature folder, shared with later design output:

```
_ck-code/docs/specs/YYYY-MM-DD_<slug>/
├── spec.md           # this skill writes here
├── design-brief.md   # PHASE 5, only when a Claude Design link was accepted
└── .metadata.json    # canonical, generated — see references/templates.md
```

`.metadata.json#status` evolves through exactly three states:
`draft` → `ready-for-design` → `design-in-progress`.

**`.metadata.json` has one fixed shape** — eleven keys, fixed order, closed set, emitted
from the template in
[`references/templates.md`](references/templates.md#metadatajson--canonical-schema) and
never assembled from memory. That file owns the key contract, the enums, the localization
table, and the CREATE/ADJUST write procedure.

---

## ROUTING — CREATE or ADJUST

Resolve `$ARGUMENTS` against on-disk state:

- **slug** → glob `_ck-code/docs/specs/*_<slug>/.metadata.json` → ADJUST
- **path** to `spec.md` or its folder → ADJUST
- **issue URL or `#NNN`** → glob `.metadata.json` files for matching
  `github.issueUrl` → ADJUST if found; otherwise ask
- **empty** → if any `_ck-code/docs/specs/*/spec.md` exist, list them and gate
  CREATE-vs-ADJUST with `AskUserQuestion`; else CREATE
- **free-text description / unknown path** → CREATE

---

## PROGRESS TRACKING

Open a task list as the **first action of Phase 0** — one task per phase (`TaskCreate`;
`TodoWrite` only where the session has no `TaskCreate`) this run will
actually execute — then flip each to `in_progress` when it starts and `completed` when its
gate passes. Drop a phase that mode routing skips; never leave it pending. A long run's only
view into where it is comes from this list, so update it as you go and never batch the
updates to the end.

## PHASE 0 — Version gate (HARD GATE)

The stamp is injected at skill-load time — **do not spend a `Read` on it**:

Layout stamp: !`cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" && cat _ck-code/tasks/VERSION.md 2>/dev/null || cat tasks/VERSION.md 2>/dev/null || ls _ck-code-lite/tasks/PLAN.md tasks/PLAN.md 2>/dev/null | head -n 1 | sed 's/^/LITE — /' | grep . || echo "ABSENT — no _ck-code/tasks/VERSION.md"`

Reads `layout: v8` → **PASS**, proceed. Anything else (including `ABSENT`) → run the
shared [version gate](../../references/version-gate.md) (HARD GATE) — it detects an older
or newer layout, offers `/ck-code:migrate` for an older one, or a plugin update for a newer
one (never migrate a newer layout), and stamps. Never read or write project state before
this PASSes.

`LITE — …PLAN.md` → a ck-code-lite project, so the wrong plugin, not an old layout:
[redirect to ck-code-lite](../../references/version-gate.md#lite--redirect-to-ck-code-lite) —
print its `↪` line, run `ck-code-lite:start` with the brief, and **stop**. Never offer to run `/ck-code:migrate` for it.

---

## PHASE 1 — Locate or capture intent

### CREATE branch

1. Get a 1-3 sentence feature description (from `$ARGUMENTS` or ask).
2. **Read project context** (don't invent — ask if missing). Every bullet below is an
   independent read — issue them all in **one parallel tool-call message**:
   - `CLAUDE.md` at repo root, or `AGENTS.md` when the repo has no `CLAUDE.md`
   - Project memory at
     `~/.claude/projects/<encoded-path>/memory/MEMORY.md` and referenced
     files (memory may dictate where issues should be filed, label
     conventions, default branches — these take priority over inference)
   - `README.md`, `docs/SPEC.md`, `docs/specifications.md`,
     `docs/product/*`, `docs/functional-spec.md` if present
   - Glob `_ck-code/docs/architecture/*.md` (the global docs + `README.md` index) and
     `_ck-code/docs/specs/*/spec.md`. Do NOT read every `_ck-code/docs/architecture/features/*/index.md`;
     open a single feature doc only when this spec extends that existing feature.
3. Propose a kebab-case ASCII slug from the feature name.
4. **Setup gate — one `AskUserQuestion` call**, skipping any question already
   unambiguous from context or `$ARGUMENTS`:
   - **Language** — English / French / Spanish / Other (used end-to-end).
   - **Audience** — **Mixed** / **Product** / **Technical** — exactly these three
     labels, because they are the values written to `.metadata.json#audience`
     ([templates.md](references/templates.md#key-contract)). Drop jargon for `Mixed` and
     `Product`; keep precision for `Technical`.
   - **Output** — Local file only / GitHub issue only / Both.
   - **Slug** — `Use <proposed-slug>` / a custom kebab-case slug via Other.

### ADJUST branch

1. Read `.metadata.json` at the resolved folder; if missing/malformed,
   ask the user how to recover.
2. Read `spec.md` and present a brief summary: title, language,
   status, dates, linked issue, list of section headings.
3. Ask "What would you like to change?" (open-ended input).

---

## PHASE 2 (CREATE only) — Refine

### Conflict + forgotten-details pass

If the project context contradicts the description, present the conflicts as a
table BEFORE Q&A, citing sources concretely:

```
| What you described | What the project says today | Decision needed |
```

Then resolve each with **`AskUserQuestion` — one question per conflict** (max 4),
options being the competing values (plus Other for a custom resolution). Never
guess a resolution silently.

Then list only the genuinely relevant things the user may have forgotten, tailored
to the feature category (typically a handful — don't pad to a count). Bank in
[`references/templates.md`](references/templates.md).

### Q&A refinement

Ask **2-3 focused questions per round** from the bank in
[`references/templates.md`](references/templates.md); skip dimensions already clear.
Cap at **3-4 rounds**; stop early when clear. After each round, summarize what was
learned in 1-2 sentences, then gate with **`AskUserQuestion`: Another round /
Proceed to generate**.

---

## PHASE 3 — Generate (CREATE) or apply edits (ADJUST)

### CREATE: generate the document

Generate `spec.md` section-by-section following
[`references/templates.md`](references/templates.md), then write it locally (Phase 4).
A local Markdown write is safe and revertable — the setup gate already locked title,
slug, language, audience, and destinations, so no separate free-text confirmation is
needed. Section titles and prose render in the chosen language; section anchors stay
ASCII. The single external-action confirmation (GitHub) is the publish gate in Phase 4.

### ADJUST: iterative edits

Loop until the user is satisfied:

1. User describes a change in plain language.
2. Read current `spec.md`.
3. Apply via `Edit`, anchored on stable text (headings, table rows).
4. Show a 1-3 line diff summary (paths and section titles only — do NOT
   echo full content).
5. Gate with **`AskUserQuestion`: Edit more / Done — persist**.

Editing rules:

- Keep section anchors stable.
- Maintain the chosen language end-to-end (full re-translation if the
  user changes language).
- Don't introduce technical jargon that wasn't there.
- Renumber sections if any are added/removed; check internal references.

---

## PHASE 4 — Persist

### Write local files

```
mkdir -p _ck-code/docs/specs/YYYY-MM-DD_<slug>/
write _ck-code/docs/specs/YYYY-MM-DD_<slug>/spec.md
write _ck-code/docs/specs/YYYY-MM-DD_<slug>/.metadata.json
```

`.metadata.json` is written by the **write procedure** in
[`references/templates.md`](references/templates.md#write-procedure) — CREATE emits the
canonical template with values substituted; ADJUST reads, backfills missing keys, drops
unknown ones, mutates only what changed plus `updatedAt`, and re-emits the whole object in
canonical key order. Never hand-assemble the JSON and never text-edit the file in place.

### Publish + readiness gate (one `AskUserQuestion` call)

- **If GitHub is a destination:** first show the issue title and the first ~30 lines
  of the generated body as a text preview. Then ask two questions in a single
  `AskUserQuestion` call:
  - **Publish** — Publish to GitHub / Skip GitHub for now / Edit locally first.
  - **Status** — Keep as draft / Mark ready-for-design.
- **If Local file only:** ask just the **Status** question (Keep as draft /
  Mark ready-for-design).

On **Mark ready-for-design**, set `status: "ready-for-design"` — this is the explicit
handoff signal `/ck-code:design` consumes.

### GitHub issue sync (when Publish is chosen)

Step-by-step procedure (target repo selection, label discovery, project
lookup, create-or-edit, project assignment) is in
[`references/templates.md`](references/templates.md) under "GitHub
publishing". Two key rules:

- **Always re-fetch** the issue body before editing
  (`gh issue view --json body --jq .body`) — UI edits may have happened.
- **Never recreate** an existing issue; always edit in place
  (`gh issue edit --body-file …`) to preserve comment history.

### Update metadata

Fields this run may change — everything else is carried through unmodified:

- `updatedAt` = today
- `status` per the readiness gate above
- `tags` and the `github` object if labels, issue, or project changed (all four `github`
  sub-keys present, `null` where empty — never a partial object)
- `audience` on ADJUST, only when the user changed it — one of `Mixed` / `Product` /
  `Technical`, never a longer label
- `linkedDesign` is **never** written here — `design` Phase 3.12 owns it
- `designSystem` is written by PHASE 5, not by this phase: CREATE emits the whole block
  (`status: "none"`, the other four `null`) so the key is always present, and PHASE 5
  overwrites it if the offer runs. Never leave it out of a CREATE and never patch a
  sub-key in place — the whole file is re-emitted in canonical key order

---

## PHASE 5 — Design first with Claude Design

A design system built at [claude.ai/design](https://claude.ai/design) is the highest-value
thing this project can have before any UI is written: `build` then reproduces its
components exactly instead of inventing them story by story. The moment to offer it is
here — the spec that describes the screens has just been written, so the brief can be
generated from it.

### 5.1 Should the offer happen?

Ask **only** when all three hold. Each is a cheap local check; run them together:

1. Neither `_ck-code/docs/architecture/design-system/` nor `_ck-code/docs/design-brief.md` exists (the project
   is not already linked or waiting on a brief).
2. No sibling `_ck-code/docs/specs/*/.metadata.json` has `designSystem.status` of `awaiting-link`
   or `linked` — glob and read them.
3. The spec just written or edited has user-visible surfaces (it has a
   *User-facing view* section, or its behaviors describe screens, and the product is not
   a pure API, CLI, library, or data pipeline).

Any one failing → set `designSystem.status: "none"` on CREATE, leave the block untouched on
ADJUST, say nothing, and go to Phase 6. **Never re-ask.** A user who declined once has
answered; the decline is recorded as `none` and is a decision, not a gap.

### 5.2 The offer

One `AskUserQuestion`, one question, four options, in this order:

- **Design first — write the brief (Recommended)** — generates `design-brief.md` here: the
  paste-ready prompt for claude.ai/design, built from the spec just written.
- **Design first in Figma** — the same brief, drawn in a new Figma file
  ([figma.md § Create in Figma](../../references/figma.md#create-in-figma)).
- **Already have one** — the user already has a Claude Design project or a Figma file; skip
  the brief and print the link command directly (`/ck-code:design ds <url>`).
- **Not now** — recorded as `none`; UI is built from the architecture docs alone.

Frame it in one sentence: designing first means every screen this spec describes is built
against real components and tokens, rather than improvised story by story and restyled later
([`design-system.md` § Design first](../../references/design-system.md#design-first)).

### 5.3 On "Yes" — write the brief

Generate `_ck-code/docs/specs/YYYY-MM-DD_<slug>/design-brief.md` from
[`references/design-brief.md`](references/design-brief.md), deriving every section from the
spec just written. Then stamp the metadata (canonical rewrite, per the Phase 4 procedure):

```json
"designSystem": {
  "status": "awaiting-link",
  "briefPath": "_ck-code/docs/specs/YYYY-MM-DD_<slug>/design-brief.md",
  "projectId": null, "projectUrl": null, "linkedAt": null
}
```

Copy the brief to the clipboard, best-effort — `pbcopy`, else `wl-copy`, else
`xclip -selection clipboard`, each `< <briefPath>`; none available → the file is the prompt.
Then print the hand-off — three lines, no more:

1. Open [claude.ai/design](https://claude.ai/design) and start a **design system** project (a design project links too).
2. Paste the brief (already on the clipboard, else the contents of `<briefPath>`).
3. When it is ready, copy the URL and run `/ck-code:design ds <url>` — in this session or
   any later one.

**Design first in Figma** → the same brief and metadata, then instead of those three lines
run [figma.md § Create in Figma](../../references/figma.md#create-in-figma); a Figma file URL
coming back is linked with `/ck-code:design ds <url>`, which closes this pending link.

Say explicitly that the work stops here and nothing is waiting on them: the reminder
survives on disk and reappears at the start of any future session in this project. Then go
to Phase 6 — never poll, never call `DesignSync`, never block on the answer.

### 5.4 On "Already have one"

Skip the brief. Set `designSystem.status: "awaiting-link"` with `briefPath: null`, and
print the single line `/ck-code:design ds <url>` with the same "any later session" note.

Contract, statuses, and every reader of this block:
[`design-system.md` § Pending link](../../references/design-system.md#pending-link).

---

## PHASE 6 — Summary

Brief block reporting:

- Slug, language, status
- Local file path
- Issue URL (if any), project URL (if any)
- 1-line tally of objectives / decisions / rules covered
- ADJUST: bulleted list of changes applied
- Design system: one line only when Phase 5 acted — brief path and the
  `/ck-code:design ds <url>` command; nothing at all when the offer was skipped
- Hint about re-invocation: `/ck-code:spec <slug>` to adjust again

## NEXT

Once stakeholders sign off and the spec status is `ready-for-design`, hand off to
`/ck-code:design _ck-code/docs/specs/YYYY-MM-DD_<slug>/spec.md` (the path just written) per
[`skill-invocation.md`](../../references/skill-invocation.md) — one question, the path
already resolved. The user never retypes it.

Ask **only** when the status reached `ready-for-design` in this run. While the spec is still
in review the next step is stakeholder sign-off, not architecture; say so and stop. On
**Skip**, print the full command so the user can run it later.

---

## CROSS-SKILL CONVENTION — feeding /ck-code:design

When the user marks the spec ready (Phase 4 readiness gate), `status` becomes
`ready-for-design`. The NEXT hand-off passes the `spec.md` path to `/ck-code:design`, which
treats it as its input spec, writes the architecture docs under
`_ck-code/docs/architecture/features/`, sets `linkedDesign` to the feature-doc folder(s) it
wrote, and bumps status to `design-in-progress` (design Phase 3.12).

---

## RULES

- **Never mention `/ck-code:*`, this skill, or any internal tooling** in the spec body.
- **Never invent** — when `CLAUDE.md`, `README.md`, or memory is missing, ask.
- **Never rename a slug or break issue sync** without confirmation — both silently break external links.
- **Never guess a conflict resolution** — every contradiction goes through the `AskUserQuestion` gate.
- **Always let user-saved memory override repo inference** for issue location, labels, and default branch.
- **Never hand-assemble `.metadata.json`** — emit it from the canonical template in `references/templates.md`, eleven keys in fixed order, closed set. A key this skill invents is a bug in the next reader.
- **Never offer the Claude Design link more than once per project** (Phase 5.1) — a declined offer is recorded as `none` and never re-asked.
- **Never call `DesignSync` from this skill** — it writes a brief and stops; linking belongs to `/ck-code:design ds`.
- **Always write descriptively, not prescriptively** — `MUST`/`SHALL` only for non-negotiable product invariants.
