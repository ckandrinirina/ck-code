# Browser Tests — the file `ck-browse` plays

Read by `verify --auto` before it writes the first test. A screen item is proved by one test
file beside it, with the same name: `C-04_real-counter.md` → `C-04_real-counter.json`. It is
committed with the item, so every later `--auto` run replays it without writing it again.

```json
{
  "name": "Real Ariary counter after sign-in",
  "before": "../setup/sign-in-player1.json",
  "steps": [
    { "goto": "/games" },
    { "click": "text=Soka" },
    { "fill": "label=Amount", "value": "500" },
    { "click": "text=Pay" },
    { "expectText": "7/10" },
    { "expectNotText": "3/10" },
    { "reload": true },
    { "expectText": "7/10" }
  ]
}
```

`before` (optional, one path or a list): steps shared by several items, in `checklist/setup/`.
`size` (optional): `"390x844"` for a phone layout. `dialogs`: `"dismiss"` to answer *Cancel*
to `confirm()` boxes, which are accepted otherwise.

```bash
ck-browse run _ck-code/tasks/2026-01-10_billing/checklist/41_stake/C-04_real-counter.json --base http://localhost:3000
```

Any number of files in one call. Each test gets its own clean browser, signed out, always
headless. Exit 1 = a test failed, 3 = no browser or the app does not answer.

## Steps — one action each

| Step | Fails when |
|---|---|
| `{"goto": "/path"}` · `{"reload": true}` · `{"back": true}` | the page does not load |
| `{"click": sel}` · `{"hover": sel}` | not on screen, disabled, or covered by something else |
| `{"fill": sel, "value": "text"}` | not a field, or it does not hold what was typed. Dates are `2026-12-25` |
| `{"fill": sel, "env": "TEST_PASSWORD"}` | the same, with a secret read from the environment, never written down |
| `{"select": sel, "value": "option"}` | no such option (a custom drop-down is two clicks) |
| `{"upload": "#file", "file": "photo.png"}` | no such file input (CSS only, path relative to the test) |
| `{"press": "Enter"}` · `{"scroll": 400}` or a selector · `{"wait": 800}` | `wait` is for an animation only, never in place of an `expect` |
| `{"expectText": "7/10"}` · `{"expectNotText": "Error"}` | the page never shows it / still shows it |
| `{"expect": sel}` · `{"expectNot": sel}` | the element never shows / never goes |
| `{"expectValue": sel, "value": "x"}` · `{"expectCount": sel, "value": 3}` | the field or the number of matches differs |
| `{"expectUrl": "/part"}` · `{"expectNewTab": "/part"}` | the address never contains it / no such tab opened |

Every step waits up to 8 s (a page load 45 s) and takes `"timeout": ms`. `{{run}}` in a value is
unique per run: use it in everything a test creates (`"ana-{{run}}@example.test"`).

**Selectors:** `text=Save` (a button, link or tab showing it, else any element), `label=Email`
(a field by label, placeholder or name), else CSS. Text ignores case and spacing. `7/10` also
matches inside `17/10`: expect a longer text, or the element.

## Writing a test that proves something

- Take every label, route and value from the code of the screen, as for the item itself.
- After each action, expect what must now be true. End on the item's **Expected**, and turn its
  **Fail if** into `expectNotText` or `expectNot`.
- When the item is about saved data, `reload` and expect it again.
- Test the near-misses the criterion names: an empty field, a wrong password, a double click.
- Never loosen or drop an `expect…` to turn a FAIL into a PASS.

It cannot reach inside an iframe from another site or a closed shadow root, draw on a canvas, or
follow a new tab. An item that depends on one is `human`.
