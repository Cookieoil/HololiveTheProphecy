#!/usr/bin/env python3
"""Regression suite for Tools/search_bounded.py - the grep whose answer is capped.

    python Tools/search_bounded_test.py

Why this exists: the tool replaces a bare recursive grep, and the failure that matters is the one a
grep does not have - a bounded answer that hides the file the caller needed while reading like a
complete one. So each case is pinned in the direction that misleads:

  * the cap - the report must say how many matches it left out, because a truncated list that does
    not count itself is indistinguishable from a complete one;
  * the history - a match inside generated or third-party output (`Docs/`, `reports/`, `addons/`)
    is a line nobody can act on, and a `.uid` sidecar matches almost any bare name;
  * the pattern - `--fixed` must find a literal `Card.play(` that a regex would refuse, and an
    unparsable pattern must be a refused call rather than an empty answer;
  * the target - a named file must be searched instead of the whole tree, or a narrow question is
    answered with a wide result set.

"no matches" is exit 0 on purpose: finding nothing is an answer, and an error code would teach a
caller to retry a question that had already been answered.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import shutil
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("search_bounded.py")
WORK = Path(tempfile.mkdtemp(prefix="search-bounded-test-"))

spec = importlib.util.spec_from_file_location("search_bounded", MODULE)
search_bounded = importlib.util.module_from_spec(spec)
spec.loader.exec_module(search_bounded)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def tree(name: str, files: dict[str, str]) -> Path:
    """A scratch directory with the given files, rebuilt fresh per case."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    for relative, text in files.items():
        (root / relative).parent.mkdir(parents=True, exist_ok=True)
        (root / relative).write_text(text, encoding="utf-8")
    return root


def run_cli(root: Path, *arguments: str) -> tuple[int, str, str]:
    """The tool's real `main`, with its streams captured instead of printed."""
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        code = search_bounded.main(["--root", str(root), *arguments])
    return code, out.getvalue(), err.getvalue()


root = tree("basic", {
    "Core/Card.gd": "class_name Card\n\nfunc play() -> void:\n\tpass\n",
    "Core/Deck.gd": "class_name Deck\n\nfunc play() -> void:\n\tpass\n",
    "Notes/regex.txt": "the matcher is a.b( and nothing else\n",
})

code, out, _err = run_cli(root, "func play")
check("a hit answers as path:line: text", "Core/Card.gd:3: func play() -> void:" in out, out)
check("...with the count of matches and files on the last line",
      "2 match(es) in 2 file(s)" in out.rstrip().splitlines()[-1], out)
check("...and exits 0, because the search itself succeeded", code == 0, str(code))

code, out, _err = run_cli(root, "nomatch_anywhere")
check("finding nothing is an answer, not a failure", code == 0 and "no matches" in out, out)

code, out, _err = run_cli(root, "a.b(")
check("an unparsable pattern is a refused call, not an empty answer", code == 2 and out == "", out)
check("...naming the pattern on stderr", "not a usable regular expression" in _err, _err)

code, out, _err = run_cli(root, "a.b(", "--fixed")
check("--fixed finds the literal text a regex would refuse",
      code == 0 and "Notes/regex.txt:1: the matcher is a.b( and nothing else" in out, out)

code, out, _err = run_cli(root, "card", "--ignore-case")
check("--ignore-case matches both spellings instead of one", "Core/Card.gd:1" in out, out)

# A hit in generated, third-party or retired output is not code the next turn can act on, so the
# search answer must not be inflated by it.
buried = tree("buried", {
    "Docs/CODEBASE_MAP.md": "NEEDLE in the generated index\n",
    "reports/last_gate_summary.txt": "NEEDLE in a gate log\n",
    "addons/plugin/thing.gd": "NEEDLE in third-party code\n",
    "Trash/old.gd": "NEEDLE in retired code\n",
    ".godot/cache.txt": "NEEDLE in the engine cache\n",
    ".venv-1/Lib/site-packages/pkg.py": "NEEDLE in an installed copy of the tool\n",
    "Tools/__pycache__/thing.py": "NEEDLE in a bytecode cache\n",
    "Core/Card.gd": "class_name Card\n",
})
code, out, _err = run_cli(buried, "NEEDLE")
check("generated, third-party and retired trees are skipped",
      code == 0 and "no matches" in out, out)

sidecar = tree("sidecar", {
    "Core/Card.gd.uid": "uid://b5needle2\n",
    "Assets/pic.png": "NEEDLE inside a texture\n",
    "Core/Card.gd": "class_name Card\n",
})
code, out, _err = run_cli(sidecar, "NEEDLE", "--ignore-case")
check("a generated `.uid` sidecar does not match, so it cannot bury a real hit",
      "no matches" in out, out)
check("...and neither does a binary file that happens to contain the bytes", "no matches" in out, out)

# The cap is the whole point of the tool, and a cap that does not count itself reads as a complete
# answer: the summary line has to carry the number of matches it left out.
spread = {f"Core/File{index}.gd": f"class_name File{index}\nNEEDLE\n" for index in range(5)}
wide = tree("wide", spread)
code, out, _err = run_cli(wide, "NEEDLE", "--limit", "2")
check("a capped search prints the cap's worth of hits", len(out.strip().splitlines()) == 4, out)
check("...and the summary still counts every match",
      "5 match(es) in 5 file(s)" in out, out)
check("...saying how many were hidden and how to see them",
      "showing the first 2" in out and "raise --limit" in out, out)

code, out, _err = run_cli(root, "func play", "--path", "Core/Deck.gd")
check("a named file is searched instead of the whole tree",
      "Core/Deck.gd" in out and "Core/Card.gd" not in out, out)

code, out, _err = run_cli(root, "func play", "--path", "Core/Nowhere.gd")
check("a path that does not exist is refused rather than answered as empty",
      code == 2 and "no such path" in _err, _err)

# A target that climbs out of the root would answer a question about this checkout with the rest of
# the disk - the same failure as an uncapped grep, in the directory dimension.
code, out, _err = run_cli(root, "func play", "--path", "../")
check("a path outside the root is refused instead of searching the parent tree",
      code == 2 and out == "" and "outside" in _err, _err)
code, out, _err = run_cli(root, "func play", "--path", "Core/../Core/Deck.gd")
check("...while `..` that stays inside the root still resolves",
      code == 0 and "Core/Deck.gd" in out, out)

# Overlapping targets name the same file twice, and a match counted twice turns the summary line
# from a count into a guess.
code, out, _err = run_cli(root, "func play", "--path", "Core", "--path", "Core/Deck.gd")
check("overlapping targets count each file once",
      "2 match(es) in 2 file(s)" in out, out)

# The pattern goes behind `--`, so text that reads like an option is still text to search for.
dashes = tree("dashes", {"Tools/preflight.ps1": "  pwsh -File Tools/preflight.ps1 -Strict\n"})
code, out, _err = run_cli(dashes, "--fixed", "--", "-Strict")
check("a pattern that starts with a dash is searched, not read as an option",
      code == 0 and "Tools/preflight.ps1:1" in out, out)

long_line = "x" * 300 + " NEEDLE " + "y" * 300
trimmed = tree("trimmed", {"Core/Long.gd": long_line + "\n"})
code, out, _err = run_cli(trimmed, "NEEDLE")
check("a very long line is trimmed instead of pulling a wall of text into the answer",
      "..." in out and "x" * 300 not in out, out[:200])

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
