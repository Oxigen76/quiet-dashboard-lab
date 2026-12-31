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
    """Return one program name for each saved Sigma match."""
    matches = []
    for rule in json.loads(path.read_text() or "[]"):
        matches += [row.get("exe", "?").strip('"') for row in rule.get("matches", [])]
    return matches


def report(folder, start, end):
    folder = Path(folder)
    names = ("source", "collector")
    data = {name: read(folder / f"{name}.log") for name in names}
    hits = {name: sigma_matches(folder / f"sigma-{name}.json") for name in names}
    gaps = {name: longest_gap(data[name][1], start, end) for name in names}
    missing = data["source"][0].keys() - data["collector"][0].keys()

    delays = []
    for line in (folder / "arrival.log").read_text(errors="replace").splitlines():
        match = STAMP.search(line)
        if match:
            arrived = datetime.fromisoformat(line.split(" ", 1)[0]).timestamp()
            delays.append(arrived - float(f"{match[1]}.{match[2]}"))

    delay = f"{max(delays):.0f} s" if delays else "No arrivals"
    print("# Log delivery report\n")
    print(f"{utc(start)}–{utc(end)} UTC · {end - start} s\n")
    print("| Delivery | Result |")
    print("| --- | ---: |")
    print(f"| Missing audit events | **{len(missing)}** |")
    print(f"| Longest delay | **{delay}** |\n")
    print("Only recorded arrivals count towards the delay. Times are rounded to whole seconds.\n")

    print("| Metric | Sensor | Collector |")
    print("| --- | ---: | ---: |")
    print(f"| Audit events | {len(data['source'][0])} | {len(data['collector'][0])} |")
    print(f"| Heartbeats | {len(data['source'][1])} | {len(data['collector'][1])} |")
    print(f"| Sigma matches | {len(hits['source'])} | {len(hits['collector'])} |")

    print("\n## Longest heartbeat gaps\n")
    for name, label in zip(names, ("Sensor", "Collector")):
        left, right = gaps[name]
        print(f"- **{label}** · {right - left:.0f} s ({utc(left)}–{utc(right)} UTC)")
    print("\nGaps use the event timestamps in each copy and include the edges of the test window.")

    if any(hits.values()):
        print("\n## Programs matched by Sigma\n")
        for name, label in zip(names, ("Sensor", "Collector")):
            programs = ", ".join(f"`{exe}`" for exe in sorted(set(hits[name])))
            print(f"- **{label}** · {programs or 'No matches'}")


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "trim":
        sys.stdin.reconfigure(errors="replace")
        sys.stdout.writelines(trim(sys.stdin, int(sys.argv[2]), int(sys.argv[3])))
    elif len(sys.argv) == 5 and sys.argv[1] == "report":
        report(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]))
    else:
        sys.exit("usage: analyse.py trim START END | report DIR START END")
