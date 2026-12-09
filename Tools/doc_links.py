#!/usr/bin/env python3
"""Doc-rot gate: a repository path a steering document names must still exist.

`AGENTS.md`, `.clinerules`, `GLOSSARY.md` and everything under `.agents/` and `.cline/`
are the instructions an agent acts on, and a path written there is a promise: if
`Tools/quick_check.ps1` is gone, the sentence that sends a reader to it is wrong.
Nothing else in the repository ever reads those files - the navigation index parses
only `.gd` and `.tscn` - so a rename or a delete leaves the steering text pointing at
nothing, and the cost lands on the next session as a reference it has to resolve by
hand before it can trust any of the surrounding prose.

What counts as a promise:
  * a markdown link target, `[text](path)`, with any `#anchor` dropped
  * a backticked token shaped like a repository path, i.e. it contains a `/` and ends
    with a known source/config extension

What is deliberately ignored: a directory (`Core/`), a glob or template
(`Tools/<module>_test.py`), and a token carrying arguments
(``python Tools/line_godot_slop.py --strict``) - none of those names one file.

Spelling is checked segment by segment too, because this gate has to answer for the
case-sensitive Linux runner as well as for a Windows checkout that would resolve
either spelling happily (`Docs/scripts.md` for `Docs/SCRIPTS.md` reads as a pass
here and as a 404 there). A path git ignores is not judged: no clone carries it, so
naming it promises nothing - which is what keeps a green run here from turning red on
the runner (`reports/` output, a `.vscode/` task only this machine has).

Usage:
    python Tools/doc_links.py            # repo root inferred from this file
    python Tools/doc_links.py --root .   # explicit root

Exit codes: 0 every named path resolves, 1 at least one does not.
"""

from __future__ import annotations

import argparse
import pathlib
import re
import subprocess
import sys

# The steering set: the always-loaded files plus every document reached on demand.
# README.md is left out on purpose - it is addressed to a player or a contributor and
# a stale path there is a documentation bug the review sees, not an instruction an
# agent follows blind.
DOC_FILES = ("AGENTS.md", ".clinerules", "GLOSSARY.md")
DOC_DIRS = (".agents", ".cline")

# An extension is what tells a path apart from a sentence: without one, `Core/` and
# `see the HUD folder` would be indistinguishable.
PATH_EXTENSIONS = (
    ".gd", ".tscn", ".tres", ".py", ".json", ".md", ".sql", ".ts", ".ps1", ".yml",
    ".yaml", ".toml", ".cfg", ".po", ".pot", ".tsv", ".csv", ".txt", ".sh", ".example",
)

# A repository path: at least one `/`, and no space, glob, brace or angle bracket -
# each of those marks a shape or a command rather than one file.
PATH_SHAPE = re.compile(r"^\.{0,2}/?[A-Za-z0-9_.\-]+(?:/[A-Za-z0-9_.\-]+)+$")
MARKDOWN_LINK = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")
BACKTICK = re.compile(r"`([^`\n]+)`")

# A URL or a bare anchor is not a repository path.
EXTERNAL_PREFIXES = ("http://", "https://", "mailto:", "#")

# The gitignored shapes a document may name without promising them: `reports/` is absent
# until a gate has run and `.vscode/` never leaves the machine that wrote it, so requiring
# either would make a fresh clone fail the gate that reads the docs. This tuple is only the
# fallback for a checkout with no git to ask - `_git_ignored` answers the real question.
IGNORED_PREFIXES = ("reports/", ".vscode/")


def _documents(root: pathlib.Path) -> list[pathlib.Path]:
    """Every steering document, in a stable order so two runs agree."""
    found: list[pathlib.Path] = []
    for name in DOC_FILES:
        candidate = root / name
        if candidate.is_file():
            found.append(candidate)
    for directory in DOC_DIRS:
        base = root / directory
        if base.is_dir():
            found.extend(sorted(path for path in base.rglob("*.md") if path.is_file()))
    return found


def _normalise(target: str) -> str | None:
    """The repository-relative path a reference names, or None when it names none."""
    cleaned = target.strip()
    if not cleaned or cleaned.startswith(EXTERNAL_PREFIXES):
        return None
    cleaned = cleaned.split("#", 1)[0]
    if cleaned.startswith("<") and cleaned.endswith(">"):
        cleaned = cleaned[1:-1]
    if cleaned.startswith("res://"):
        cleaned = cleaned[len("res://"):]
    if cleaned.startswith(IGNORED_PREFIXES):
        return None
    if not PATH_SHAPE.match(cleaned):
        return None
    if not cleaned.lower().endswith(PATH_EXTENSIONS):
        return None
    return cleaned


def _case_mismatch(base: pathlib.Path, parts: tuple[str, ...]) -> str:
    """The first segment that exists only in another case, spelled as it is on disk, or ''."""
    current = base
    for part in parts:
        if part in ("", "."):
            continue
        if part == "..":
            current = current.parent
            continue
        try:
            entries = {entry.name: entry for entry in current.iterdir()}
        except OSError:
            return ""
        if part in entries:
            current = entries[part]
            continue
        # Absent here: the existence check reports that, so spelling is not the story.
        # Returned as the disk spells it, because that is the name to copy into the
        # document - echoing back the document's own spelling names nothing to fix.
        on_disk = [name for name in entries if name.lower() == part.lower()]
        if not on_disk:
            return ""
        return on_disk[0]
    return ""


def _bases(root: pathlib.Path, doc: pathlib.Path) -> list[pathlib.Path]:
    """Where a reference may be rooted: the document's directory, then each ancestor.

    A document names its neighbours relative to itself - `.agents/skills/diagnose.md`
    writes `runbooks/ui-proof.md`, not the full path from the root - so walking the
    ancestors is what makes that shorthand resolve instead of failing falsely.
    """
    chain: list[pathlib.Path] = []
    current = doc.parent
    while True:
        chain.append(current)
        if current == root or current.parent == current:
            break
        current = current.parent
    return chain


def _in_repo_relatives(root: pathlib.Path, doc: pathlib.Path, cleaned: str) -> list[str]:
    """The root-relative readings of one reference, in the order `_resolve` tries them.

    Each base is a directory the document may be addressing from, so `runbooks/ui-proof.md`
    written inside `.agents/skills/` has one reading while a root-relative path has several.
    A reading outside the repository is dropped: git cannot answer for it.
    """
    parts = pathlib.PurePosixPath(cleaned).parts
    resolved_root = root.resolve()
    relatives: list[str] = []
    for base in _bases(root, doc):
        try:
            candidate = base.joinpath(*parts).resolve()
            relatives.append(candidate.relative_to(resolved_root).as_posix())
        except (OSError, ValueError):
            continue
    return relatives


def _git_ignored(root: pathlib.Path, relatives: list[str]) -> set[str]:
    """Which of these paths git ignores, i.e. which ones a clone cannot have at all.

    One batched `git check-ignore` call: the alternative, a process per reference, costs
    about a second on every run of a gate that sits in the edit loop. A path git *tracks* is
    never reported ignored, which is the answer wanted - a tracked file is in every clone and
    is a promise whatever the ignore file says about it.
    """
    if not relatives:
        return set()
    try:
        done = subprocess.run(
            ["git", "-C", str(root), "check-ignore", "--stdin"],
            input="\n".join(relatives),
            capture_output=True,
            text=True,
            check=False,
        )
    except (OSError, subprocess.SubprocessError):
        return set()
    # 0 means at least one path is ignored and 1 means none is; anything else is git
    # declining to answer (not a repository, a bad invocation) and must not fail the gate.
    if done.returncode not in (0, 1):
        return set()
    return {line.strip() for line in done.stdout.splitlines() if line.strip()}


def _resolve(
    root: pathlib.Path,
    doc: pathlib.Path,
    cleaned: str,
    ignored: set[str] | frozenset[str] = frozenset(),
) -> str | None:
    """None when the reference resolves, else the reason it does not."""
    parts = pathlib.PurePosixPath(cleaned).parts
    resolved_root = root.resolve()
    judged = False
    for base in _bases(root, doc):
        candidate = base.joinpath(*parts)
        try:
            relative = candidate.resolve().relative_to(resolved_root).as_posix()
        except (OSError, ValueError):
            # Outside the repository: nothing this gate can promise about it.
            continue
        # Git ignores it, so no clone carries it: the document names something ephemeral
        # and judging it would redden the runner for prose that is correct here.
        if relative in ignored:
            return None
        judged = True
        # Spelling is judged before existence, and by listing the directories instead of
        # asking the filesystem: on a case-sensitive checkout `Tools/Tool.py` simply does
        # not exist, so an existence-first check would report "missing" and hide the
        # one-word fix - and the two platforms would disagree about the same reference.
        mismatch = _case_mismatch(base, parts)
        if mismatch:
            return f"is spelled `{mismatch}` on disk, so a case-sensitive checkout breaks"
        if not candidate.exists():
            continue
        return None
    # Every candidate escaped the repository, so no reading of this reference is in scope.
    return "does not exist" if judged else None


def check(root: pathlib.Path) -> tuple[list[str], int]:
    """Problems found, and how many references resolved.

    The count is what keeps a gate that has stopped seeing references at all (a
    renamed document, a pattern that no longer matches) from reporting a green zero.
    """
    problems: list[str] = []
    checked = 0
    # Gathered first, so git is asked once about every reading of every reference instead
    # of once per reference; `_resolve` then only consumes the answer.
    references: list[tuple[pathlib.Path, str, int, str, str]] = []
    for doc in _documents(root):
        rel = doc.relative_to(root).as_posix()
        for number, line in enumerate(doc.read_text(encoding="utf-8").splitlines(), 1):
            targets = [match.group(1) for match in MARKDOWN_LINK.finditer(line)]
            targets += [match.group(1) for match in BACKTICK.finditer(line)]
            for target in targets:
                cleaned = _normalise(target)
                if cleaned is None:
                    continue
                references.append((doc, rel, number, target, cleaned))
    ignored = _git_ignored(
        root,
        sorted({reading for doc, _, _, _, cleaned in references
                for reading in _in_repo_relatives(root, doc, cleaned)}),
    )
    for doc, rel, number, target, cleaned in references:
        readings = _in_repo_relatives(root, doc, cleaned)
        # Nothing here a clone can carry - every reading is gitignored or outside the
        # repository - so the document promises nothing and there is nothing to count.
        if not any(reading not in ignored for reading in readings):
            continue
        checked += 1
        reason = _resolve(root, doc, cleaned, ignored)
        if reason is not None:
            problems.append(f"{rel}:{number}: `{target}` {reason}")
    return problems, checked


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=pathlib.Path(__file__).resolve().parent.parent,
        help="Repository root (defaults to the parent of Tools/).",
    )
    args = parser.parse_args()
    root = args.root.resolve()
    problems, checked = check(root)
    if problems:
        print("\n".join(problems))
        print(
            f"\nDoc links failed: {len(problems)} of {checked} reference(s) do not resolve.\n"
            "  FIX: correct the path in the document, or restore the file it promises - a "
            "reference a steering doc makes is an instruction the next session follows blind.\n"
            "  A `is spelled ... on disk` line names the exact spelling that resolves on the "
            "case-sensitive Linux runner."
        )
        return 1
    print(f"Doc links passed ({checked} reference(s) resolved).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
