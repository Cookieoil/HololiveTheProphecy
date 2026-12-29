#!/usr/bin/env python3
"""Regression suite for Tools/clone_check.py - the copy-paste gate itself.

    python Tools/clone_check_test.py

Both failure modes are silent in a clone gate: a rule that is too eager fails a legitimate
new helper, and a rule that is too lax reports "no duplicates" over a pasted function - the
worse answer, because it reads as proof. Every case builds a scratch tree and pins both
directions: the clone that must be named, and the clean change that must pass.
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

MODULE = Path(__file__).with_name("clone_check.py")
WORK = Path(tempfile.mkdtemp(prefix="clone-check-test-"))

spec = importlib.util.spec_from_file_location("clone_check", MODULE)
clone_check = importlib.util.module_from_spec(spec)
spec.loader.exec_module(clone_check)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def repo(name: str, files: dict[str, str]) -> Path:
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    for relative, text in files.items():
        (root / relative).parent.mkdir(parents=True, exist_ok=True)
        (root / relative).write_text(text, encoding="utf-8")
    return root


def new_file_diff(path: str, text: str) -> str:
    lines = text.splitlines()
    body = "\n".join("+" + line for line in lines)
    return "\n".join([
        f"diff --git a/{path} b/{path}",
        "new file mode 100644",
        "--- /dev/null",
        f"+++ b/{path}",
        f"@@ -0,0 +1,{len(lines)} @@",
        body,
        "",
    ])


COERCER = """extends RefCounted

func _coerce_int(raw: Variant) -> int:
\tif raw is int:
\t\treturn raw
\tif raw is float:
\t\treturn int(raw)
\tif raw is bool:
\t\treturn 1 if raw else 0
\tif raw is String and raw.is_valid_int():
\t\treturn raw.to_int()
\treturn 0
"""

OWNER = COERCER.replace("_coerce_int", "_to_int")

# a copied helper is named
copied = repo("copied", {"Core/Unit.gd": OWNER, "Core/Deck.gd": COERCER})
messages = clone_check.diff_duplicates(copied, new_file_diff("Core/Deck.gd", COERCER))
check("a new function copied from the tree is a finding", len(messages) == 1, str(messages))
check("...naming the new function and its line",
      bool(messages) and "Core/Deck.gd:3" in messages[0] and "_coerce_int" in messages[0], str(messages))
check("...and the original owner it duplicates",
      bool(messages) and "Core/Unit.gd" in messages[0] and "_to_int" in messages[0], str(messages))

# a genuinely new helper passes
FRESH = """extends RefCounted

func _clamp_draw(count: int, deck_size: int) -> int:
\tif count < 0:
\t\treturn 0
\tif deck_size <= 0:
\t\treturn 0
\tif count > deck_size:
\t\treturn deck_size
\tvar total: int = count
\tif total == deck_size:
\t\treturn deck_size
\treturn total
"""
fresh = repo("fresh", {"Core/Unit.gd": OWNER, "Core/Deck.gd": FRESH})
messages = clone_check.diff_duplicates(fresh, new_file_diff("Core/Deck.gd", FRESH))
check("a new helper with its own logic is not a finding", messages == [], str(messages))

# editing an old function is not new
edited_diff = "\n".join([
    "diff --git a/Core/Unit.gd b/Core/Unit.gd",
    "--- a/Core/Unit.gd",
    "+++ b/Core/Unit.gd",
    "@@ -12,2 +12,3 @@ func _to_int(raw: Variant) -> int:",
    " \tif raw is String and raw.is_valid_int():",
    " \t\treturn raw.to_int()",
    "+\tif raw is StringName and raw.is_valid_int():",
    "",
])
messages = clone_check.diff_duplicates(copied, edited_diff)
check("an untouched function already in the tree is never re-judged", messages == [], str(messages))

# literals and comments normalise
RENAMED = """extends RefCounted

func _parse(raw: Variant) -> int:
\t# parse a raw value into an int
\tif raw is int:
\t\treturn raw
\tif raw is float:
\t\treturn int(raw)
\tif raw is bool:
\t\treturn 1 if raw else 0
\tif raw is String and raw.is_valid_int():
\t\treturn raw.to_int()
\treturn 7
"""
renamed = repo("renamed", {"Core/Unit.gd": OWNER, "Core/Deck.gd": RENAMED})
messages = clone_check.diff_duplicates(renamed, new_file_diff("Core/Deck.gd", RENAMED))
check("a pasted helper with a renamed local and a comment is still named",
      len(messages) >= 1 and any("Core/Deck.gd" in item for item in messages), str(messages))

# two new copies in one change
twin = repo("twin", {"Core/A.gd": COERCER, "Core/B.gd": COERCER})
messages = clone_check.diff_duplicates(
    twin,
    new_file_diff("Core/A.gd", COERCER) + new_file_diff("Core/B.gd", COERCER),
)
check("two new copies in one change are paired",
      len(messages) == 1
      and any(item.startswith("Core/B.gd:") and "duplicates" in item for item in messages)
      and any("Core/A.gd" in item for item in messages), str(messages))

# an added line never stitches two blocks into a phantom duplicate
STITCH_LEFT = """\tvar a1: int = compute_one(1)
\tvar a2: int = compute_two(a1)
\tvar a3: int = compute_three(a2)
\tif a3 > 10:
\t\ta3 = 10
"""
STITCH_INSERT = """\tvar extra_one: int = 1
\tvar extra_two: int = extra_one + 1
\tvar extra_three: int = extra_two + 1
\tvar extra_four: int = extra_three + 1
\tvar extra_five: int = extra_four + 1
"""
STITCH_RIGHT = """\tvar b1: int = resolve_one(a3)
\tvar b2: int = resolve_two(b1)
\tif b2 < 0:
\t\tb2 = 0
\tapply_damage(b2)
"""
stitched_owner = repo("stitch", {
    "Scenes/A.gd": "extends Node\n\nfunc keep() -> void:\n" + STITCH_LEFT + STITCH_INSERT + STITCH_RIGHT,
    "Scenes/B.gd": "extends Node\n\nfunc run() -> void:\n" + STITCH_LEFT + STITCH_RIGHT,
})
stitch_diff = "\n".join([
    "diff --git a/Scenes/A.gd b/Scenes/A.gd",
    "--- a/Scenes/A.gd",
    "+++ b/Scenes/A.gd",
    "@@ -8,0 +9,5 @@",
    *("+" + line for line in STITCH_INSERT.splitlines()),
    "",
])
messages = clone_check.diff_duplicates(
    stitched_owner,
    stitch_diff + new_file_diff("Scenes/B.gd", "extends Node\n\nfunc run() -> void:\n" + STITCH_LEFT + STITCH_RIGHT),
)
check("an added line never stitches two blocks into a phantom duplicate", messages == [], str(messages))

# a copied block is named
BLOCK = """extends Node

func run() -> void:
\tvar first: int = compute_one(1)
\tvar second: int = compute_two(first)
\tvar third: int = compute_three(second)
\tif third > 10:
\t\tthird = 10
\tif third < 0:
\t\tthird = 0
\tapply_damage(third)
\trefresh_view()
\tplay_sound(third)
\treturn
"""
BLOCK_COPY = BLOCK.replace("func run() -> void:", "func go() -> void:")
BLOCK_PADDED = BLOCK.replace(
    "func run() -> void:",
    "func go() -> void:\n"
    "\tvar pad: int = compute_zero()\n"
    "\tvar extra: int = pad + 1\n"
    "\tvar guard: int = clamp_zero(extra)\n"
    "\tvar total: int = guard + pad",
)
block_owner = repo("block", {"Scenes/A.gd": BLOCK, "Scenes/B.gd": BLOCK_COPY})
padded_owner = repo("block-padded", {"Scenes/A.gd": BLOCK, "Scenes/B.gd": BLOCK_PADDED})
messages = clone_check.diff_duplicates(padded_owner, new_file_diff("Scenes/B.gd", BLOCK_PADDED))
check("a copied inline block is a finding", any("line block" in item for item in messages), str(messages))
check("...and a whole-function copy is reported once, not also as a block",
      len(clone_check.diff_duplicates(block_owner, new_file_diff("Scenes/B.gd", BLOCK_COPY))) == 1)
CROSS_BLOCK = "\n".join(f"\tvar v{index}: int = step_{index}({index})" for index in range(15))
cross_owner = repo("block-cross", {
    "Core/A.gd": "extends RefCounted\n\nfunc _run() -> void:\n" + CROSS_BLOCK + "\n",
    "GDTest/B.gd": "extends GdUnitTestSuite\n\nfunc go() -> void:\n"
    "\tvar pad_one: int = first_guard(1)\n"
    "\tvar pad_two: int = second_guard(pad_one)\n"
    "\tvar pad_three: int = third_guard(pad_two)\n"
    "\tvar pad_four: int = fourth_guard(pad_three)\n"
    "\tvar pad_five: int = fifth_guard(pad_four)\n" + CROSS_BLOCK + "\n",
})
cross_messages = clone_check.diff_duplicates(
    cross_owner,
    new_file_diff("GDTest/B.gd", (cross_owner / "GDTest" / "B.gd").read_text(encoding="utf-8")),
)
check("a block copied between game code and a test is matched at both window widths",
      any("GDTest/B.gd" in item and "line block" in item for item in cross_messages),
      str(cross_messages))

# the tree report never fails
rows = clone_check.tree_duplicates(block_owner, limit=5)
check("--tree lists the legacy pair without failing",
      len(rows) >= 1 and any("Scenes/A.gd" in row for row in rows), str(rows))


# CLI over a real git fixture
def git_fixture(root: Path) -> bool:
    identity = ("-c", "user.email=clone@example.invalid", "-c", "user.name=clone")
    commands = (
        ("-c", "init.defaultBranch=main", "init", "--quiet"),
        (*identity, "add", "--all"),
        (*identity, "commit", "--quiet", "-m", "fixture"),
    )
    for arguments in commands:
        completed = subprocess.run(
            ["git", "-C", str(root), *arguments], capture_output=True, text=True, check=False
        )
        if completed.returncode != 0:
            return False
    return True


def run_cli(root: Path, *arguments: str) -> tuple[int, str]:
    buffer = io.StringIO()
    argv = sys.argv
    try:
        sys.argv = ["clone_check.py", "--root", str(root), *arguments]
        with contextlib.redirect_stdout(buffer):
            code = clone_check.main()
    finally:
        sys.argv = argv
    return code, buffer.getvalue()


def git_add(root: Path, *paths: str) -> bool:
    completed = subprocess.run(
        ["git", "-C", str(root), "add", "--", *paths], capture_output=True, text=True, check=False
    )
    return completed.returncode == 0


git_root = repo("git", {"Core/Unit.gd": OWNER})
if git_fixture(git_root):
    (git_root / "Core" / "Deck.gd").write_text(COERCER, encoding="utf-8")
    code, printed = run_cli(git_root, "--diff")
    check("the CLI exits 1 on a paste the working change adds",
          code == 1 and "_coerce_int" in printed, printed[-300:])
    (git_root / "Core" / "Deck.gd").write_text(FRESH, encoding="utf-8")
    code, printed = run_cli(git_root, "--diff")
    check("...and 0 once the new helper carries its own logic", code == 0, printed[-300:])
else:
    check("git is available to build the CLI fixture", False, "git fixture failed")

staged_root = repo("git-staged", {"Core/Unit.gd": OWNER})
if git_fixture(staged_root):
    (staged_root / "Core" / "Deck.gd").write_text(COERCER, encoding="utf-8")
    staged = git_add(staged_root, "Core/Deck.gd")
    (staged_root / "Core" / "Deck.gd").write_text(FRESH, encoding="utf-8")
    code, printed = run_cli(staged_root, "--diff", "--staged")
    check("--staged judges the index blob, not the working copy",
          staged and code == 1 and "_coerce_int" in printed, printed[-300:])
    code, printed = run_cli(staged_root, "--diff")
    check("...while a plain --diff still judges the working copy", code == 0, printed[-300:])
else:
    check("git is available to build the staged fixture", False, "git fixture failed")

gdt_root = repo("gdt", {"GDTest/A.gd": OWNER, "GDTest/B.gd": COERCER})
messages = clone_check.diff_duplicates(gdt_root, new_file_diff("GDTest/B.gd", COERCER))
check("a new GDTest helper copied from another suite is a finding",
      len(messages) == 1 and "GDTest/B.gd" in messages[0], str(messages))
tools_root = repo("tools", {"Tools/A.gd": OWNER, "Tools/B.gd": COERCER})
messages = clone_check.diff_duplicates(tools_root, new_file_diff("Tools/B.gd", COERCER))
check("a new Tools script copied from another tool is a finding",
      len(messages) == 1 and "Tools/B.gd" in messages[0], str(messages))
check("the legacy clone count is exposed for the ratchet",
      clone_check.tree_duplicate_count(block_owner) >= 1, str(clone_check.tree_duplicate_count(block_owner)))

# summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
