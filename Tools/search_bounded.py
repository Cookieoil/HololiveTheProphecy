#!/usr/bin/env python3
"""A regex search whose answer is bounded, so a grep cannot spend the window it was run to save.

    python Tools/search_bounded.py "TODO"
    python Tools/search_bounded.py "deal_damage" --path Skills/ --limit 20
    python Tools/search_bounded.py "Card.play(" --fixed

Why this exists next to `rg`: a bare recursive grep is the single most expensive command a session
runs, because its output is proportional to the tree rather than to the question. One `rg` over this
checkout returns thousands of lines, and the turn that asked "where is this handled" pays for the
whole dump before it can read the three matches that mattered. So this tool caps the output at a
default of 60 hits, says how many it left out, and stops at the question - the same reason
`Tools/digest.ps1` exists for gate output and `Tools/repo_mcp.py` caps every tool result.

It is `find_refs.py`'s sibling, not its duplicate: `find_refs` answers "who uses this symbol" and
labels each hit with the declaration enclosing it, while this answers "where does this text appear"
for a pattern the symbol index cannot name - a prompt string, a JSON key, a TODO. Generated and
third-party trees (`Docs/`, `addons/`, `reports/`, `Trash/`, `.godot`, `.venv`, `.git`,
`node_modules`) are skipped for the same reason they are there: a hit nobody can act on is a line
the caller has to skip.

Finding nothing is a real answer, so it exits 0 with a `no matches` line rather than an error code
a caller would read as a failed search. Exit 2 is a pattern or a path the tool cannot use - a pattern
that will not compile, a path that does not exist, or a path that resolves outside the checkout, so a
search can never be widened past the root it was given.

Output is `path:line: text`, one hit per line, the text trimmed to one screen-safe length. The
trailing line is the count, and whether the cap hid the rest.
"""

from __future__ import annotations

import argparse
import os
import pathlib
import re
import sys

# The trees a hit cannot be acted on: third-party, generated, retired, and the machinery of the
# checkout itself. Kept in step with `find_refs.py` so the two search tools agree on what is source.
SKIPPED_DIRECTORIES = frozenset(
    {".git", ".godot", ".venv", "addons", "Docs", "node_modules", "Playground", "reports", "Trash"}
)
# A hit inside a texture, a font or an archive is not text a caller can read, and decoding one is
# how a search tool spends its time on the biggest files in the tree.
SKIPPED_SUFFIXES = frozenset(
    {
        ".png", ".jpg", ".jpeg", ".webp", ".gif", ".ico",
        ".ttf", ".otf", ".woff", ".woff2",
        ".wav", ".ogg", ".mp3", ".m4a",
        ".zip", ".7z", ".gz", ".xlsx", ".xlsm", ".pdf",
        ".res", ".import", ".scn",
    }
)
MAX_FILE_BYTES = 1_000_000
DEFAULT_LIMIT = 60
MAX_TEXT = 200
# The generated `.uid` sidecars are one line each and match almost any bare name, so they are the
# noise that makes a capped search useless.
SKIPPED_NAME_SUFFIX = ".uid"
# Caches a Python tool leaves behind: a hit in one is a hit in a third-party package that the same
# source is installed from. `.venv` is matched by prefix because a checkout can hold more than one
# (`.venv-1` beside `.venv`), and searching the wrong one answers with installed copies of the code.
SKIPPED_CACHE_DIRECTORIES = frozenset(
    {"__pycache__", ".ruff_cache", ".pytest_cache", ".mypy_cache", ".idea", ".temp"}
)
SKIPPED_DIRECTORY_PREFIXES = (".venv",)


def skipped_directory(name: str) -> bool:
    """Whether a directory holds nothing a caller can act on: generated, third-party or a cache."""
    return (
        name in SKIPPED_DIRECTORIES
        or name in SKIPPED_CACHE_DIRECTORIES
        or name.startswith(SKIPPED_DIRECTORY_PREFIXES)
    )


def is_source(path: pathlib.Path) -> bool:
    """Whether a file is text this tool should read, by suffix and size only."""
    if path.suffix.lower() in SKIPPED_SUFFIXES:
        return False
    if path.name.endswith(SKIPPED_NAME_SUFFIX):
        return False
    try:
        return path.stat().st_size <= MAX_FILE_BYTES
    except OSError:
        return False


def candidate_files(root: pathlib.Path, targets: list[str]) -> list[pathlib.Path]:
    """Every readable file under the requested targets (default: the whole root), in a stable order.

    A target may be a directory or a single file: naming `Tools/repo_mcp.py` must search that one
    file and not silently fall back to the tree, which would answer a narrower question with a
    wider result set. A target must also stay inside the root, so `--path ../` can never widen a
    question about this checkout into the rest of the disk. Each file appears once even when the
    targets overlap (`--path Tools --path Tools/repo_mcp.py`), or its matches would be counted twice.
    """
    anchor = root.resolve()
    roots: list[pathlib.Path] = []
    for target in targets or ["."]:
        resolved = (anchor / target).resolve()
        if resolved != anchor and anchor not in resolved.parents:
            raise PermissionError(target)
        if not resolved.exists():
            raise FileNotFoundError(target)
        roots.append(resolved)
    found: list[pathlib.Path] = []
    seen: set[pathlib.Path] = set()

    def collect(candidate: pathlib.Path) -> None:
        if candidate not in seen:
            seen.add(candidate)
            found.append(candidate)

    for base in roots:
        if base.is_file():
            collect(base)
            continue
        for directory, subdirectories, filenames in os.walk(base):
            subdirectories[:] = sorted(
                name for name in subdirectories if not skipped_directory(name)
            )
            for filename in sorted(filenames):
                candidate = pathlib.Path(directory) / filename
                if is_source(candidate):
                    collect(candidate)
    return found


def display_path(path: pathlib.Path, root: pathlib.Path) -> str:
    """The path as the caller wrote it: relative to the root, with forward slashes."""
    try:
        return path.resolve().relative_to(root.resolve()).as_posix()
    except ValueError:
        return path.as_posix()


def search(root: pathlib.Path, pattern: re.Pattern[str], targets: list[str], limit: int) -> str:
    """The bounded report: every hit up to `limit`, then the count and what the cap left out."""
    hits: list[str] = []
    files: set[str] = set()
    total = 0
    for path in candidate_files(root, targets):
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        label = display_path(path, root)
        for number, line in enumerate(text.splitlines(), start=1):
            if not pattern.search(line):
                continue
            total += 1
            files.add(label)
            if len(hits) < limit:
                snippet = " ".join(line.split())
                if len(snippet) > MAX_TEXT:
                    snippet = snippet[:MAX_TEXT] + "..."
                hits.append(f"{label}:{number}: {snippet}")
    if total == 0:
        return "no matches"
    summary = f"{total} match(es) in {len(files)} file(s)"
    if total > len(hits):
        summary += f"; showing the first {len(hits)} - narrow the pattern or raise --limit"
    return "\n".join([*hits, "", summary])


def build_pattern(text: str, fixed: bool, ignore_case: bool) -> re.Pattern[str]:
    """The caller's text as a compiled pattern, or a `ValueError` naming why it cannot be one."""
    source = re.escape(text) if fixed else text
    flags = re.IGNORECASE if ignore_case else 0
    try:
        return re.compile(source, flags)
    except re.error as refusal:
        raise ValueError(f"`{text}` is not a usable regular expression: {refusal}") from refusal


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="A regex search whose answer is bounded.")
    parser.add_argument("pattern", help="The regular expression (or literal, with --fixed) to find.")
    parser.add_argument("--root", default=".", help="The checkout to search (default: cwd).")
    parser.add_argument(
        "--path",
        action="append",
        default=[],
        help="A file or directory to search; repeatable (default: the whole root).",
    )
    parser.add_argument("--limit", type=int, default=DEFAULT_LIMIT, help="Hits printed (default 60).")
    parser.add_argument("--fixed", action="store_true", help="Treat the pattern as literal text.")
    parser.add_argument("--ignore-case", action="store_true", help="Match without regard to case.")
    arguments = parser.parse_args(argv)

    root = pathlib.Path(arguments.root)
    if not root.is_dir():
        print(f"search_bounded: {arguments.root} is not a directory", file=sys.stderr)
        return 2
    anchor = root.resolve()
    try:
        pattern = build_pattern(arguments.pattern, arguments.fixed, arguments.ignore_case)
    except ValueError as refusal:
        print(f"search_bounded: {refusal}", file=sys.stderr)
        return 2
    limit = max(1, min(arguments.limit, 500))
    try:
        report = search(root, pattern, arguments.path, limit)
    except FileNotFoundError as missing:
        print(f"search_bounded: no such path `{missing.args[0]}` under {anchor}", file=sys.stderr)
        return 2
    except PermissionError as outside:
        print(
            f"search_bounded: `{outside.args[0]}` resolves outside {anchor} - "
            "name a path inside the checkout",
            file=sys.stderr,
        )
        return 2
    print(report)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
