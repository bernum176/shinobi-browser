"""Summarise a wptrunner --log-raw file.

Usage: python summarise-wpt.py <raw.log> [area-prefix ...]

Prints totals, unexpected results, and a breakdown by top-level test area.
"""

import collections
import json
import sys


def load(path):
    rows = []
    with open(path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            line = line.strip()
            if not line:
                continue
            try:
                entry = json.loads(line)
            except json.JSONDecodeError:
                continue
            if entry.get("action") == "test_end":
                rows.append(entry)
    return rows


def first_line(row):
    message = (row.get("message") or "").splitlines()
    return message[0][:120] if message else ""


def area_of(test):
    parts = test.strip("/").split("/")
    return "/".join(parts[:2]) if len(parts) > 1 else parts[0]


def main():
    path = sys.argv[1]
    rows = load(path)

    statuses = collections.Counter(row.get("status") for row in rows)
    unexpected = [row for row in rows if row.get("status") != row.get("expected")]

    print(f"file: {path}")
    print(f"tests reported: {len(rows)}")
    for status, count in sorted(statuses.items(), key=lambda item: -item[1]):
        print(f"  {status}: {count}")
    print(f"unexpected: {len(unexpected)}")

    per_area = collections.defaultdict(lambda: [0, 0])
    for row in rows:
        area = area_of(row.get("test", ""))
        per_area[area][0] += 1
        if row.get("status") != row.get("expected"):
            per_area[area][1] += 1

    print("\narea                tests  unexpected")
    for area, (total, bad) in sorted(per_area.items(), key=lambda item: -item[1][1]):
        print(f"  {area:<20} {total:>6} {bad:>6}")

    kinds = collections.Counter()
    for row in unexpected:
        kinds[first_line(row)] += 1

    print("\ntop unexpected messages")
    for message, count in kinds.most_common(15):
        print(f"  {count:>5}  {message}")

    print("\nunexpected tests")
    for row in unexpected:
        print(f"  {row.get('status'):<8} {row.get('test')}  {first_line(row)[:100]}")


if __name__ == "__main__":
    main()
