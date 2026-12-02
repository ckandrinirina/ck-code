# Design — PHASE R: replicate an existing app

Read when `$ARGUMENTS` starts with `replicate`; the SKILL.md MODE ROUTING sent you here.

## PHASE R: REPLICATE AN EXISTING APP

Capture an app the user wants copied and distil it into `_ck-code/docs/replica/<slug>/REPLICA.md` — a
spec the design flow turns into architecture docs, so the plan rebuilds it screen by screen.
[`replicate.md`](../../../references/replicate.md) owns the sources, copy policy, pack layout and
template; run them, never restate them.

Everything after `replicate` is the **source**: a URL, an app name or path (`.app`, an
executable, an `.apk`), `cli <command>`, a source-tree path, or screenshot paths.

### R.1 Identify and ask — one round

Match the source to a row of [§ Sources](../../../references/replicate.md#sources): an http(s)
URL → web; a macOS `.app` or app name → `ck-replicate mac "<app>" --out _ck-code/docs/replica/<slug> --static-only`,
whose toolkit line routes an Electron app to the `electron` row; a connected phone or an
`.apk` → android; `cli <command>` → cli; a directory with source → source tree; image paths →
screenshots. Announce `Replicate: <source> — <kind> → _ck-code/docs/replica/<slug>/`.

Then **one `AskUserQuestion`, at most 3 questions** (the source too, when `$ARGUMENTS` named none):

1. **Copy policy** — `Own app` / `Reference only` ([§ Copy policy](../../../references/replicate.md#copy-policy)). Always asked.
2. **Fidelity** — `Pixel` (Recommended for an own app) / `Structural` (Recommended otherwise).
3. **Scope** (web only) — `Whole site, up to 12 pages` / `Specific sections` (Other → the paths, passed as `--include`).

### R.2 Capture

`mkdir -p _ck-code/docs/replica/<slug>`; append the three ignore lines from
[§ Pack layout](../../../references/replicate.md#pack-layout) to `.gitignore` when absent. Web and
Electron → `ck-replicate doctor` first. Run the row's command; snap-per-screen kinds loop as
§ Sources says. Relay each command's last line; on a failure take § Sources' fallback.

### R.3 Distil

Write `REPLICA.md` by [§ REPLICA.md](../../../references/replicate.md#replicamd), then print:

```
=== REPLICA READY ===
Source:  <source> (<kind>) · policy <own app|reference only> · fidelity <pixel|structural>
Screens: <n> (S-01 … S-NN) · tokens <n> · components <n> · entities <n>
Gaps:    <n> — listed in REPLICA.md § Gaps
Pack:    _ck-code/docs/replica/<slug>/  (screenshots are git-ignored; REPLICA.md has the recapture command)
```

### R.4 Hand off

One `AskUserQuestion`:

- **Design from it now** (Recommended) → continue into the design flow with
  `_ck-code/docs/replica/<slug>/REPLICA.md` as the spec path; Phase 2's questions start from its
  `## Gaps`, and each feature doc lists the `S-NN` screens it owns
  ([§ Planning from a replica](../../../references/replicate.md#planning-from-a-replica)).
- **Write a Claude Design brief first** → the design-first **Design first** answer, with
  `REPLICA.md` as the requirement and its reference screenshots named for the user to attach.
- **Stop here** → print `/ck-code:design _ck-code/docs/replica/<slug>/REPLICA.md`.
