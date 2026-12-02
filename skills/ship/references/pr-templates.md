# PR Templates

PR descriptions used by Phase 5. PR title is the same as the commit first
line (keep under 70 chars).

These bodies are read by PMs, designers, and leadership — not just
engineers. Write them in plain language: describe what users can now do
or notice, not which classes changed or how many tests pass.

## New Behaviour PR Body

```markdown
## What's new
<1–3 sentences in plain language. What users can now do, see, or notice
once this ships.>

## Changes
- <Plain-language bullet — a user-visible outcome>
- <Plain-language bullet>
- <Plain-language bullet>

## Notes
- <Constraint, follow-up, or out-of-scope item — only if useful>

<the ck-project closes output, verbatim>
```

The **Notes** section is optional. Drop it if there's nothing to flag.

## Bug Fix PR Body

```markdown
## What's fixed
<Plain-language description of the user-visible problem and how the app
behaves now.>

## Impact
- <Who was affected and what they'll now experience>

<the ck-project closes output, verbatim>
```

## The Closes footer

Never author it. It is generated from frontmatter, because a PR closes an issue on
merge only when its **body** names the issue, and the set differs per PR level:

```bash
ck-project closes _ck-code/tasks/<plan>/epics/NN_x/stories/SS_y.md   # story PR → 1 line
ck-project closes _ck-code/tasks/<plan>/epics/NN_x                   # epic PR  → epic + stories
ck-project closes _ck-code/tasks/<plan>                              # plan PR  → plan issue + every
                                                            #   epic and story (only at
                                                            #   integration: plan)
```

```
Closes #2
Closes #17
Closes #18
Closes #19
```

Paste those lines verbatim as the body's last block. Points to watch:

- **Empty output is valid** — a plan that was never published has no `issue:` anywhere,
  so the body simply carries no footer.
- **Relay every `WARN`** — it names an entry that will not close on merge.
- **A squash or rebase merge rewrites commit messages**, so a `Closes` that lives only
  in a commit footer can be lost. The body is the reliable channel; keep it there.
- **Closing keywords only fire when the PR merges into the default branch.** Nothing below
  the trunk gets a PR of its own: at level `epic` stories merge into `epic/NN-*`, and at level
  `plan` an epic gets no PR — `--promote` merges it `--no-ff` into the plan branch. Their
  issues close when the PR that reaches the trunk lands, which is why the epic and plan
  footers enumerate everything beneath them.

## gh pr create Command

```bash
gh pr create \
  --title "<title>" \
  --base <target-branch> \
  --body "$(cat <<'EOF'
<PR body from a template above>
EOF
)"
```

A plan PR opened before every epic is merged into the plan branch adds `--draft`. The plan
gate later runs `gh pr ready <n>`
([`branch-topology.md`](../../../references/branch-topology.md#promotion)).

## Post-Create Output

```
## PR Created

**URL:** <PR URL>
**Title:** <title>
**Target:** <base branch>
**Linked issues:** #<numbers>
```

## Things to avoid in the PR body

- Story IDs (`01-03`), epic names, internal ticket prefixes
- File paths (`apps/backend/src/...`)
- Class names, function names, test method names
- Acceptance-criteria checkbox lists
- Test-count tallies (`12 tests passing`, `all tests passing`)
- Internal tool names (slash commands, plugin names)
- "Validated by X" / "Approved by Y" lines

## Things to include

- A plain-language **What's new** / **What's fixed** lead
- A short **Changes** bullet list of user-visible outcomes
- An optional **Notes** subsection for constraints, follow-ups, or
  scope cuts
- The `ck-project closes` output as the final block, pasted verbatim
