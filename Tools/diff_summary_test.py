#!/usr/bin/env python3
"""Regression suite for Tools/diff_summary.py - the one-screen answer instead of a diff dump.

    python Tools/diff_summary_test.py

Why this exists: the summary replaces `git diff` in the loop, so a wrong one is worse than no tool -
it reads as a complete description of the change while hiding the file that matters. Each piece is
pinned in the direction that misleads:

  * the status walk - an untracked file must never read as staged, and a rename's second NUL field
    (its old path) must not become an entry of its own, because a path git does not have would then
    be blamed for a change nobody made;
  * the counts - a binary file is `(0, 0)` rather than an exception, and an untracked file's size
    comes from the file itself, since `--numstat` has no row for a path the index never held;
  * the symbol labels - a touched line is attributed to the declaration that encloses it, and a
    change between two declarations is attributed to none rather than to the nearest guess;
  * the console - a clean tree says so, a wide change is capped with its count, and `--staged`
    answers for the index rather than for the worktree.

The git-facing cases drive a real scratch repository, because the parseable porcelain and numstat
shapes are exactly what a hand-written fixture gets wrong.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import shutil
import subprocess
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("diff_summary.py")
WORK = Path(tempfile.mkdtemp(prefix="diff-summary-test-"))

spec = importlib.util.spec_from_file_location("diff_summary", MODULE)
diff_summary = importlib.util.module_from_spec(spec)
spec.loader.exec_module(diff_summary)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def repo(name: str, files: dict[str, str]) -> Path:
    """A scratch directory with the given files, rebuilt fresh per case."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    for relative, text in files.items():
        (root / relative).parent.mkdir(parents=True, exist_ok=True)
        (root / relative).write_text(text, encoding="utf-8")
    return root


def git_repo(name: str, files: dict[str, str]) -> Path:
    """A scratch tree git can list, committed clean so only what a case writes later counts."""
    root = repo(name, files)
    for arguments in (
        ["init", "-q"],
        ["add", "-A"],
        ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
    ):
        subprocess.run(["git", "-C", str(root), *arguments], capture_output=True, check=False)
    return root


def stage(root: Path) -> None:
    """Stage everything, the way a reader who is about to commit has."""
    subprocess.run(["git", "-C", str(root), "add", "-A"], capture_output=True, check=False)


def run_cli(root: Path, *arguments: str) -> tuple[int, str, str]:
    """`main()` as a caller reaches it, both streams captured and the root at the scratch tree."""
    stdout, stderr = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
        code = diff_summary.main([*arguments, "--root", str(root)])
    return code, stdout.getvalue(), stderr.getvalue()



# ------------------------------------------------------------------- the status walk
untracked = diff_summary.parse_status("?? Tools/new.py\0")
check("an untracked entry is reported as untracked", untracked[0]["untracked"] is True, str(untracked))
check("...and is never also read as staged", untracked[0]["staged"] is False, str(untracked))
check("...with the path taken after the two status columns",
      untracked[0]["path"] == "Tools/new.py", str(untracked))

mixed = diff_summary.parse_status(" M Core/Card.gd\0A  Tools/late.py\0")
check("a worktree modification is unstaged and not staged", mixed[0]["unstaged"] is True, str(mixed))
check("an added file is staged and not unstaged",
      mixed[1]["staged"] is True and mixed[1]["unstaged"] is False, str(mixed))

renamed = diff_summary.parse_status("R  Core/New.gd\0Core/Old.gd\0?? Tools/x.py\0")
check("a rename contributes one entry, not two", len(renamed) == 2, str(renamed))
check("...named by the new path, which is the file that exists now",
      renamed[0]["path"] == "Core/New.gd", str(renamed))
check("...and the old path does not surface as an untracked entry",
      all(entry["path"] != "Core/Old.gd" for entry in renamed), str(renamed))

deleted = diff_summary.parse_status("D  Core/Gone.gd\0")
check("a deletion is flagged so the reader knows a path is gone", deleted[0]["deleted"] is True, str(deleted))

# ----------------------------------------------------------------------- the counts
counts = diff_summary.parse_numstat("12\t3\tTools/a.py\0-\t-\tScenes/logo.png\0")
check("a text row gives its added and removed counts", counts.get("Tools/a.py") == (12, 3), str(counts))
check("a binary row is zero rather than an exception", counts.get("Scenes/logo.png") == (0, 0), str(counts))
check("a row that names no path is dropped instead of becoming an entry", "" not in counts, str(counts))
check("a count that is not a number is zero, never a crash", diff_summary._int("x") == 0, "")

# A rename under `-z` is `A\tB\t\0old\0new\0`: the empty path field is what the parseable form costs,
# and reading it as a row without a path would have reported the rename as +0 -0.
renamed_counts = diff_summary.parse_numstat("10\t2\t\0Core/Old.gd\0Core/New.gd\0?? x\0")
check("a rename's counts land on the path that exists now",
      renamed_counts.get("Core/New.gd") == (10, 2), str(renamed_counts))
check("...and not on the path git no longer has",
      "Core/Old.gd" not in renamed_counts and "?? x" not in renamed_counts, str(renamed_counts))

# A file staged and then edited again has two sides, and `dict.update` used to keep only the second -
# the change a reader is about to commit would have read smaller than it is.
merged = diff_summary.merge_counts({"a.py": (4, 1)}, {"a.py": (2, 3), "b.py": (1, 0)})
check("both sides of a twice-edited file add up", merged.get("a.py") == (6, 4), str(merged))
check("...and a file only one side knows survives untouched", merged.get("b.py") == (1, 0), str(merged))

# ------------------------------------------------------------------ the symbol labels
INDEX_TEXT = (
    "#name\tkind\tlocation\tdetail\n"
    "play\tfunc\tCore/Card.gd:10-24\t(...)\n"
    "score\tvar\tCore/Card.gd:8-8\t: int = 0\n"
    "helper\tfunc\tCore/Card.gd:26-30\t(...)\n"
)
indexed = repo("index", {"Docs/symbols.tsv": INDEX_TEXT})
index = diff_summary.read_index(indexed)
check("the index is read per path with its inclusive range",
      index.get("Core/Card.gd", [])[0] == (10, 24, "func", "play"), str(index))
check("a missing index is empty, so the summary falls back to counts rather than inventing a label",
      diff_summary.read_index(repo("no-index", {"notes.md": "x\n"})) == {}, "")

found = diff_summary.symbols_for("Core/Card.gd", [8, 12, 13, 29], index)
check("a touched line is attributed to the declaration that encloses it",
      found == ["func play", "var score", "func helper"], str(found))
check("a line outside every declaration is not attributed to one",
      diff_summary.symbols_for("Core/Card.gd", [1, 8], index) == ["var score"], "")
check("the same declaration is named once however many of its lines moved",
      diff_summary.symbols_for("Core/Card.gd", [12, 13, 14], index) == ["func play"], "")
check("a line between declarations is attributed to none rather than to the nearest one",
      diff_summary.symbols_for("Core/Card.gd", [25], index) == [], "")
check("a path the index does not hold has no labels",
      diff_summary.symbols_for("Core/Other.gd", [1], index) == [], "")


# ------------------------------------------------------------- the changed-line ranges
TREE = git_repo("ranges", {
    ".gitignore": "reports/\n",
    "Docs/symbols.tsv": INDEX_TEXT,
    "Core/Card.gd": "".join(f"line {number}\n" for number in range(1, 31)),
})
card = TREE / "Core" / "Card.gd"
card.write_text(
    "".join(f"line {number}\n" for number in range(1, 12))
    + "changed 12\n"
    + "".join(f"line {number}\n" for number in range(13, 31)),
    encoding="utf-8",
)
check("a worktree edit is located at the line it replaced",
      diff_summary.changed_lines(TREE, "Core/Card.gd", False) == [12],
      str(diff_summary.changed_lines(TREE, "Core/Card.gd", False)))
check("a staged edit is read from the index, so the two sides cannot be confused",
      diff_summary.changed_lines(TREE, "Core/Card.gd", True) == [],
      str(diff_summary.changed_lines(TREE, "Core/Card.gd", True)))
stage(TREE)
check("...and moves to the staged side once it is added",
      diff_summary.changed_lines(TREE, "Core/Card.gd", True) == [12],
      str(diff_summary.changed_lines(TREE, "Core/Card.gd", True)))


def numbered(count: int, overrides: dict[int, str]) -> str:
    """`count` lines numbered from 1, with the given lines replaced - a file a case can edit twice."""
    return "".join(f"{overrides.get(number, f'line {number}')}\n" for number in range(1, count + 1))


# A file edited before *and* after staging is `Both`, and both sides are the change: the counts add
# up, and the symbols come from each edit rather than only from the one that was staged first.
both = git_repo("both-sides", {"Docs/symbols.tsv": INDEX_TEXT, "Core/Card.gd": numbered(30, {})})
(both / "Core" / "Card.gd").write_text(numbered(30, {8: "staged edit"}), encoding="utf-8")
stage(both)
(both / "Core" / "Card.gd").write_text(numbered(30, {8: "staged edit", 28: "worktree edit"}),
                                       encoding="utf-8")
code, out, err = run_cli(both)
check("a twice-edited file reports both sides' counts, not just the last one",
      "+2 -2" in out, out + err)
check("...and names the declaration each side touched", "var score" in out and "func helper" in out, out)
code, out, _err = run_cli(both, "--staged")
check("--staged answers with the index's counts alone", "+1 -1" in out, out)
check("...and with the symbol that edit touched", "var score" in out and "func helper" not in out, out)

# A rename is one entry under the name that exists now, carrying the lines it changed - the empty
# path field in `--numstat -z` used to hide it behind `+0 -0`.
renamed_tree = git_repo("rename", {"Core/Old.gd": "a\nb\nc\nd\ne\nf\n"})
subprocess.run(["git", "-C", str(renamed_tree), "mv", "Core/Old.gd", "Core/New.gd"], check=False)
(renamed_tree / "Core" / "New.gd").write_text("a\nb\nc\nd\ne\nf\ng\nh\n", encoding="utf-8")
stage(renamed_tree)
code, out, err = run_cli(renamed_tree)
check("a rename is one entry under the new path",
      "Core/New.gd" in out and "Core/Old.gd" not in out, out + err)
check("...with the lines it actually changed, not +0", "+2" in out, out)

# ---------------------------------------------------------------------------- the CLI
code, out, err = run_cli(TREE)
check("a staged change names its file and the declaration that moved", code == 0 and "Core/Card.gd" in out, out + err)
check("...labelling the change with the index's symbol, so the next read is a range",
      "func play" in out, out)
check("...and keeping the console to one line per file", out.count("\n") <= 3, out)

code, out, _err = run_cli(TREE, "--json")
check("--json carries the per-file symbols for a caller", '"symbols"' in out and "func play" in out, out)
check("...and the totals the header prints", '"added"' in out and '"removed"' in out, out)

code, out, _err = run_cli(TREE, "--staged")
check("--staged answers for the index, which is where the change now is",
      "Core/Card.gd" in out, out)

clean = git_repo("clean", {"Tools/a.py": "print('x')\n"})
code, out, _err = run_cli(clean)
check("a clean tree says so instead of printing an empty table", code == 0 and "clean" in out, out)

wide = git_repo("wide", {"Tools/a.py": "print('x')\n"})
for number in range(diff_summary.DEFAULT_LIMIT + 3):
    (wide / f"Tools/wide_{number}.py").write_text("x = 1\n", encoding="utf-8")
code, out, _err = run_cli(wide, "--limit", "2")
check("a wide change is capped and its count carries the rest", "more file(s)" in out, out)
check("...with the header still telling the truth about the size",
      f"{diff_summary.DEFAULT_LIMIT + 3} changed file(s)" in out, out)

code, out, _err = run_cli(repo("not-a-repo", {"notes.md": "x\n"}))
check("a root git does not answer for is exit 2, not a silent clean tree", code == 2, str(code))
check("...saying so on stderr rather than as an empty summary", "does not answer" in _err and out == "", _err)

# An untracked file's size comes from the file, because `--numstat` has no row for it - otherwise a
# brand-new script reads `+0` and the summary understates the change it is describing.
fresh = git_repo("fresh", {"Tools/a.py": "print('x')\n"})
(fresh / "Tools/b.py").write_text("line\n" * 7, encoding="utf-8")
code, out, _err = run_cli(fresh)
check("an untracked file reports its real size instead of +0", "+7" in out, out)
check("...and is labelled New rather than as a modification", "New" in out, out)

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
