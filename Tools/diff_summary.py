#!/usr/bin/env python3
"""Describe the working change in one screen, so a large diff never lands in the context window.

    python Tools/diff_summary.py
    python Tools/diff_summary.py --staged
    python Tools/diff_summary.py --json
    python Tools/diff_summary.py --root <checkout>

Why this exists next to `Tools/digest.ps1`: that tool keeps any command's output out of the window,
and `git diff` is the command an agent runs most often *before* a commit - yet a 400-line diff read
once displaces the evidence the next turn needs, and the reviewer of a wide change spends the
window reading instead of thinking. The question actually being asked is not "what does every line
say" but "which files, how much, and which declarations moved" - and that answer fits a screen.

So the summary reports, per changed path: the status the index and the worktree disagree about
(staged, unstaged, untracked, deleted), the added/removed counts, and - for a `.gd` file - the
declarations the touched line ranges fall inside, named from `Docs/symbols.tsv`. A body-only change
to a long function therefore reads as `func play` rather than as an anonymous line count, which is
what makes the next read a range instead of a file. The index is the only source of labels, never
of change: the ranges come from `git diff`, so a stale index costs a label and never hides an edit.

The full diff is not lost - it is one command away, and this tool asks git for it every run.

Exit codes: 0 the summary printed (a clean tree included), 2 git cannot answer for this root.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import subprocess
import sys

SYMBOLS = pathlib.Path("Docs") / "symbols.tsv"
# A porcelain entry opens `XY PATH`, and a rename or copy carries the original path as the next
# NUL-separated field - so the pair has to be consumed together or the walk desynchronises.
RENAME_CODES = "RC"
UNTRACKED = "??"
# A zero-context hunk header: `@@ -old,count +new,count @@`, with the count optional when it is 1.
HUNK = re.compile(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@")
TAB = "\t"
# The console is a screen, not a report: past this many files the count carries the rest, because a
# change wide enough to overflow this is exactly the one a reader should ask about by name.
DEFAULT_LIMIT = 30
SYMBOL_LIMIT = 4


def run_git(root: pathlib.Path, arguments: list[str]) -> tuple[int, str]:
    """The command's exit code and stdout; a failure is the caller's to interpret, never a crash.

    Decoded as UTF-8 with `replace` rather than by the console page: a path with an accent in it is
    ordinary repository content, and on Windows the default decode raises mid-read instead of
    reporting the change (`cp1252` cannot map every byte git prints).
    """
    try:
        result = subprocess.run(
            ["git", "-C", str(root), *arguments],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            check=False,
        )
    except OSError:
        return 1, ""
    return result.returncode, result.stdout or ""


def is_repository(root: pathlib.Path) -> bool:
    """True when `root` *is* the repository, not merely a directory inside one.

    `git -C` searches upward, so a scratch directory under someone's home is answered for by the
    repository above it - thousands of paths that are not this tree's work, which is exactly the
    context flood this tool exists to prevent. The toplevel is therefore compared, and anything else
    is honestly unanswered.
    """
    code, output = run_git(root, ["rev-parse", "--show-toplevel"])
    if code != 0 or not output.strip():
        return False
    try:
        return pathlib.Path(output.strip()).resolve() == root.resolve()
    except OSError:
        return False


def parse_status(output: str) -> list[dict[str, object]]:
    """Every entry a `git status --porcelain -z` listing names, with its two sides separated.

    `-z` is the parseable form: no quoting, no escaping, one NUL per field. What it costs is the
    rename case, where the original path arrives as the field after the entry and would otherwise
    be read as an entry of its own - a path git does not have, so the columns read `??` and the
    file is reported as untracked.
    """
    fields = output.split("\0")
    entries: list[dict[str, object]] = []
    index = 0
    while index < len(fields):
        entry = fields[index]
        index += 1
        if len(entry) < 4:
            continue
        codes, path = entry[:2], entry[3:]
        if codes[0] in RENAME_CODES or codes[1] in RENAME_CODES:
            index += 1
        entries.append(
            {
                "path": path,
                "staged": codes != UNTRACKED and codes[0] not in " ?",
                "unstaged": codes != UNTRACKED and codes[1] != " ",
                "untracked": codes == UNTRACKED,
                "deleted": "D" in codes,
            }
        )
    return entries


def parse_numstat(output: str) -> dict[str, tuple[int, int]]:
    """Added and removed line counts per path; a binary file counts as `(0, 0)` and says so.

    `-z` again, because a numstat row names a path too, and a quoted path would never match the
    unquoted one the status listing gave. A rename is the case `-z` makes unusual: the path field is
    empty and the two real paths follow as separate fields, so the pair is consumed together and the
    count lands under the *new* path - the one that exists now, and the one the status listing names.
    """
    fields = output.split("\0")
    counts: dict[str, tuple[int, int]] = {}
    index = 0
    while index < len(fields):
        columns = fields[index].split(TAB)
        index += 1
        if len(columns) < 3:
            continue
        added, removed, path = columns[0], columns[1], columns[2]
        if not path:
            # `10\t2\t\0old\0new\0` - a rename. Its two paths would otherwise each be read as the
            # path of the row after it, handing one file another file's counts.
            if index + 1 >= len(fields):
                continue
            path = fields[index + 1]
            index += 2
        counts[path] = (0, 0) if added == "-" else (_int(added), _int(removed))
    return counts


def merge_counts(
    first: dict[str, tuple[int, int]], second: dict[str, tuple[int, int]]
) -> dict[str, tuple[int, int]]:
    """Both sides of a file that is staged *and* modified again, added rather than overwritten.

    `dict.update` would keep only the second side's counts, so a file edited twice in one session
    would describe a smaller change than the one awaiting commit - the summary understating the very
    file a reviewer is about to read.
    """
    merged = dict(first)
    for path, (added, removed) in second.items():
        was_added, was_removed = merged.get(path, (0, 0))
        merged[path] = (was_added + added, was_removed + removed)
    return merged


def _int(text: str) -> int:
    """A git or index count as an int; an unexpected shape is zero rather than an exception."""
    try:
        return int(text)
    except ValueError:
        return 0


def read_index(root: pathlib.Path) -> dict[str, list[tuple[int, int, str, str]]]:
    """`Docs/symbols.tsv` as path -> [(start, end, kind, name)], the labels a changed line falls in.

    A missing index is an empty one: the summary then reports the counts without symbol names,
    which is honest - the alternative is inventing a label the reader would go on to trust.
    """
    path = root / SYMBOLS
    if not path.is_file():
        return {}
    index: dict[str, list[tuple[int, int, str, str]]] = {}
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith("#") or not line.strip():
            continue
        columns = line.split(TAB)
        if len(columns) < 3:
            continue
        name, kind, location = columns[0], columns[1], columns[2]
        file_part, _, span = location.rpartition(":")
        start, _, end = span.partition("-")
        if not file_part:
            continue
        index.setdefault(file_part, []).append((_int(start), _int(end), kind, name))
    return index


def changed_lines(root: pathlib.Path, path: str, staged: bool) -> list[int]:
    """The new-file line numbers a diff touches, from zero-context hunks (one read, no file dump)."""
    arguments = ["diff", "-U0", "--no-color", "--no-ext-diff"]
    if staged:
        arguments.append("--cached")
    arguments += ["--", path]
    code, output = run_git(root, arguments)
    if code != 0:
        return []
    lines: set[int] = set()
    for line in output.splitlines():
        match = HUNK.match(line)
        if match is None:
            continue
        start = _int(match.group(1))
        count = _int(match.group(2)) if match.group(2) is not None else 1
        # A pure deletion leaves no line in the new file, so the hunk's start is the boundary the
        # change happened at - the declaration that lost code, which is the one worth naming.
        lines.update(range(start, start + max(count, 1)))
    return sorted(lines)


def symbols_for(
    path: str, lines: list[int], index: dict[str, list[tuple[int, int, str, str]]]
) -> list[str]:
    """The declarations any changed line sits inside, in index order and without duplicates."""
    found: list[str] = []
    for start, end, kind, name in index.get(path, []):
        # A range and a touched line are both 1-based inclusive, so the comparison is direct; the
        # generator stops at the first hit rather than building the intersection for every symbol.
        if not any(start <= line <= end for line in lines):
            continue
        label = f"{kind} {name}"
        if label not in found:
            found.append(label)
    return found


def count_lines(path: pathlib.Path) -> int:
    """The line count of a file git has never seen, so an added file is not reported as `+0`."""
    try:
        text = path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return 0
    return text.count("\n") + (1 if text and not text.endswith("\n") else 0)


def describe(root: pathlib.Path, staged_only: bool) -> dict[str, object]:
    """The whole answer: the entries, their counts and the declarations each one touched."""
    if not is_repository(root):
        return {"error": "git does not answer for this root (it is not a repository toplevel)"}
    code, status = run_git(root, ["status", "--porcelain", "-z", "--untracked-files=all"])
    if code != 0:
        return {"error": "git could not list the working tree"}
    entries = parse_status(status)
    if staged_only:
        entries = [entry for entry in entries if entry["staged"]]
    _, staged_counts = run_git(root, ["diff", "--cached", "--numstat", "-z"])
    _, worktree_counts = run_git(root, ["diff", "--numstat", "-z"])
    # `--staged` answers for the index, so only the index's counts are in scope; otherwise a file
    # edited before *and* after staging carries both, which is the whole change it holds.
    counts = (
        parse_numstat(staged_counts)
        if staged_only
        else merge_counts(parse_numstat(staged_counts), parse_numstat(worktree_counts))
    )
    index = read_index(root)
    files: list[dict[str, object]] = []
    for entry in entries:
        path = str(entry["path"])
        added, removed = counts.get(path, (0, 0))
        # `git diff --numstat` has nothing to say about a path the index has never held, so an
        # untracked file's size comes from the file itself - otherwise every new script reads `+0`.
        if entry["untracked"] and not added:
            added = count_lines(root / path)
        lines: set[int] = set()
        if entry["staged"]:
            lines.update(changed_lines(root, path, staged=True))
        if entry["unstaged"] and not staged_only:
            # A file edited again after staging has moved on two sides, and the symbols the reader
            # needs are on both of them; reading only the staged side would name the earlier edit.
            lines.update(changed_lines(root, path, staged=False))
        files.append(
            {
                "path": path,
                "status": _status_word(entry),
                "added": added,
                "removed": removed,
                "symbols": symbols_for(path, sorted(lines), index) if lines else [],
            }
        )
    return {
        "files": files,
        "added": sum(int(entry["added"]) for entry in files),
        "removed": sum(int(entry["removed"]) for entry in files),
        "staged": sum(1 for entry in entries if entry["staged"]),
        "untracked": sum(1 for entry in entries if entry["untracked"]),
    }


def _status_word(entry: dict[str, object]) -> str:
    """The one word the console column shows: an untracked file is not a staged one."""
    if entry["untracked"]:
        return "New"
    if entry["deleted"]:
        return "Del"
    if entry["staged"] and entry["unstaged"]:
        return "Both"
    return "Staged" if entry["staged"] else "Mod"


def print_report(payload: dict[str, object], limit: int) -> None:
    """The screen: a header, one line per file, and the symbol labels beside the change."""
    files = list(payload["files"])  # type: ignore[arg-type]
    if not files:
        print("diff_summary: the working tree is clean - nothing to describe.")
        return
    print(
        f"diff_summary: {len(files)} changed file(s), "
        f"{payload['staged']} staged, {payload['untracked']} untracked | "
        f"+{payload['added']} -{payload['removed']}"
    )
    width = max(len(str(entry["path"])) for entry in files[:limit])
    for entry in files[:limit]:
        symbols = list(entry["symbols"])  # type: ignore[arg-type]
        shown = ", ".join(symbols[:SYMBOL_LIMIT])
        if len(symbols) > SYMBOL_LIMIT:
            shown += f" (+{len(symbols) - SYMBOL_LIMIT})"
        if shown:
            tail = f"  {shown}"
        elif entry["status"] == "New":
            # Every declaration in a new file is new, so naming one would say nothing.
            tail = "  (new file)"
        elif str(entry["path"]).endswith(".gd"):
            # The index has declarations for this file and none of them moved: a body-only change,
            # which is worth saying because it tells the reviewer no signature changed.
            tail = "  (body only)"
        else:
            # Python, PowerShell and prose have no declarations in `Docs/symbols.tsv`, so the
            # counts are the whole answer and a note would be noise on every line of the report.
            tail = ""
        print(
            f"  {entry['status']:<6} {str(entry['path']):<{width}}  "
            f"+{entry['added']} -{entry['removed']}{tail}"
        )
    if len(files) > limit:
        print(f"  ... {len(files) - limit} more file(s); --limit raises this cap")


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="Describe the working change in one screen instead of dumping the diff.",
    )
    parser.add_argument("--root", default="", help="repository root (default: this file's parent)")
    parser.add_argument("--staged", action="store_true", help="only the changes staged for commit")
    parser.add_argument("--json", action="store_true", help="machine-readable summary")
    parser.add_argument(
        "--limit", type=int, default=DEFAULT_LIMIT, help=f"files printed (default {DEFAULT_LIMIT})"
    )
    arguments = parser.parse_args(argv)

    root = (
        pathlib.Path(arguments.root).resolve()
        if arguments.root
        else pathlib.Path(__file__).resolve().parent.parent
    )
    payload = describe(root, arguments.staged)
    if "error" in payload:
        print(f"diff_summary.py: {payload['error']}.", file=sys.stderr)
        return 2
    if arguments.json:
        print(json.dumps(payload, indent=2))
    else:
        print_report(payload, max(arguments.limit, 1))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
