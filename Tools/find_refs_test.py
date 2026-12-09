#!/usr/bin/env python3
"""Regression suite for Tools/find_refs.py - the caller lookup itself.

    python Tools/find_refs_test.py

Why this exists: the tool decides which declaration a reference belongs to, and a wrong
label is worse than no label - it sends the next turn to the wrong function and the reader
trusts it because it is printed beside a line number. So the tightest-enclosing rule is
pinned with nested ranges, the declaration line is pinned as itself rather than as the
function around it, and the word boundary is pinned so `hit` never reports `hits`.

Also pinned: the two ways the tool can look like proof of nothing. An absent index must
still find the references (a label may degrade, a hit may not vanish), and a name with no
reference must exit 1 rather than print an empty success.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import shutil
import sys
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("find_refs.py")
WORK = Path(tempfile.mkdtemp(prefix="find-refs-test-"))

spec = importlib.util.spec_from_file_location("find_refs", MODULE)
find_refs = importlib.util.module_from_spec(spec)
spec.loader.exec_module(find_refs)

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


def run_cli(root: Path, *arguments: str) -> tuple[int, str]:
    """main() as the tool is actually called, with stdout captured."""
    buffer = io.StringIO()
    argv = sys.argv
    try:
        sys.argv = ["find_refs.py", *arguments, "--root", str(root)]
        with contextlib.redirect_stdout(buffer):
            code = find_refs.main()
    finally:
        sys.argv = argv
    return code, buffer.getvalue()


INDEX_HEADER = "#name\tkind\tlocation\tdetail\n"
WALKER = (
    "class_name Walker\n"
    "extends RefCounted\n"
    "\n"
    "const HIT_LIMIT := 3\n"
    "\n"
    "func hit(amount: int) -> int:\n"
    "\tvar total := amount\n"
    "\treturn total\n"
    "\n"
    "func outer() -> void:\n"
    "\tif true:\n"
    "\t\tvar value := hit(1)\n"
)
INDEX = (
    INDEX_HEADER
    + "Walker\tclass\tCore/Walker.gd:1-1\textends RefCounted\n"
    + "HIT_LIMIT\tconst\tCore/Walker.gd:4-4\t:= 3\n"
    + "hit\tfunc\tCore/Walker.gd:6-8\t(amount: int) -> int\n"
    + "outer\tfunc\tCore/Walker.gd:10-12\t() -> void\n"
)

# ------------------------------------------------------------- the enclosing declaration
tree = repo("enclosing", {"Core/Walker.gd": WALKER, "Docs/symbols.tsv": INDEX})
code, out = run_cli(tree, "hit")
check("a call names the declaration that actually holds the line",
      "Core/Walker.gd:12  [func outer]  var value := hit(1)" in out, out)
check("...not the function the hit is a call of", "[func hit]" not in out, out)
check("the declaration line is named as the declaration, not as what surrounds it",
      "Core/Walker.gd:6  [declaration (func)]  func hit(amount: int) -> int:" in out, out)
check("...and the header counts the references and the files",
      "hit: 2 reference(s) in 1 file(s)" in out, out[:200])

code, out = run_cli(tree, "HIT_LIMIT")
check("a const is labelled by its own kind",
      "Core/Walker.gd:4  [declaration (const)]  const HIT_LIMIT := 3" in out, out)

# A class entry spans one line only, so treating it as a range would label every hit in the file
# as the class body and hide the function the hit is really inside.
check("a class entry is not used as an enclosing range",
      find_refs.read_spans(tree).get("Core/Walker.gd") is not None
      and all(kind != "class" for _, _, _, kind in find_refs.read_spans(tree)["Core/Walker.gd"]),
      str(find_refs.read_spans(tree).get("Core/Walker.gd")))

# ------------------------------------------------------------- the word boundary (and the fallback)
loose = repo("loose", {
    "Core/Walker.gd": WALKER,
    "Core/Loose.gd": "extends Node\n\nvar value := hit(2)\n\nfunc hits() -> void:\n\tpass\n",
    "Docs/symbols.tsv": INDEX,
})
code, out = run_cli(loose, "hit")
check("a reference outside every indexed declaration is still reported",
      "Core/Loose.gd:3  [file scope]  var value := hit(2)" in out, out)
check("...and a longer identifier that merely starts with the name is not a reference",
      "func hits()" not in out, out)
check("...so the count is the hits, not the substrings", "hit: 3 reference(s) in 2 file(s)" in out,
      out[:200])

# ------------------------------------------------- the trees a reference cannot be acted on
# A match in `addons/` is third-party, in `Trash/` retired, in `Docs/` generated: reporting them
# spends the window on code no edit of this repository can change, and inflates the count that the
# reader uses to decide whether the list is complete.
retired = repo("skipped", {
    "Core/Walker.gd": WALKER,
    "Docs/symbols.tsv": INDEX,
    "addons/gdunit/hit.gd": "var x := hit(1)\n",
    "Trash/old/hit.gd": "var x := hit(2)\n",
    "Docs/map/hit.gd": "var x := hit(3)\n",
})
code, out = run_cli(retired, "hit")
check("third-party, retired and generated trees are not searched",
      "addons/" not in out and "Trash/" not in out and "Docs/map/" not in out, out)
check("...so the count is the first-party references only",
      "hit: 2 reference(s) in 1 file(s)" in out, out[:200])

# ----------------------------------------------------- a stale or absent index (a label, not a hit)
# The index supplies labels only. If it is missing the tool must still find every reference: a
# lookup that answered "nothing" because a generated file was absent would be a green tick over a
# symbol with forty callers.
noindex = repo("no-index", {"Core/Walker.gd": WALKER})
code, out = run_cli(noindex, "hit")
check("an absent index still finds the references",
      "hit: 2 reference(s) in 1 file(s)" in out, out[:300])
check("...labelling them file scope rather than inventing a declaration",
      "Core/Walker.gd:12  [file scope]  var value := hit(1)" in out, out)
check("...and saying how to regenerate the index it could not read",
      "gen_code_index.gd" in out, out)

# --------------------------------------------------------------- the cut, and the exit codes
many = repo("many", {
    "Core/Calls.gd": "extends Node\n" + "".join(f"var v{index} := hit({index})\n"
                                                for index in range(5)),
})
code, out = run_cli(many, "hit", "--limit", "2")
check("the excerpt honours --limit", out.count("var v") == 2, out)
check("...and says how many it left out, so a cut is never silent", "... 3 more" in out, out)

code, out = run_cli(many, "hit", "--limit", "0")
check("--limit 0 shows one line rather than an empty report", out.count("var v") == 1, out)
check("...and counts the cut from the line it printed, not from the 0 it was given",
      "... 4 more" in out, out)

code, out = run_cli(many, "hit", "--limit", "50")
check("a limit above the reference count announces no cut it did not make", "more" not in out, out)

missing = repo("missing", {"Core/Walker.gd": WALKER})
code, out = run_cli(missing, "not_a_symbol")
check("a name with no reference exits 1 instead of reporting a green nothing", code == 1, out)
check("...and names the two reasons it may legitimately be absent",
      "CHECK: the spelling" in out, out)

code, out = run_cli(missing, "two words")
check("an argument that is not an identifier is refused before the tree is walked",
      code == 2 and "is not a symbol name" in out, out)

found = repo("found", {"Core/Walker.gd": WALKER})
code, out = run_cli(found, "hit")
check("a lookup that found something exits 0", code == 0, out)
check("...so a shell can branch on whether the symbol is used at all", "reference(s)" in out, out)

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)

