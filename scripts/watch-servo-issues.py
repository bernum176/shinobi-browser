#!/usr/bin/env python3
"""Watch the Servo issues Shinobi follows, without a scheduler.

Runs check-servo-issues.py in a loop. Writes a message to the change log only
when an issue closes or a pull request merges. The process stops when you
close Freebuff, so start it again next time with:

    python shinobi-browser/scripts/watch-servo-issues.py

Options:
    --interval SECONDS   time between checks (default 21600, six hours)
    --once               run one check and exit (good for testing)
"""

import argparse
import datetime
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
CHECKER = os.path.join(HERE, "check-servo-issues.py")
LOG = os.path.join(HERE, "..", "test-results", "servo-watch.log")


def log(text):
    os.makedirs(os.path.dirname(LOG), exist_ok=True)
    with open(LOG, "a", encoding="utf-8") as handle:
        handle.write(text + "\n")


def check_once():
    result = subprocess.run(
        [sys.executable, CHECKER], capture_output=True, text=True, timeout=120
    )
    return result.returncode, (result.stdout + result.stderr).strip()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--interval", type=int, default=6 * 60 * 60)
    parser.add_argument("--once", action="store_true")
    args = parser.parse_args()

    while True:
        try:
            code, output = check_once()
        except Exception as error:  # offline, timeout
            log("[%s] check failed: %s" % (datetime.datetime.now().isoformat(timespec="seconds"), error))
            code, output = 0, ""

        if code != 0:
            stamp = datetime.datetime.now().isoformat(timespec="seconds")
            log("[%s] SERVO CHANGE - something is ready to pick up\n%s\n" % (stamp, output))
            print("Servo change detected at %s. See %s" % (stamp, os.path.normpath(LOG)))
            subprocess.run([sys.executable, CHECKER, "--update"], capture_output=True, timeout=120)
        elif args.once:
            print("No change.")
            for line in output.splitlines():
                print(line)

        if args.once:
            return 0
        time.sleep(args.interval)


if __name__ == "__main__":
    sys.exit(main())
