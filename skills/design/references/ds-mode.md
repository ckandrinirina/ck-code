# Design — PHASE DS: Claude Design system

Read when `$ARGUMENTS` starts with `ds`; the SKILL.md MODE ROUTING sent you here.

## PHASE DS: CLAUDE DESIGN SYSTEM (optional)

Link a `claude.ai/design` design system to this project and keep a git-tracked cache of it
current, so `build` reproduces its components exactly. Entirely optional — a project that
never runs this is unaffected by it.

[`design-system.md`](../../../references/design-system.md) owns the procedure. Do not restate
its rules here; run them.

Everything after `ds` in `$ARGUMENTS` is the **link** — a `claude.ai/design` URL, a
`claude.ai/artifact/…` or `claude.ai/code/artifact/…` URL (a design moved to claude.ai), a
`figma.com` URL, a bare project uuid, or a project name. Empty means "pick from a list" or
"refresh". Two words are sub-modes instead:

- **`ds preview`** — no `_ck-code/docs/architecture/design-system/` → say so and stop. Otherwise start
  [§ Preview](../../../references/design-system.md#preview) with `run_in_background`, relay its URL
  and counts in two lines, say how to stop it, and that a reload shows a later build's shots.
  Nothing else runs.
- **`ds figma`** — create the design in Figma from the newest brief
  (`_ck-code/docs/specs/*/design-brief.md` whose `.metadata.json` reads `awaiting-link`, else
  `_ck-code/docs/design-brief.md`); none → hand off to `/ck-code:spec` to write one, and stop. Then
  [figma.md § Create in Figma](../../../references/figma.md#create-in-figma); a file URL coming back
  continues as a Figma link below.

**A `figma.com` link** → [figma.md](../../../references/figma.md): probe the tier (§ Tiers) and run
§ Import for it — `mkdir -p _ck-code/docs/architecture/design-system/cards` first, a linked project of
another source pairs or replaces as in step 2 — then steps 3–5 below. No `DesignSync` is needed,
so step 1 is skipped; a cache that is already Figma refreshes by re-running its import with
`figmaSource`. The report adds the tier and names every frame whose rebuild matched under 98 %.

**A claude.ai artifact link** (checked before any uuid in it) →
[§ Link from an artifact](../../../references/design-system.md#link-from-an-artifact) —
`mkdir -p _ck-code/docs/architecture/design-system/cards` first, pairing or replacing as in step 2 — then
steps 3–5. It needs `Artifact`, not `DesignSync`, so step 1 is skipped; a cache whose manifest
has `artifactUrl` refreshes from that artifact by § Freshness protocol, never `DesignSync`.

1. **Tool check** (skipped when the cached `manifest.json` has `artifactUrl` — that refresh
   needs `Artifact`). If the `DesignSync` tool is unavailable in this session, print the one
   line from [§ When DesignSync is unavailable](../../../references/design-system.md#when-designsync-is-unavailable)
   and STOP cleanly. Never error.
2. **Branch on `_ck-code/docs/architecture/design-system/`:**
   - **Absent, link given** → run
     [§ From a handed-back URL](../../../references/design-system.md#from-a-handed-back-url),
     then steps 4–7 of § Linking a project. No picker.
   - **Absent, no link** → run [§ Linking a project](../../../references/design-system.md#linking-a-project)
     steps 1–7. `mkdir -p _ck-code/docs/architecture/design-system/cards` before the first write.
   - **Present** → run [§ Freshness protocol](../../../references/design-system.md#freshness-protocol)
     from Tier 0. Announce which tier the run started at in one line. A link resolving to a
     **different** `projectId` than the cached one pairs or replaces per
     [§ Design system and design together](../../../references/design-system.md#design-system-and-design-together)
     — asked via `AskUserQuestion` before anything is written, since a replace invalidates
     every cached card.
3. **Close every pending link** (first successful link only). Glob
   `_ck-code/docs/specs/*/.metadata.json`; for each whose `designSystem.status` is `awaiting-link`,
   set `status: "linked"`, `projectId`, `projectUrl` (the URL the user supplied, or the
   project's own when picked), and `linkedAt` = today — re-emitting the whole file in the
   canonical key order from
   [`templates.md`](../../spec/references/templates.md#write-procedure). Leaving one pending
   makes the session-start reminder fire forever. Say how many specs were closed.
4. **Report** with the DS Sync Report block in
   [references/qna-examples.md](qna-examples.md). A Tier-0 stop reports
   `up to date — 1 call` and nothing else.
5. **Next step.** When this run created the cache for the first time, offer via
   `AskUserQuestion` to run `/ck-code:team --regenerate` right now, per
   [`skill-invocation.md`](../../../references/skill-invocation.md) — that is what generates
   `guide-design-system` and makes UI stories pick up the fidelity rules automatically. On
   Skip, print the command.
