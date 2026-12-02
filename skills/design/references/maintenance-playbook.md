# Maintenance Playbook — `design optimize` / `design sync`

Heuristics and report formats for the `design` skill's maintenance modes (PHASE O /
PHASE S). The feature-doc and `_shared.md` templates themselves live in
[architecture-templates.md](architecture-templates.md). Layout migration
(flat→subfolder, legacy layer docs) is **not** here — that is `/ck-code:migrate`.

---

## Dedup rules (`optimize`)

Content is a duplicate-to-hoist when the same component, table, endpoint, or paragraph
appears in **2+ feature docs** with the same meaning.

1. Write one canonical copy in `_shared.md` under the right heading
   (`## Auth & middleware`, `## Base entities / core schema`, etc.).
2. In each feature doc, replace the copy with a one-line link under
   `## Shared dependencies` (e.g. `- [Base User entity](../../_shared.md#base-entities--core-schema)`).
   Feature docs sit two levels under `_ck-code/docs/architecture/`, so the link uses `../../`.
3. Keep feature-specific extensions in the feature doc (e.g. "roles adds a `role_id` FK to
   User") — hoist only the shared core, not the feature's own additions.

Do **not** hoist something used by a single feature, even if it sounds generic —
single-consumer content stays in that feature's doc to keep it self-contained.

---

## Token report format

Estimate tokens as `ceil(chars / 4)` per file. Show before/after for any change; for
`optimize` always show the saving.

```
## Design — optimize report

| Doc                          | Before | After | Δ      |
| ---------------------------- | ------ | ----- | ------ |
| features/roles/index.md      | 3,200  | 1,900 | −1,300 |
| features/customer/index.md   | 2,800  | 2,100 | −700   |
| _shared.md                   | 400    | 1,250 | +850   |
| **Total**                    | 6,400  | 5,250 | −1,150 |

Per-story read budget (folder-structure.md + one feature doc + _shared.md):
  roles story  ≈ <n> tokens  (was: all of _ck-code/docs/architecture ≈ <N> tokens)

Actions:
- hoisted to _shared.md: <items>
- pruned: <sections>
- scaffolded (sync): <feature docs>
- renamed (sync slug drift): <old → new>
- left needing a design pass: <stub features>
```

The "per-story read budget" line is the headline number — it shows what a `build`/`fix`
run now reads versus reading the whole architecture before. Always include it in an
`optimize` report.

---

## Reporting (both modes)

Always report what was left unresolved — scaffolded stubs, features still needing a real
`design` pass, and any split/rename the user must wire into `plan` — so the user knows what
still needs attention. The skill's `## RULES` block owns the safety constraints
(confirm-before-destructive, never hand-edit a generated index, regenerate with `ck-index`).

---

# Procedure

Read when `$ARGUMENTS` is `optimize` or `sync`; run the phase below, then the dedup rules and report format above.

## PHASE O: OPTIMIZE (maintenance)

The token diet. Operates on the existing feature docs + `_shared.md` — never invents
content, only restructures and reports. Dedup rules and the token report format live in
[references/maintenance-playbook.md](maintenance-playbook.md).

1. **Detect state (read-only):** Glob `_ck-code/docs/architecture/*.md` and
   `_ck-code/docs/architecture/features/*/index.md`. If `_ck-code/docs/architecture/` does not exist, tell
   the user to run `/ck-code:design` first and stop.
2. **Measure** — report a per-doc token estimate (playbook format) and a total. Count the
   feature docs from step 1 and announce the branch **before measuring the first one**:
   at **≥3 feature docs**, dispatch one **read-only** `general-purpose` Agent per
   `features/<slug>/index.md` (investigation variant, `model: haiku`) per
   [../../references/subagent-fanout.md](../../../references/subagent-fanout.md); each returns
   `{token estimate, candidate shared sections}` and writes nothing. Merge here. Below 3
   docs, measure inline. All writes stay sequential in the orchestrator.
3. **Plan the dedup (no writes).** Find content that appears in 2+ feature docs (shared
   components, base tables, common middleware) and build the **hoist plan** — one row per
   block: the docs that hold it, the `_shared.md` heading it would land under, and the lines
   it saves. Keep feature-specific extensions in the feature doc; only the shared core is
   ever a candidate. Write nothing yet: a hoist removes content from a feature doc, so it
   goes through step 4's gate.
4. **Plan the prune, then gate both.** Flag sections that are empty, stale
   `[TO BE DEFINED]`, or duplicate the global docs. Present the **hoist plan (step 3) and
   the prune list together**, then ask **one `AskUserQuestion`** — `Apply both` /
   `Hoists only` / `Prunes only` / `Cancel`. Apply only what the answer covers: a hoist
   moves the canonical copy into `_shared.md` and replaces each occurrence with a link under
   `## Shared dependencies`; a prune removes redundant prose and keeps tables/lists. Nothing
   in either list is written before the answer.
5. **Right-size** — if a feature doc really covers two features, propose a split; on
   confirmation create the second doc + a note for the user to wire the new slug into `plan`.
6. **Reindex** — if any feature doc was created/renamed, run
   `ck-index` and update the `README.md` index.
7. Report before/after token totals per doc and the total saved (playbook format).

---

## PHASE S: SYNC (maintenance)

Bring the doc set into lockstep with `EPICS_INDEX` — the "as the project grows" pass. This
does **not** do layout migration (flat→subfolder, legacy layer docs) — that is `/ck-code:migrate`.

1. **Detect state:** read `_ck-code/tasks/EPICS_INDEX.md`. If missing or lacking the generated
   header, regenerate it (`ck-index`, local only) then read it. If
   `_ck-code/docs/architecture/` does not exist, tell the user to run `/ck-code:design` and stop.
2. For each epic in `EPICS_INDEX`, check whether
   `_ck-code/docs/architecture/features/<slug>/index.md` exists.
3. **Missing** → `mkdir -p features/<slug>/` and scaffold `features/<slug>/index.md` from the
   Feature Doc template (frontmatter `slug`, header + section stubs + a `[TO BE DEFINED]`
   note), using the epic's description for `## Summary`. Set `design:` from whether an epic
   already routes to the slug
   (`find _ck-code/tasks -path '*/epics/*' -name EPIC.md -exec grep -lx 'slug: <slug>' {} +`):
   a match → `design: planned` (the work is already planned; a `pending` stub would make
   `plan` plan it twice); none → `design: pending`. Do NOT invent
   component/API/data detail — leave stubs for a real `design`/`build` pass to fill.
4. **Slug drift** → a feature doc under a different slug than its epic (design used `roles`,
   plan's epic is `role-management`) leaves `EPICS_INDEX.Docs` unresolved. Fix it in three
   steps, confirming with `AskUserQuestion` before renaming whenever the pairing is
   ambiguous (two candidate docs, or two epics claiming one doc):

   ```bash
   git mv _ck-code/docs/architecture/features/roles _ck-code/docs/architecture/features/role-management
   ```

   `git mv`, never copy-then-delete — the doc's history is the design history.

   Then fix the **inbound links**, which are exactly these three places and no others: the
   `_ck-code/docs/architecture/README.md` Feature Documents table row; any other feature doc's
   `## Shared dependencies` entry or prose link pointing at the old folder; and the renamed
   `index.md`'s own `slug:` frontmatter (set it to the epic slug). Its `../../` links to
   `_shared.md` and the globals are unaffected — the folder moved sideways, not deeper.

   Verify with a grep that must come back **empty** before the step is done:

   ```bash
   grep -rn 'features/roles' _ck-code/docs/architecture/ _ck-code/tasks/ 2>/dev/null
   ```

   Any surviving hit is an inbound link the rename missed; fix it and re-run the grep.
5. **Reindex** — run `ck-index` so each generated
   `EPICS_INDEX.Docs` cell resolves to the doc, and update the `README.md` Feature
   Documents table.
6. Report: docs scaffolded, renamed, and any features still lacking real design content (the
   stubs) so the user knows what needs a `/ck-code:design` pass.
