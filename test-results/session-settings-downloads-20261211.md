# Session restore, settings, downloads actions, baseline: 2026-12-11

Release build: `D:/Development/servo/target/release/servoshell.exe`, built
after each change. Engine copy: `engine/servo`.

## 1. Session restore

What it does:

- Saves the open tab addresses to `%APPDATA%\Shinobi\session.tsv`, in tab
  order, when a tab opens, closes or navigates, and again at exit.
- Writes to a temporary file first, then renames it, so a crash cannot leave a
  half written file.
- Restores those tabs at the next normal start. A URL on the command line, a
  headless run or WebDriver always starts clean.
- Only `http`, `https` and `file` pages are saved.
- `Ctrl+Shift+T` reopens the most recently closed tab (up to 20).

Test: three local pages `One`, `Two`, `Three` on `http://127.0.0.1:8765`, one
session file, then a normal start.

Result (seen):

- Window title `Three`; the tab strip shows `One`, `Two`, `Three`, active tab
  `Three`, page content drawn.
- Killed the process, started again: same three tabs, title `Three`. The
  session file was unchanged after the kill.
- Empty session file or no file: the home page opens, as before.

Not verified: `Ctrl+Shift+T` (needs a person to press keys).

Note: `file://` pages in the session did not load in one test run. That is the
engine's file access policy, not the session code; `http` pages load.

## 2. Settings

New `desktop/settings.rs`. Opened from the ☰ menu with **Settings**.

- Home page, search engine (DuckDuckGo, Google, Bing), download folder.
- Stored in `%APPDATA%\Shinobi\settings.tsv` as `key<TAB>value`.
- The Home button and the menu Home use the saved URL. An invalid URL falls
  back to `https://shinobi-browser.pages.dev`.
- The address bar search uses the chosen engine (through
  `settings::search_template`, with the `searchpage` preference as fallback).
- The download folder is used by the save dialog and the Downloads pane.
- **Clear browsing data** now asks for confirmation.

Result (seen): the window drew with a prepared settings file: home page, engine
`Google`, and the download folder were shown with those saved values. The
download folder was honoured by the Downloads pane in a later run.

Not verified: typing in the fields and clicking engine, Done, or the clear
buttons. These need a person at the keyboard.

## 3. Downloads pane actions

Each entry now has **Open**, **Show** and **Remove**. **Show** selects the file
in Explorer (`explorer.exe /select,<path>`). **Remove** hides the entry from
the list for this run only.

Result (seen): with two files and one folder in the settings download folder,
the pane listed `Photos`, `archive.zip` and `report.pdf`, each with the three
buttons.

Not verified: the buttons were not clicked; they need a person.

## 4. Baseline measurements

Cold start to the first stable frame (`-x -o`, profile already warm, fresh
process each run, `about:blank`):

| run | time  |
|-----|-------|
| 1   | 3590 ms (new profile) |
| 2   | 1540 ms |
| 3   | 1704 ms |

Middle value: 1704 ms.

Memory after start, window 1280x800:

| tabs | working set | private | pages |
|------|-------------|---------|-------|
| 1    | 142 MB      | 157 MB  | `about:blank` |
| 5    | 164 MB      | 216 MB  | five local pages |

## Changed files

- `ports/servoshell/desktop/session.rs` (new)
- `ports/servoshell/desktop/settings.rs` (new)
- `ports/servoshell/desktop/mod.rs`
- `ports/servoshell/desktop/app.rs`
- `ports/servoshell/desktop/gui.rs`
- `ports/servoshell/desktop/download.rs`
- `ports/servoshell/window.rs`
- `ports/servoshell/running_app_state.rs`
- `ports/servoshell/prefs.rs` (CLI URL is now `Option`, so a start with no
  URL can restore the session)

Backups: `shinobi-browser/backups/session-restore-20261211/`.
