# Feature plan and order

This page orders the candidate features by two things: how much work each one is,
and how many people ask for it. The easy, most-asked feature goes first. The rest
wait in a fixed order, so the site never promises things we are not building yet.

Status words used here: **Now** means we build it next. **Next** means it follows
the one above. **Parked** means it needs engine work or a product choice first.

## Order

| # | Feature | What the user gets | Work | Time | Why here |
|---|---|---|---|---|---|
| 1 | Network X-Ray | A pill in the toolbar with a live count of page requests, and one switch that stops third-party loads before they run | 5–8 days | Week 1 — **first slice done** | Most asked for. The engine hook already exists (`WebResourceLoad::intercept` and `cancel` in `components/servo/webview_delegate.rs`). |
| 2 | Compatibility fixes | "Reload with a Chrome user agent" and "Open in your default browser" in the ☰ menu | 2 days | Week 2 | Small. The user-agent pref is already in `prefs.rs`. Fixes the common "this site looks broken" complaint. |
| 3 | Checkpoints | Save the open tabs under a name as one plain file; restore that set later | 5–8 days | Week 2–3 | The session file already works this way (`desktop/session.rs`), so the pattern is proven. Strong story: no cloud, no account, files you can read. |
| 4 | Reader mode | Strip a page to its text for fast reading | ~2 weeks | Month 2 | Popular, but Firefox, Safari and Edge all have it. It does not sell the browser on its own. |
| 5 | Full-text history search | Search the words of every page you have read | ~3–4 weeks | Month 2–3 | Unique, but needs three new parts: a saved history store, a text index (SQLite FTS5), and page-text capture. Today there is no history file at all. |
| — | Sandboxed fallback view | Show a broken page in a second rendering path | Large | Parked | A second render path is a project of its own. Use item 2 instead for now. |
| — | Scroll, form text and local storage in Checkpoints | Return to the exact pixel and the half-typed form | Large | Parked | Servo does not hand the embedder these values today. Do not promise them until an engine API exists. |
| — | Per-tab memory number in the X-Ray pill | See the memory each tab uses | Unknown | Parked | Needs a memory report per webview, and none is wired up now. |

## Status: item 1, first slice (12 December 2026)

Done and tested in a packaged build (see `test-results/xray-20261212.md`):

- A pill in the toolbar shows the request count for the active tab: `6 req · 2 3rd-party`.
- One click on the pill turns on third-party blocking; the pill turns red.
- On the next load, third-party files are stopped before they reach the network, and the
  pill counts them: `6 req · 2 blocked`.
- A second click allows them again on the next load.

The tracker-name list (analytics and ad hosts) stays on at all times.

Still open for this feature:

- Keep the switch across restarts (write it to the settings file).
- Per-site allow list, so a site the user trusts can keep its third-party files.
- Use a public-suffix test instead of the host-suffix compare.
- Measure the cost of the per-request repaint on a heavy page.

## Rules for this plan

- One feature at a time, in this order, unless something breaks and moves to the front.
- A feature goes on the site only as **in development** until it runs in a packaged build.
- Each feature ships with a test result note in `test-results/`, like the earlier work.
- Time estimates are working days for one developer on this codebase. They are guesses
  until the first spike is done.

## First step for item 1

Before the pill, prove the hook: count `load_web_resource` calls on a page with known
third-party requests and write the count to the log. If the hook does not see every
load in this Servo revision, the feature changes shape, and we find out in one day,
not one week.
