"""Trim audit records to a time window and compare the source with the collector copy."""
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

STAMP = re.compile(r"audit\((\d+)\.(\d+):(\d+)\)")


def utc(epoch):
    return datetime.fromtimestamp(epoch, timezone.utc).strftime("%H:%M:%S")


def trim(lines, start, end):
    for line in lines:
        match = STAMP.search(line)
        if match and start <= int(match[1]) <= end:
            yield line


def read(path):
    """Return {event id: time} for all events and a sorted list of heartbeat times."""
    events, beats = {}, []
    for line in path.read_text(errors="replace").splitlines():
        match = STAMP.search(line)
        if not match:
            continue
        epoch = float(f"{match[1]}.{match[2]}")
        events[match[3]] = epoch
        if "qd-heartbeat" in line and "type=USER " in line:
            beats.append(epoch)
    return events, sorted(beats)


def longest_gap(beats, start, end):
    points = [start, *beats, end]
    return max(zip(points, points[1:]), key=lambda pair: pair[1] - pair[0])


def sigma_matches(path):
    """Return the audit event IDs and programs matched by the Sigma rule."""
    matches = []
    for rule in json.loads(path.read_text() or "[]"):
        matches += [row.get("exe", "?").strip('"') for row in rule.get("matches", [])]
    return matches


def report(folder, start, end):
    folder = Path(folder)
    data = {name: read(folder / f"{name}.log") for name in ("source", "collector")}
    print(f"Window: {utc(start)}–{utc(end)} UTC ({end - start}s)\n")
    print("| Copy | Audit events | Heartbeats | Longest gap between heartbeats | Sigma matches |")
    print("| --- | --- | --- | --- | --- |")
    for name, (events, beats) in data.items():
        left, right = longest_gap(beats, start, end)
        hits = sigma_matches(folder / f"sigma-{name}.json")
        shown = f"{len(hits)} ({', '.join(sorted(set(hits)))})" if hits else "0"
        print(f"| {name} | {len(events)} | {len(beats)} | {right - left:.0f}s "
              f"({utc(left)}–{utc(right)}) | {shown} |")
    missing = data["source"][0].keys() - data["collector"][0].keys()
    print(f"\nEvents at the source that are missing from the collector: {len(missing)}")

    delays = []
    for line in (folder / "arrival.log").read_text(errors="replace").splitlines():
        match = STAMP.search(line)
        if match:
            arrived = datetime.fromisoformat(line.split(" ", 1)[0]).timestamp()
            delays.append(arrived - float(f"{match[1]}.{match[2]}"))
    if delays:
        print(f"Longest delay between an event and its arrival: {max(delays):.0f}s")


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "trim":
        sys.stdin.reconfigure(errors="replace")
        sys.stdout.writelines(trim(sys.stdin, int(sys.argv[2]), int(sys.argv[3])))
    elif len(sys.argv) == 5 and sys.argv[1] == "report":
        report(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]))
    else:
        sys.exit("usage: analyse.py trim START END | report DIR START END")
