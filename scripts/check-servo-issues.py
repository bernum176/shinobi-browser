#!/usr/bin/env python3
"""Check the state of the Servo issues and pull requests that Shinobi follows.

Prints one line per tracked item. Saves the last state in
servo-issues-state.json next to this script. Exits 1 when an item changed
(closed issue or merged pull request) since the saved run, so a scheduled
task can tell you that something is ready to pick up.

Usage:
    python check-servo-issues.py            # check, report changes
    python check-servo-issues.py --update   # check and save the new state
"""

import json
import os
import sys
import urllib.request

API = "https://api.github.com/repos/servo/servo"
STATE_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "servo-issues-state.json")

# number, kind, short note
ITEMS = [
    (34320, "issue", "Cloudflare Turnstile loop"),
    (31973, "issue", "iframe loading and closing (root cause of the loop)"),
    (22416, "issue", "Media Source Extensions"),
    (45152, "pull", "GStreamer 1.28 upgrade (needed by MSE)"),
    (40210, "issue", "download support in the engine"),
]


def fetch(path):
    request = urllib.request.Request(
        API + path,
        headers={"Accept": "application/vnd.github+json", "User-Agent": "shinobi-watchlist"},
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def state_of(number, kind):
    endpoint = "/pulls/%d" % number if kind == "pull" else "/issues/%d" % number
    data = fetch(endpoint)
    if kind == "pull":
        return "merged" if data.get("merged") else data.get("state", "unknown")
    return data.get("state", "unknown")


def load_saved():
    try:
        with open(STATE_PATH, "r", encoding="utf-8") as handle:
            return json.load(handle)
    except (OSError, ValueError):
        return {}


def main():
    update = "--update" in sys.argv
    saved = load_saved()
    current = {}
    changed = []

    print("Servo items Shinobi follows")
    print("=" * 60)
    for number, kind, note in ITEMS:
        try:
            state = state_of(number, kind)
        except Exception as error:  # network, rate limit, missing item
            print("#%-6d %-8s error: %s" % (number, kind, error))
            continue
        current[str(number)] = state
        was = saved.get(str(number))
        mark = ""
        if was is not None and was != state:
            mark = "  <-- changed from %s" % was
            changed.append(number)
        print("#%-6d %-8s %-8s %s%s" % (number, kind, state, note, mark))
        print("        https://github.com/servo/servo/%s/%d" % ("pull" if kind == "pull" else "issues", number))

    if changed:
        print("\n%d item(s) changed. Update the engine and re-test the sites in docs/SERVO-WATCHLIST.md." % len(changed))

    if update or not os.path.exists(STATE_PATH):
        with open(STATE_PATH, "w", encoding="utf-8") as handle:
            json.dump(current, handle, indent=2, sort_keys=True)
        print("\nSaved state to %s" % STATE_PATH)

    return 1 if changed else 0


if __name__ == "__main__":
    sys.exit(main())
