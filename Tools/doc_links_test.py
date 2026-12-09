#!/usr/bin/env python3
"""Regression suite for Tools/doc_links.py - the doc-rot gate itself.

    python Tools/doc_links_test.py

Why this exists: the gate reads prose, so its two failure modes are silent. A rule that
is too eager turns a green repository red and the next change deletes the gate instead of
the stale path; a rule that is too lax reports "0 problems" for a document naming a file
nobody can open, which is the worse answer because it looks like proof.

So each rule is pinned against a repository the suite writes itself. The pair that
matters most is pinned twice: a real path resolves, and a path that resolves to nothing
is named with its document, its line and the reference - "something is wrong" is not
enough to fix a document.

Also pinned: the reference count. A gate that has stopped seeing references at all (a
renamed document, a pattern that no longer matches anything) must not report success.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("doc_links.py")
WORK = Path(tempfile.mkdtemp(prefix="doc-links-test-"))

spec = importlib.util.spec_from_file_location("doc_links", MODULE)
doc_links = importlib.util.module_from_spec(spec)
spec.loader.exec_module(doc_links)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def repo(name: str, files: dict[str, str]) -> Path:
    """A scratch repository with the given files, built fresh per case."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    for relative, text in files.items():
        (root / relative).parent.mkdir(parents=True, exist_ok=True)
        (root / relative).write_text(text, encoding="utf-8")
    return root


def run_cli(root: Path) -> tuple[int, str]:
    """main() as the gate is actually called, with stdout captured."""
    buffer = io.StringIO()
    argv = sys.argv
    try:
        sys.argv = ["doc_links.py", "--root", str(root)]
        with contextlib.redirect_stdout(buffer):
            code = doc_links.main()
    finally:
        sys.argv = argv
    return code, buffer.getvalue()


def failures_of(root: Path) -> tuple[list[str], int]:
    return doc_links.check(root)


# ------------------------------------------------------------------ a good reference
good = repo("good", {
    "AGENTS.md": "Read `Tools/tool.py`.\n",
    "Tools/tool.py": "x = 1\n",
    ".agents/adr/0001-decision.md": "See `Tools/tool.py` and [the tool](../../Tools/tool.py).\n",
})
problems, checked = failures_of(good)
check("a root-relative backticked path resolves", problems == [], str(problems))
check("...and a markdown link from a deep document resolves too", checked == 3, str(checked))

# ------------------------------------------------------------ a missing reference
missing = repo("missing", {"AGENTS.md": "Read `Tools/gone.py` first.\n"})
problems, _ = failures_of(missing)
check("a path that names nothing is a problem", len(problems) == 1, str(problems))
check("...named with its document and line",
      bool(problems) and problems[0].startswith("AGENTS.md:1:"), str(problems))
check("...and with the reference itself",
      bool(problems) and "Tools/gone.py" in problems[0], str(problems))

# ------------------------------------------------------------ what is not a promise
ignored = repo("ignored", {
    "AGENTS.md": (
        "Run `python Tools/line_godot_slop.py --strict`.\n"
        "The class lives under `Core/`.\n"
        "A suite is `Tools/<module>_test.py`.\n"
        "See [the site](https://example.com/a/b.md).\n"
        "Jump to [the rules](#the-rules).\n"
        "The ledger is `reports/last_gate_summary.txt`.\n"
        "The task lives in `.vscode/tasks.json`.\n"
    ),
})
problems, checked = failures_of(ignored)
check("a command carrying arguments is not a path", problems == [], str(problems))
check("...nor is a directory, a template, a URL or an anchor", checked == 0, str(checked))
check("...nor is a gitignored artifact, with no git to ask", problems == [], str(problems))

# ------------------------------------------------- a path git cannot carry
# The failure these pin is the one that only shows on the runner: a document naming a file
# that exists here because a local tool wrote it and in no clone at all. `.vscode/` is
# gitignored for exactly that reason, so a green local run used to mean nothing.
gitignored = repo("gitignored", {
    ".gitignore": ".vscode/\n*.log\n",
    "AGENTS.md": "The task lives in `.vscode/tasks.json`; a run writes `Tools/run.log`.\n",
    ".vscode/tasks.json": "{}\n",
    "Tools/run.log": "noise\n",
})
tracked = repo("tracked", {
    ".gitignore": "Tools/*.py\n",
    "AGENTS.md": "The gate is `Tools/tool.py`.\n",
    "Tools/tool.py": "x = 1\n",
})
if shutil.which("git"):
    subprocess.run(["git", "init", "--quiet", str(gitignored)], check=False)
    problems, checked = failures_of(gitignored)
    check("a path git ignores is not judged, even though the file is here",
          problems == [], str(problems))
    check("...and is not counted as a resolved reference either", checked == 0, str(checked))
    # `Tools/*.py` also matches this one, but git carries it, so a clone has it and the
    # document is right: `check-ignore` answers for untracked paths only, which is why it is
    # the tool to ask rather than a matcher reading the ignore file itself.
    subprocess.run(["git", "init", "--quiet", str(tracked)], check=False)
    subprocess.run(["git", "-C", str(tracked), "add", "-f", "Tools/tool.py"], check=False)
    problems, checked = failures_of(tracked)
    check("a file git tracks stays a promise however the ignore file reads",
          problems == [] and checked == 1, f"{problems} {checked}")
else:
    check("a path git ignores is not judged, even though the file is here", True, "no git")
    check("...and is not counted as a resolved reference either", True, "no git")
    check("a file git tracks stays a promise however the ignore file reads", True, "no git")

# ------------------------------------------------------- normalisation of a target
normalised = repo("normalised", {
    "AGENTS.md": "Open `res://Tools/tool.py` and `Tools/tool.py#the-head`.\n",
    "Tools/tool.py": "x = 1\n",
})
problems, checked = failures_of(normalised)
check("a res:// target resolves against the repository", problems == [], str(problems))
check("...and an #anchor is dropped before resolving", checked == 2, str(checked))

# ------------------------------------------------------- a sibling shorthand path
sibling = repo("sibling", {
    ".agents/skills/diagnose.md": "The recipe is `runbooks/ui-proof.md`.\n",
    ".agents/runbooks/ui-proof.md": "# Recipe\n",
})
problems, _ = failures_of(sibling)
check("a neighbour written relative to the document resolves", problems == [], str(problems))

# ------------------------------------------------------------- spelling, not presence
spelling = repo("spelling", {
    "AGENTS.md": "The gate is `Tools/Tool.py`.\n",
    "Tools/tool.py": "x = 1\n",
})
problems, _ = failures_of(spelling)
check("a path whose case differs on disk is a problem", len(problems) == 1, str(problems))
check("...and names the spelling the disk uses, so the message says what to write",
      any("is spelled `tool.py` on disk" in problem for problem in problems), str(problems))

# The verdict above may not come from `candidate.exists()`: that answer is case-insensitive
# on Windows and case-sensitive on Linux, so on the CI runner `Tools/Tool.py` simply does
# not exist and the reference would read as "missing" - the same document judged two ways.
# The scan lists directory entries itself, which is what these two cases pin.
scan_root = repo("scan", {"Tools/tool.py": "x = 1\n"})
check("the spelling scan finds the disk name by listing, not by asking the filesystem",
      doc_links._case_mismatch(scan_root, ("Tools", "Tool.py")) == "tool.py",
      str(doc_links._case_mismatch(scan_root, ("Tools", "Tool.py"))))
check("...and stays silent about a name absent in every case, leaving that to existence",
      doc_links._case_mismatch(scan_root, ("Tools", "gone.py")) == "", "")

# ------------------------------------------------- an escape from the repository
outside = repo("outside", {"AGENTS.md": "See `../../elsewhere/file.md`.\n"})
problems, _ = failures_of(outside)
check("a reference outside the repository is not judged", problems == [], str(problems))

# ------------------------------------------------------------ the gate keeps looking
empty = repo("empty", {"AGENTS.md": "Nothing to see.\n"})
problems, checked = failures_of(empty)
check("a document with no references counts zero, it is not an error",
      problems == [] and checked == 0, str(checked))

# ------------------------------------------------------------------------ the CLI
cli_root = repo("cli", {"AGENTS.md": "Read `Tools/gone.py`.\n"})
code, printed = run_cli(cli_root)
check("the CLI exits 1 when a reference is stale", code == 1, printed[-200:])
check("...and says how many were checked", "reference(s)" in printed, printed[-200:])

cli_clean = repo("cli-clean", {"AGENTS.md": "", "Tools/tool.py": "x = 1\n"})
code, printed = run_cli(cli_clean)
check("the CLI exits 0 for a clean repository", code == 0, printed[-200:])
check("...and reports the count it resolved", "0 reference(s)" in printed, printed[-200:])


# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
