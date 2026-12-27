#!/usr/bin/env python3
"""Converts FET `*_subgroups.xml` timetable exports into the JSON bundled in
assets/timetable/.

    python3 tool/timetable/convert_fet.py \\
        --semester 2026-27-s1-bachelor "Bachelor, Semester 1" path/to/bachelor.xml \\
        --semester 2026-27-s2-diploma  "Diploma, Semester 2"  path/to/diploma.xml

Writes index.json plus one `<semester>--<programme>.json` per programme and
replaces whatever the output folder held. `--check` instead verifies that the
folder already matches the XML, for CI or a quick "is it current?" answer. Lecturer names are not read, so they
cannot leak into the app. Any unexpected shape in the XML fails the run with a
list of every problem; nothing is guessed.
"""
import argparse
import hashlib
import json
import re
import sys
import xml.etree.ElementTree as ET
from collections import defaultdict
from pathlib import Path

SCHEMA = 1
DEFAULT_OUT = Path(__file__).resolve().parents[2] / "assets" / "timetable"

# Tolerates "08:00-08:50", "08:00 - 08:50" and the "11.00-11:50" typo.
TIME = re.compile(r"(\d\d)[.:](\d\d)\s*-\s*(\d\d)[.:](\d\d)")
# Hours of one class are separated by at most this many minutes.
MAX_HOUR_GAP = 10
DAYS = {
    name: number
    for number, name in enumerate(
        "monday tuesday wednesday thursday friday saturday sunday".split(), 1
    )
}
GROUP_NAME = re.compile(
    r"^\s*(?P<programme>[A-Z0-9]+)\s*-\s*(?P<label>.+?)\s*(?:Automatic Subgroup)?\s*$"
)
# The size in "Y1G1 (25)" changes between exports, so it stays out of an id
# unless two groups would otherwise share one (see `finalise_groups`).
SIZE_SUFFIX = re.compile(r"\s*\((\d+)\)\s*$")
SUBJECT = re.compile(r"^([A-Z]{3}\d{5}(?:/[A-Z]{3}\d{5})*)\s*-?\s*(.*)$")


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def kind_of(tag, room):
    """Best-effort icon hint. `tag` is the source of truth and always kept."""
    text = f"{tag or ''} {room or ''}".upper()
    if "ONLINE" in text:
        return "online"
    if re.search(r"\bLAB|MAKMAL|LABORATORY", text):
        return "lab"
    if "TUTO" in text:
        return "tutorial"
    if "LECTURE" in text or "KULIAH" in text:
        return "lecture"
    return "other"


def child_name(element, tag):
    child = element.find(tag)
    return ((child.get("name") or "").strip() or None) if child is not None else None


def parse_classes(subgroup, errors):
    raw = subgroup.get("name", "")
    classes = []
    for day in subgroup.findall("Day"):
        weekday = DAYS.get((day.get("name") or "").strip().lower())
        if weekday is None:
            errors.append(f"{raw!r}: unknown day {day.get('name')!r}")
            continue
        current = None
        for hour in day.findall("Hour"):
            activity = hour.find("Activity")
            if activity is None:  # empty slots are a bare <Hour/>
                current = None
                continue
            match = TIME.search(hour.get("name") or "")
            subject = hour.find("Subject")
            if match is None or subject is None:
                errors.append(f"{raw!r}: unreadable hour {hour.get('name')!r}")
                current = None
                continue
            h1, m1, h2, m2 = map(int, match.groups())
            valid_start = 0 <= h1 <= 23 and 0 <= m1 <= 59
            valid_end = (0 <= h2 <= 23 and 0 <= m2 <= 59) or (h2 == 24 and m2 == 0)
            if not (valid_start and valid_end):
                errors.append(f"{raw!r}: invalid hour {hour.get('name')!r}")
                current = None
                continue
            start = h1 * 60 + m1
            end = h2 * 60 + m2
            if end <= start:
                errors.append(f"{raw!r}: hour {hour.get('name')!r} ends before it starts")
                current = None
                continue
            activity_id = activity.get("id")
            if (
                current
                and activity_id
                and current["activity"] == activity_id
                and 0 <= start - current["end"] <= MAX_HOUR_GAP
            ):
                current["end"] = end  # a multi-hour class repeats its activity id
                continue
            title = (subject.get("name") or "").strip()
            if not title:
                errors.append(f"{raw!r}: empty subject name at hour {hour.get('name')!r}")
                current = None
                continue
            code_match = SUBJECT.match(title)
            tag = child_name(hour, "Activity_Tag")
            room = child_name(hour, "Room")
            code = code_match[1] if code_match else ""
            current = {
                "activity": activity_id,
                "day": weekday,
                "start": start,
                "end": end,
                "code": code,
                "name": (code_match[2] if code_match and code_match[2] else title),
                "kind": kind_of(tag, room),
                "tag": tag,
                "room": room,
            }
            classes.append(current)
    for entry in classes:
        # Identity for the person's own edits. Never the FET activity id,
        # which is renumbered on every export, and never `kind`, which is a
        # heuristic that may be refined.
        entry["key"] = f"{entry['code'] or slug(entry['name'])}|{entry['day']}|{entry['start']}"
        del entry["activity"]
    classes.sort(key=lambda c: (c["day"], c["start"], c["key"]))
    return classes


def finalise_groups(candidates, errors):
    """Ids ignore the size, except where one name is shared by several groups
    (e.g. a full group and a one-subject sub-section): those keep it."""
    by_id = defaultdict(list)
    for candidate in candidates:
        by_id[slug(f"{candidate['programme']} {candidate['label']}")].append(candidate)
    groups = {}
    for base_id, members in by_id.items():
        for member in members:
            shared = len(members) > 1
            label = f"{member['label']} ({member['size']})" if shared and member["size"] else member["label"]
            group_id = f"{base_id}-{member['size']}" if shared and member["size"] else base_id
            if group_id in groups:
                errors.append(f"{member['raw']!r}: group id {group_id!r} is not unique")
                continue
            groups[group_id] = {"id": group_id, "label": label, "classes": member["classes"]}
    return sorted(groups.values(), key=lambda g: g["id"])


def parse_semester(path, errors, notes):
    candidates = defaultdict(list)
    for subgroup in ET.parse(path).getroot().findall("Subgroup"):
        raw = subgroup.get("name", "")
        classes = parse_classes(subgroup, errors)
        if not classes:
            notes.append(f"skipped empty group {raw!r}")
            continue
        match = GROUP_NAME.match(raw)
        if match is None:
            errors.append(f"unparsed group name {raw!r}")
            continue
        keys = [c["key"] for c in classes]
        if len(keys) != len(set(keys)):
            errors.append(f"{raw!r}: duplicate class key")
        size = SIZE_SUFFIX.search(match["label"])
        candidates[match["programme"]].append({
            "raw": raw,
            "programme": match["programme"],
            "label": SIZE_SUFFIX.sub("", match["label"]).strip(),
            "size": size[1] if size else None,
            "classes": classes,
        })
    return {code: finalise_groups(items, errors) for code, items in candidates.items()}


def build(semesters):
    """Returns (files, errors, notes); `files` maps a file name to its JSON."""
    errors, notes, index, files = [], [], [], {}
    for semester_id, label, xml_path in semesters:
        programmes = parse_semester(xml_path, errors, notes)
        entries = []
        for code in sorted(programmes):
            name = f"{semester_id}--{code}.json"
            files[name] = encode({
                "schema": SCHEMA,
                "semester": semester_id,
                "programme": code,
                "groups": programmes[code],
            })
            entries.append({
                "code": code,
                "file": name,
                "groups": [{"id": g["id"], "label": g["label"]} for g in programmes[code]],
            })
        index.append({
            "id": semester_id,
            "label": label,
            # Tells which export the data came from: the XML has no version.
            "sourceSha256": hashlib.sha256(Path(xml_path).read_bytes()).hexdigest(),
            "programmes": entries,
        })
    files["index.json"] = encode({"schema": SCHEMA, "semesters": index})
    return files, errors, notes


def encode(data):
    return json.dumps(data, separators=(",", ":"), ensure_ascii=False)


def read_existing(out):
    return {p.name: p.read_text(encoding="utf8") for p in out.glob("*.json")}


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--semester", nargs=3, action="append", required=True,
                        metavar=("ID", "LABEL", "XML"))
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    parser.add_argument("--check", action="store_true",
                        help="write nothing; fail if --out differs from the XML")
    args = parser.parse_args()

    files, errors, notes = build(args.semester)
    if errors:
        print("\n".join(f"error: {e}" for e in errors), file=sys.stderr)
        sys.exit(1)

    if args.check:
        existing = read_existing(args.out)
        stale = sorted(
            name for name in files.keys() | existing.keys()
            if files.get(name) != existing.get(name)
        )
        if stale:
            print(f"{args.out} is out of date with the XML; differs: "
                  f"{', '.join(stale[:5])}{' ...' if len(stale) > 5 else ''}",
                  file=sys.stderr)
            sys.exit(1)
        print("Bundled timetable matches the XML.")
        return

    args.out.mkdir(parents=True, exist_ok=True)
    for stale in args.out.glob("*.json"):
        stale.unlink()
    for name, text in files.items():
        (args.out / name).write_text(text, encoding="utf8")
    groups = sum(len(g["groups"]) for g in json.loads(files["index.json"])["semesters"]
                 for g in g["programmes"])
    print(f"{groups} groups, {len(files) - 1} programmes, {len(notes)} empty groups "
          f"skipped -> {args.out}")


if __name__ == "__main__":
    main()
