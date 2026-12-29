#!/usr/bin/env python3
"""Copy-paste proliferation gate: refuses a change that clones a function or a block that
already exists in the tree instead of reusing its owner.

GitClear's AI code-quality research (2025-2026) measured duplicated code blocks up ~81%
while refactoring fell ~70%: the shortest path to green is copying the helper already in
view. No single-file gate sees this - every file is valid and every cap is met - so the
clone is judged here, diff-scoped: only functions and blocks a change *adds* are compared
against the rest of the tree and against each other, so legacy duplicates stay green while
a new copy-paste is refused.

Scope: first-party `.gd` under `Core/`, `Managers/`, `Scenes/`, `Skills/`. `Tools/`,
`GDTest/`, `addons/` and scratch space are out of scope.

Usage:
    python Tools/clone_check.py --diff                   # working tree vs HEAD
    python Tools/clone_check.py --diff --staged          # what a commit would carry
    python Tools/clone_check.py --diff --base origin/main
    python Tools/clone_check.py --tree                   # every duplicate pair, report only

Exit codes: 0 clean, 1 at least one clone (or `--base` could not be diffed).
"""

from __future__ import annotations

import argparse
import difflib
import pathlib
import re
import subprocess
import sys
from typing import NamedTuple

GAME_DIRS = ("Core", "Managers", "Scenes", "Skills")
TOOL_DIRS = ("GDTest", "Tools")
DIFF_DIRS = GAME_DIRS + TOOL_DIRS
EXCLUDED_PARTS = {"addons", ".godot", "Trash", "bin", "reports", "__pycache__", "Playground"}
SCRIPT_SUFFIX = ".gd"

## Minimum normalised body lines before a function is compared: a 3-line getter is too
## short for a similarity ratio to mean anything.
MIN_BODY_LINES = 8
## Ratio at which two bodies are a clone; exact copies score 1.0 and the threshold leaves
## room for a renamed local while catching a pasted helper.
CLONE_SIMILARITY = 0.9
## Bodies whose lengths differ by more than this are never compared.
MAX_LENGTH_DIFF = 4
## A normalised line shorter than this is too generic to pull two bodies together.
ANCHOR_MIN_CHARS = 14
## How many shared anchor lines a candidate pair needs before the ratio is computed.
MIN_SHARED_ANCHORS = 3
## Contiguous added lines that form a duplicated block: the inline copy-paste shape.
MIN_BLOCK_LINES = 10
## Tests and tools may repeat a longer fixture shape before it is a copy-paste clone.
TOOL_MIN_BLOCK_LINES = 14
## A duplicated window needs statement shape and distinct lines, so a declaration table
## of near-identical `const` rows never reads as a copy-paste.
MIN_WINDOW_STATEMENTS = 4
MIN_WINDOW_DISTINCT = 6

FUNC_START = re.compile(r"^(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(")
TOP_LEVEL = re.compile(
    r"^(?:func |static func |#region|#endregion|class_name|extends|@|const |var |enum |signal |##)"
)
STRING_LITERAL = re.compile(r'"(?:[^"\\]|\\.)*"|\'(?:[^\'\\]|\\.)*\'')
NUMBER = re.compile(r"\b\d+(?:\.\d+)?\b")
WHITESPACE = re.compile(r"\s+")
DIFF_FILE_HEADER = re.compile(r"^diff --git a/(.+?) b/(.+)$")
DIFF_HUNK = re.compile(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@")
STATEMENT_HINT = re.compile(r"[=(]|^return\b|^if\b|^elif\b|^for\b|^while\b|^match\b")


class Func(NamedTuple):
    """One top-level function: its file, name, declaration line and normalised body."""

    path: str
    name: str
    line: int
    body: tuple[str, ...]
    end: int


def _rel(path: pathlib.Path, root: pathlib.Path) -> str:
    return path.relative_to(root).as_posix()


def _comment_start(line: str) -> int:
    """Index of the first `#` outside a quoted literal, or -1 (text in a string is data)."""
    quote = ""
    escaped = False
    for index, char in enumerate(line):
        if escaped:
            escaped = False
        elif char == "\\":
            escaped = True
        elif quote:
            if char == quote:
                quote = ""
        elif char in "\"'":
            quote = char
        elif char == "#":
            return index
    return -1


def normalise(line: str) -> str:
    """One code line stripped of comment, literal value and spacing, or "" when skipped.

    Literals and numbers collapse to `S` and `N` so a copied helper with a different
    constant still reads as the same shape; comments, blanks and annotations are skipped
    because none of them is behaviour.
    """
    text = line.strip()
    if not text or text.startswith("#") or text.startswith("@"):
        return ""
    start = _comment_start(text)
    if start >= 0:
        text = text[:start].rstrip()
    if not text:
        return ""
    text = STRING_LITERAL.sub("S", text)
    text = NUMBER.sub("N", text)
    return WHITESPACE.sub(" ", text)


def extract_functions(path: str, text: str) -> list[Func]:
    """Every top-level function in one script, its body normalised and empty lines dropped."""
    lines = text.splitlines()
    found: list[Func] = []
    index = 0
    while index < len(lines):
        match = FUNC_START.match(lines[index])
        if not match:
            index += 1
            continue
        end = index + 1
        while end < len(lines) and not TOP_LEVEL.match(lines[end]):
            end += 1
        body = tuple(n for n in (normalise(line) for line in lines[index + 1:end]) if n)
        found.append(Func(path, match.group(1), index + 1, body, end))
        index = max(end, index + 1)
    return found


def _iter_scripts(
    root: pathlib.Path, directories: tuple[str, ...] = DIFF_DIRS
) -> list[pathlib.Path]:
    scripts: list[pathlib.Path] = []
    for directory in directories:
        base = root / directory
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*" + SCRIPT_SUFFIX)):
            if path.is_file() and not EXCLUDED_PARTS.intersection(path.parts):
                scripts.append(path)
    return scripts


def _read(path: pathlib.Path) -> str:
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def _staged_text(root: pathlib.Path, rel: str) -> str | None:
    """The index blob for `rel`, or None when the path is not in the index."""
    try:
        completed = subprocess.run(
            ["git", "-C", str(root), "show", f":{rel}"],
            capture_output=True, text=True, encoding="utf-8", errors="replace", check=False,
        )
    except OSError:
        return None
    return completed.stdout if completed.returncode == 0 else None


def _staged_sources(root: pathlib.Path, paths: list[str]) -> dict[str, str]:
    """Index content for every path the diff touches, so `--staged` judges staged bytes."""
    sources: dict[str, str] = {}
    for rel in sorted(set(paths)):
        text = _staged_text(root, rel)
        if text is not None:
            sources[rel] = text
    return sources


def _source(root: pathlib.Path, rel: str, staged: dict[str, str]) -> str:
    if rel in staged:
        return staged[rel]
    return _read(root / rel)


def _added_lines(diff_text: str) -> dict[str, list[tuple[int, str]]]:
    """`path -> [(line_no, text)]` for every line a unified diff adds."""
    added: dict[str, list[tuple[int, str]]] = {}
    path = ""
    line_no = 0
    for raw in diff_text.splitlines():
        header = DIFF_FILE_HEADER.match(raw)
        if header:
            path = header.group(2).strip()
            continue
        if raw.startswith("+++ "):
            candidate = raw[4:].strip()
            path = candidate[2:] if candidate.startswith("b/") else ""
            continue
        if raw.startswith("--- "):
            continue
        hunk = DIFF_HUNK.match(raw)
        if hunk:
            line_no = int(hunk.group(1))
            continue
        if not path:
            continue
        if raw.startswith("+"):
            added.setdefault(path, []).append((line_no, raw[1:]))
            line_no += 1
        elif raw.startswith(" "):
            line_no += 1
    return added


def _in_scope(path: str) -> bool:
    return path.endswith(SCRIPT_SUFFIX) and path.startswith(tuple(section + "/" for section in DIFF_DIRS))


def _min_block_lines(path: str) -> int:
    return TOOL_MIN_BLOCK_LINES if path.startswith(tuple(section + "/" for section in TOOL_DIRS)) else MIN_BLOCK_LINES


def _candidate_functions(
    root: pathlib.Path, added: dict[str, list[tuple[int, str]]], staged: dict[str, str]
) -> list[Func]:
    """Functions whose `func` line this change adds: the only shape judged as new."""
    candidates: list[Func] = []
    for path, entries in sorted(added.items()):
        if not _in_scope(path):
            continue
        added_numbers = {line_no for line_no, _ in entries}
        text = _source(root, path, staged)
        for entry in extract_functions(path, text):
            if entry.line in added_numbers and len(entry.body) >= MIN_BODY_LINES:
                candidates.append(entry)
    return candidates


def _corpus(
    root: pathlib.Path, staged: dict[str, str], directories: tuple[str, ...] = DIFF_DIRS
) -> list[Func]:
    corpus: list[Func] = []
    for script in _iter_scripts(root, directories):
        rel = _rel(script, root)
        corpus.extend(extract_functions(rel, _source(root, rel, staged)))
    return corpus


def _anchor_index(corpus: list[Func]) -> dict[str, list[int]]:
    anchors: dict[str, list[int]] = {}
    for index, entry in enumerate(corpus):
        for line in entry.body:
            if len(line) >= ANCHOR_MIN_CHARS:
                anchors.setdefault(line, []).append(index)
    return anchors


def _clone_pairs(
    candidates: list[Func], corpus: list[Func], anchors: dict[str, list[int]]
) -> list[tuple[Func, Func, float]]:
    """`(candidate, match, ratio)` for each candidate that duplicates a corpus function."""
    pairs: list[tuple[Func, Func, float]] = []
    for candidate in candidates:
        best: tuple[float, Func | None] = (0.0, None)
        seen: set[tuple[str, int]] = set()
        for line in candidate.body:
            if len(line) < ANCHOR_MIN_CHARS:
                continue
            for index in anchors.get(line, []):
                other = corpus[index]
                key = (other.path, other.line)
                if key == (candidate.path, candidate.line) or key in seen:
                    continue
                seen.add(key)
                if abs(len(other.body) - len(candidate.body)) > MAX_LENGTH_DIFF:
                    continue
                shared = sum(1 for item in candidate.body if len(item) >= ANCHOR_MIN_CHARS and item in other.body)
                if shared < MIN_SHARED_ANCHORS:
                    continue
                ratio = difflib.SequenceMatcher(None, candidate.body, other.body).ratio()
                if ratio >= CLONE_SIMILARITY and ratio > best[0]:
                    best = (ratio, other)
        if best[1] is not None:
            pairs.append((candidate, best[1], best[0]))
    return pairs


def _function_messages(pairs: list[tuple[Func, Func, float]]) -> list[str]:
    messages: list[str] = []
    for candidate, match, ratio in sorted(pairs, key=lambda item: (item[0].path, item[0].line)):
        messages.append(
            f"{candidate.path}:{candidate.line}: ERROR: new function `{candidate.name}` duplicates "
            f"`{match.path}:{match.line}` (`{match.name}`, {ratio:.0%} of {len(candidate.body)} "
            "normalised lines identical) - reuse the original or move the shared helper to its owner."
        )
    return messages


def _run_windows(
    path: str, run: list[tuple[int, str]]
) -> list[tuple[str, int, tuple[str, ...]]]:
    windows: list[tuple[str, int, tuple[str, ...]]] = []
    width = _min_block_lines(path)
    for start in range(0, len(run) - width + 1):
        window = tuple(norm for _, norm in run[start:start + width])
        statements = sum(1 for line in window if STATEMENT_HINT.search(line))
        if statements < MIN_WINDOW_STATEMENTS or len(set(window)) < MIN_WINDOW_DISTINCT:
            continue
        windows.append((path, run[start][0], window))
    return windows


def _block_windows(
    added: dict[str, list[tuple[int, str]]]
) -> list[tuple[str, int, tuple[str, ...]]]:
    """Every `MIN_BLOCK_LINES` window inside a contiguous run of added lines."""
    windows: list[tuple[str, int, tuple[str, ...]]] = []
    for path, entries in sorted(added.items()):
        if not _in_scope(path):
            continue
        run: list[tuple[int, str]] = []
        for line_no, text in [*entries, (0, "")]:
            norm = normalise(text)
            if norm and (not run or line_no == run[-1][0] + 1):
                run.append((line_no, norm))
                continue
            windows.extend(_run_windows(path, run))
            run = [(line_no, norm)] if norm else []
    return windows


def _tree_windows(
    root: pathlib.Path, added: dict[str, list[tuple[int, str]]], staged: dict[str, str]
) -> dict[tuple[str, ...], tuple[str, int]]:
    """The first `(path, line)` for every duplicated-block window in the tree.

    Runs break at the lines the change adds (their windows are judged as new) and at
    blank/comment lines, mirroring `_block_windows` - a skipped line never stitches the
    lines on either side of it into a window that does not exist in either file.
    """
    index: dict[tuple[str, ...], tuple[str, int]] = {}
    for script in _iter_scripts(root):
        rel = _rel(script, root)
        skip = {line_no for line_no, _ in added.get(rel, [])}
        run: list[tuple[int, str]] = []
        for line_no, line in enumerate(_source(root, rel, staged).splitlines(), start=1):
            norm = "" if line_no in skip else normalise(line)
            if norm and (not run or line_no == run[-1][0] + 1):
                run.append((line_no, norm))
                continue
            _index_run(index, rel, run)
            run = [(line_no, norm)] if norm else []
        _index_run(index, rel, run)
    return index


def _index_run(
    index: dict[tuple[str, ...], tuple[str, int]], rel: str, run: list[tuple[int, str]]
) -> None:
    for width in sorted({MIN_BLOCK_LINES, TOOL_MIN_BLOCK_LINES}):
        for start in range(0, len(run) - width + 1):
            window = tuple(norm for _, norm in run[start:start + width])
            index.setdefault(window, (rel, run[start][0]))


def _block_messages(
    windows: list[tuple[str, int, tuple[str, ...]]],
    tree: dict[tuple[str, ...], tuple[str, int]],
    covered: list[tuple[str, int, int]],
) -> list[str]:
    messages: list[str] = []
    seen: set[tuple[str, int]] = set()
    own: dict[tuple[str, ...], tuple[str, int]] = {}
    for path, start, window in windows:
        width = len(window)
        if any(path == span[0] and start >= span[1] and start + width - 1 <= span[2] for span in covered):
            continue
        match = tree.get(window) or own.get(window)
        if match is not None and match != (path, start):
            if (path, start) not in seen:
                seen.add((path, start))
                messages.append(
                    f"{path}:{start}: ERROR: this change copies a {width}-line block that "
                    f"already exists at {match[0]}:{match[1]} - reuse it or extract the shared owner "
                    "instead of duplicating it."
                )
            continue
        own.setdefault(window, (path, start))
    return messages


def diff_duplicates(
    root: pathlib.Path,
    diff_text: str,
    extra: list[tuple[str, int, str]] | None = None,
    staged: bool = False,
) -> list[str]:
    """Every clone a change introduces: new functions and new blocks, judged against the tree."""
    added = _added_lines(diff_text)
    for path, line_no, text in extra or []:
        added.setdefault(path, []).append((line_no, text))
    sources = _staged_sources(root, list(added)) if staged else {}
    candidates = _candidate_functions(root, added, sources)
    corpus = _corpus(root, sources)
    pairs = _clone_pairs(candidates, corpus, _anchor_index(corpus))
    candidate_keys = {(entry.path, entry.line) for entry in candidates}
    pairs = _drop_symmetric(pairs, candidate_keys)
    flagged = {(pair[0].path, pair[0].line) for pair in pairs}
    for index, first in enumerate(candidates):
        for second in candidates[index + 1:]:
            key = (second.path, second.line)
            if key in flagged or (first.path, first.line) in flagged or abs(len(first.body) - len(second.body)) > MAX_LENGTH_DIFF:
                continue
            ratio = difflib.SequenceMatcher(None, first.body, second.body).ratio()
            if ratio >= CLONE_SIMILARITY:
                pairs.append((second, first, ratio))
                flagged.add(key)
    messages = _function_messages(pairs)
    covered = [
        (entry.path, entry.line, entry.end)
        for pair in pairs
        for entry in (pair[0], pair[1])
    ]
    messages.extend(_block_messages(_block_windows(added), _tree_windows(root, added, sources), covered))
    return messages


def _drop_symmetric(
    pairs: list[tuple[Func, Func, float]], candidate_keys: set[tuple[str, int]]
) -> list[tuple[Func, Func, float]]:
    """One message per clone pair: two new copies name the later one, never both directions."""
    kept: list[tuple[Func, Func, float]] = []
    for candidate, match, ratio in pairs:
        match_key = (match.path, match.line)
        candidate_key = (candidate.path, candidate.line)
        if match_key in candidate_keys and candidate_key < match_key:
            continue
        kept.append((candidate, match, ratio))
    return kept


def tree_duplicates(root: pathlib.Path, limit: int = 5) -> list[str]:
    """Duplicate function pairs in the game tree, as `ratio path:line name <-> path:line name`."""
    corpus = [
        entry for entry in _corpus(root, {}, GAME_DIRS) if len(entry.body) >= MIN_BODY_LINES
    ]
    pairs = _clone_pairs(corpus, corpus, _anchor_index(corpus))
    rows = [
        f"{ratio:.0%}  {candidate.path}:{candidate.line} `{candidate.name}` <-> "
        f"{match.path}:{match.line} `{match.name}`"
        for candidate, match, ratio in sorted(pairs, key=lambda item: (-item[2], item[0].path, item[0].line))
    ]
    return rows[:limit]


def tree_duplicate_count(root: pathlib.Path) -> int:
    """Unique duplicate function pairs left in the game tree, for the legacy ratchet."""
    corpus = [
        entry for entry in _corpus(root, {}, GAME_DIRS) if len(entry.body) >= MIN_BODY_LINES
    ]
    pairs = _clone_pairs(corpus, corpus, _anchor_index(corpus))
    unique = {
        tuple(sorted(((candidate.path, candidate.line), (match.path, match.line))))
        for candidate, match, _ratio in pairs
    }
    return len(unique)


def _git_diff(root: pathlib.Path, staged: bool, base: str | None) -> str | None:
    args = ["git", "-C", str(root), "diff", "-U0", "--no-color", "--no-ext-diff"]
    if base is not None:
        args.append(f"{base}...HEAD")
    else:
        if staged:
            args.append("--cached")
        args.append("HEAD")
    try:
        completed = subprocess.run(
            args, capture_output=True, text=True, encoding="utf-8", errors="replace", check=False
        )
    except OSError:
        return None
    if completed.returncode != 0:
        return None
    return completed.stdout


def _untracked_lines(root: pathlib.Path) -> list[tuple[str, int, str]]:
    try:
        completed = subprocess.run(
            ["git", "-C", str(root), "ls-files", "--others", "--exclude-standard"],
            capture_output=True, text=True, encoding="utf-8", errors="replace", check=False,
        )
    except OSError:
        return []
    if completed.returncode != 0:
        return []
    found: list[tuple[str, int, str]] = []
    for raw in completed.stdout.splitlines():
        rel = raw.strip()
        if not rel.endswith(SCRIPT_SUFFIX) or not (root / rel).is_file():
            continue
        for line_no, line in enumerate(_read(root / rel).splitlines(), start=1):
            found.append((rel, line_no, line))
    return found


def main() -> int:
    parser = argparse.ArgumentParser(description="Refuse a change that clones a function or block.")
    parser.add_argument("--root", type=pathlib.Path, default=pathlib.Path(__file__).resolve().parent.parent)
    parser.add_argument("--diff", action="store_true", help="Judge what the working change adds.")
    parser.add_argument("--staged", action="store_true", help="With --diff: judge the index.")
    parser.add_argument("--base", default=None, help="With --diff: judge `<base>...HEAD`.")
    parser.add_argument("--tree", action="store_true", help="Report every duplicate pair (never fails).")
    args = parser.parse_args()
    root = args.root.resolve()
    if args.tree:
        rows = tree_duplicates(root, limit=50)
        print("\n".join(rows) if rows else "clone_check: no duplicated function in the game tree.")
        return 0
    diff_text = _git_diff(root, args.staged, args.base)
    if diff_text is None:
        if args.base is not None:
            print(f"clone_check: could not diff `{args.base}...HEAD` (is the ref fetched?).")
            return 1
        print("clone_check: no git baseline to compare against (no HEAD, or git missing).")
        return 0
    messages = diff_duplicates(
        root, diff_text, None if args.staged else _untracked_lines(root), staged=args.staged
    )
    if messages:
        print("\n".join(messages))
        print(f"\nclone_check failed: {len(messages)} clone(s) added - reuse the existing owner.")
        return 1
    print("clone_check passed: this change adds no duplicated function or block.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
