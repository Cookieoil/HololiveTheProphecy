#!/usr/bin/env python3
"""Archive a handoff's Dead ends and Decisions, then rank the ones that keep coming back.

    python Tools/session_lessons.py --archive        # copy the note's lessons into the store
    python Tools/session_lessons.py --report         # what recurs, most frequent first
    python Tools/session_lessons.py --report --limit 5 --json

Why this exists: `HANDOFF.md` is rewritten every session, on purpose - it is current state, not
a log - so the `## Dead ends` and `## Decisions` bullets are deleted by the very act of starting
the next session. That is the one record in this repository that compounds nothing: an approach
ruled out three times is retried a fourth because nothing kept count, and the `retro` skill has
to work from memory instead of from a number. This tool copies those bullets into
`reports/session_lessons.jsonl` (gitignored, one JSON object per line) and answers the question a
retro actually asks: which dead end keeps happening, and on which branch.

The report reads the archived store *and* the live note, so it is useful before anything is
archived and cannot double-count a note whose bullets were already copied - the dedupe key is a
hash of the section plus the normalised text, which is also what makes `--archive` idempotent.
Recurrence is counted on the *approach* (the text before the first ` - `), because the reason
after it is normally what differs between two runs of the same mistake.

Standard library only, like the rest of `Tools/`.

Exit codes: 0 the mode answered (including "nothing recorded yet"), 1 an argument or the note
could not be read.
"""

from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import pathlib
import re
import subprocess
import sys

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
NOTE = "HANDOFF.md"
STORE_RELATIVE = pathlib.PurePosixPath("reports/session_lessons.jsonl")

# The two sections a compaction destroys first and a reader needs most: what was ruled out and
# why the design went the way it did. They are matched by their short name, so a hand-written
# `## Dead ends` and the seeded `## Dead ends (do not retry)` are one section.
SECTIONS = {"dead ends": "dead_ends", "decisions": "decisions"}
HEADING = re.compile(r"^##\s+(?P<title>.+?)\s*$")
BULLET = re.compile(r"^[-*]\s+(?P<text>\S.*)$")
FENCE = re.compile(r"^\s*(```|~~~)")
DASH = re.compile(r"\s+[-\u2014]\s+")


def short_name(title: str) -> str:
    """The section key a heading answers to, or `""` when it is a section this tool ignores."""
    cleaned = re.sub(r"[*_`]", "", title).strip().lower()
    for name in SECTIONS:
        if cleaned == name or cleaned.startswith(name + " "):
            return SECTIONS[name]
    return ""


def paragraphs(text: str) -> list[tuple[str, list[str]]]:
    """`[(section key, bullets)]` from a handoff, skipping fenced examples and lost headings."""
    found: list[tuple[str, list[str]]] = []
    section = ""
    in_fence = False
    for line in text.splitlines():
        if FENCE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        heading = HEADING.match(line)
        if heading:
            section = short_name(heading.group("title"))
            if section:
                found.append((section, []))
            continue
        if not section or not found:
            continue
        bullet = BULLET.match(line)
        if bullet:
            entry = bullet.group("text").strip()
            # A placeholder seed (`<approach tried> — <why it failed>`) is a template, not a
            # lesson: archiving it would make every fresh note look like it learned something.
            if entry.startswith("<"):
                continue
            found[-1][1].append(entry)
    return found


def lesson_key(section: str, entry: str) -> str:
    """A stable identity for one lesson: the same bullet reaching the store twice is one row."""
    flat = " ".join(entry.lower().split()).strip(" .;,")
    return hashlib.sha1(f"{section}|{flat}".encode("utf-8")).hexdigest()[:16]


def read_store(store: pathlib.Path) -> list[dict[str, object]]:
    """Every archived lesson, tolerating a truncated last line (a run killed mid-write)."""
    if not store.is_file():
        return []
    records: list[dict[str, object]] = []
    for line in store.read_text(encoding="utf-8", errors="replace").splitlines():
        if not line.strip():
            continue
        try:
            decoded = json.loads(line)
        except json.JSONDecodeError:
            continue
        if isinstance(decoded, dict):
            records.append(decoded)
    return records


def note_lessons(note: pathlib.Path) -> list[tuple[str, str]]:
    """`[(section key, entry)]` from the live note, or `[]` when there is none."""
    if not note.is_file():
        return []
    pairs: list[tuple[str, str]] = []
    for section, bullets in paragraphs(note.read_text(encoding="utf-8", errors="replace")):
        pairs += [(section, bullet) for bullet in bullets]
    return pairs


def archive(note: pathlib.Path, store: pathlib.Path, branch: str) -> tuple[int, int]:
    """Append only the lessons the store does not hold yet; `(added, already_there)`."""
    known = {str(record.get("key", "")) for record in read_store(store)}
    added = 0
    skipped = 0
    rows: list[str] = []
    for section, entry in note_lessons(note):
        key = lesson_key(section, entry)
        if key in known:
            skipped += 1
            continue
        known.add(key)
        added += 1
        rows.append(json.dumps({
            "key": key,
            "section": section,
            "text": entry,
            "branch": branch,
            "archived": datetime.datetime.now().isoformat(timespec="seconds"),
        }, ensure_ascii=False))
    if rows:
        store.parent.mkdir(parents=True, exist_ok=True)
        with store.open("a", encoding="utf-8") as handle:
            handle.write("\n".join(rows) + "\n")
    return added, skipped


def detect_branch(root: pathlib.Path) -> str:
    """The branch this checkout is on, or `--` where there is no git to ask (a scratch root)."""
    try:
        done = subprocess.run(
            ["git", "rev-parse", "--abbrev-ref", "HEAD"],
            cwd=str(root),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            check=False,
        )
    except (OSError, subprocess.SubprocessError):
        return "--"
    branch = done.stdout.strip()
    return branch if done.returncode == 0 and branch and branch != "HEAD" else "--"


def approach(text: str) -> str:
    """The part of a lesson that names the approach: everything before the reason it failed."""
    head = DASH.split(text, maxsplit=1)[0].strip()
    return head if head else text.strip()


def group(entries: list[dict[str, object]]) -> list[dict[str, object]]:
    """Lessons grouped by approach, most frequent first, each keeping its own reasons."""
    counts: dict[str, dict[str, object]] = {}
    for entry in entries:
        text = str(entry.get("text", "")).strip()
        if not text:
            continue
        head = approach(text)
        # The bucket is keyed on the lowercased approach, so `Using X` and `using X` are one
        # recurring mistake; the first casing the store saw is the one displayed.
        bucket = counts.setdefault(head.lower(), {"approach": head, "count": 0, "reasons": [], "last": ""})
        bucket["count"] = int(bucket["count"]) + 1
        reasons = bucket["reasons"]
        if isinstance(reasons, list) and text not in reasons:
            reasons.append(text)
        bucket["last"] = str(entry.get("archived", ""))
    return sorted(counts.values(), key=lambda item: (-int(item["count"]), str(item["approach"]).lower()))


def render(section: str, entries: list[dict[str, object]], limit: int) -> list[str]:
    """One section's table: the recurring approaches first, then a bounded tail."""
    grouped = group(entries)
    if not grouped:
        return [f"{section}: nothing recorded"]
    recurring = [item for item in grouped if int(item["count"]) > 1]
    lines = [
        (f"{section}: {len(entries)} lesson(s), {len(grouped)} distinct approach(es), "
         f"{len(recurring)} recurring"),
    ]
    for item in grouped[:limit]:
        marker = "!" if int(item["count"]) > 1 else " "
        lines.append(f"  {marker} {item['count']}x  {item['approach']}")
        if int(item["count"]) > 1:
            reasons = item["reasons"]
            for reason in reasons[:2] if isinstance(reasons, list) else []:
                lines.append(f"        - {reason}")
    if len(grouped) > limit:
        lines.append(f"  ... {len(grouped) - limit} approach(es) not shown (raise --limit)")
    if not recurring:
        lines.append(
            "  no approach has failed twice yet - keep recording them; a repeat here is a rule "
            "to build, not a sentence to write (`.agents/skills/retro.md`)"
        )
    return lines


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="Archive the handoff's dead ends and decisions, and rank what recurs.",
    )
    parser.add_argument("--archive", action="store_true", help="copy the note's lessons into the store")
    parser.add_argument("--report", action="store_true", help="rank the recorded lessons by approach")
    parser.add_argument("--root", default="", help="repository root (default: this file's parent)")
    parser.add_argument("--note", default="", help=f"the note to read (default: {NOTE})")
    parser.add_argument("--branch", default="", help="branch to record (default: the git branch)")
    parser.add_argument("--limit", type=int, default=12, help="approaches shown per section (default 12)")
    parser.add_argument("--json", action="store_true", help="the report as one JSON object")
    arguments = parser.parse_args(argv)

    if not arguments.archive and not arguments.report:
        print("session_lessons.py: pick --archive or --report.", file=sys.stderr)
        return 1

    root = pathlib.Path(arguments.root).resolve() if arguments.root else TOOLS_DIR.parent
    note = pathlib.Path(arguments.note).resolve() if arguments.note else root / NOTE
    store = root.joinpath(*STORE_RELATIVE.parts)
    limit = max(arguments.limit, 1)

    if arguments.archive:
        if not note.is_file():
            print(f"session_lessons.py: no {note.name} to read; there is nothing to archive yet.")
            return 0
        added, skipped = archive(note, store, arguments.branch or detect_branch(root))
        print(
            f"archived {added} lesson(s) from {note.name} into {STORE_RELATIVE.as_posix()} "
            f"({skipped} already recorded)"
        )
        return 0

    # The report merges the store with the live note: the store is the history, the note is the
    # session in progress, and the dedupe key is what stops the second copy counting twice.
    merged: dict[str, dict[str, object]] = {}
    for record in read_store(store):
        merged[str(record.get("key", ""))] = record
    for section, entry in note_lessons(note):
        key = lesson_key(section, entry)
        merged.setdefault(key, {
            "key": key,
            "section": section,
            "text": entry,
            "branch": "--",
            "archived": "",
        })
    entries = list(merged.values())

    if arguments.json:
        payload = {
            "store": STORE_RELATIVE.as_posix(),
            "note_read": note.is_file(),
            "sections": {
                section: group([entry for entry in entries if entry.get("section") == section])
                for section in SECTIONS.values()
            },
        }
        print(json.dumps(payload, indent=2, ensure_ascii=False))
        return 0

    for section in SECTIONS.values():
        print("\n".join(render(section, [entry for entry in entries if entry.get("section") == section], limit)))
        print("")
    if not entries:
        print("nothing recorded yet: run `python Tools/session_lessons.py --archive` at the end of a session.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
