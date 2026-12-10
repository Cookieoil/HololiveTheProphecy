#!/usr/bin/env python3
"""Regression suite for Tools/compact_summary.py - anchored iterative compaction.

    python Tools/compact_summary_test.py

Pins the properties that make a single-session compaction trustworthy:
  * generated summaries pass Tools/verify_summary.py (`--verify`) end to end,
  * `--merge` carries prior decisions, dead ends and examined files without duplicating them,
  * restorable log paths under `reports/test-logs/` and `reports/cmd-logs/` survive,
  * `--smol-prompt` emits an explicit keep instruction wrapping the anchored sections,
  * non-git directories exit 2 honestly rather than inventing a clean tree.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import shutil
import subprocess
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("compact_summary.py")
WORK = Path(tempfile.mkdtemp(prefix="compact-summary-test-"))

spec = importlib.util.spec_from_file_location("compact_summary", MODULE)
compact_summary = importlib.util.module_from_spec(spec)
spec.loader.exec_module(compact_summary)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def make_repo(name: str, files: dict[str, str]) -> Path:
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    for rel, text in files.items():
        (root / rel).parent.mkdir(parents=True, exist_ok=True)
        (root / rel).write_text(text, encoding="utf-8")
    for args in (
        ["init", "-q"],
        ["add", "-A"],
        ["-c", "user.email=t@example.com", "-c", "user.name=t", "commit", "-m", "seed", "-q"],
    ):
        subprocess.run(["git", "-C", str(root), *args], capture_output=True, check=False)
    return root


def run_cli(root: Path, *arguments: str) -> tuple[int, str, str]:
    stdout, stderr = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
        code = compact_summary.main([*arguments, "--root", str(root)])
    return code, stdout.getvalue(), stderr.getvalue()


tree = make_repo("basic", {
    ".gitignore": "reports/\nHANDOFF.md\n",
    "Core/Card.gd": "class_name Card\nfunc play() -> void:\n\tpass\n",
    "Docs/symbols.tsv": "# name\tkind\tlocation\nplay\tfunc\tCore/Card.gd:2-3\n",
})
(tree / "Core/Card.gd").write_text(
    "class_name Card\nfunc play() -> void:\n\treturn\nfunc draw_bonus() -> int:\n\treturn 1\n",
    encoding="utf-8",
)
(tree / "Tools").mkdir(exist_ok=True)
(tree / "Tools/helper.py").write_text("x = 1\n", encoding="utf-8")
(tree / "reports/test-logs").mkdir(parents=True, exist_ok=True)
(tree / "reports/test-logs/GDTest-CardTest.gd.log").write_text("FAILED\n", encoding="utf-8")
(tree / "reports/last_gate_summary.txt").write_text(
    "# Tools/preflight.ps1 - 2026-12-10 - mode: full - HEAD abc1234\n"
    "PASS\tCompile all scripts\n"
    "FAIL\tUnit tests (gdUnit4)\tCardTest.gd:12 failed\n",
    encoding="utf-8",
)
(tree / "HANDOFF.md").write_text(
    "# Handoff\n"
    "- Goal: Fix bonus draw on merge\n\n"
    "## Verified (ran and passed)\n"
    "- `python Tools/arch_lint.py` - clean\n\n"
    "## Decisions (made in this session)\n"
    "- keep pure helper in Core/Card.gd - avoids scene tree dependency\n\n"
    "## Dead ends (do not retry)\n"
    "- mutating hand in place during iteration - skipped merged slot\n\n"
    "## Next step\n"
    "- edit Core/Card.gd: fix draw_bonus return value\n\n"
    "- [ ] Bonus draw applies after merge\n"
    "      Check: `pwsh -File Tools/run_test.ps1 -Suite CardTest`\n",
    encoding="utf-8",
)


out_file = "reports/session_summary.md"
code, out, err = run_cli(
    tree, "--write", out_file, "--read", "Core/GameState.gd", "--verify"
)
check("generated summary exits 0 and passes all 4 verify_summary probes", code == 0, out + err)
check("...reporting KEPT on stderr", "KEPT" in err, err)
check("...saving the anchor to disk", (tree / out_file).is_file(), out_file)
check("...keeping the failing gate and restorable log path",
      "Unit tests (gdUnit4)" in out and "reports/test-logs/GDTest-CardTest.gd.log" in out, out)
check("...keeping both modified and created artifact paths",
      "Core/Card.gd" in out and "Tools/helper.py" in out, out)
check("...keeping the read-only examined file", "Core/GameState.gd" in out, out)
check("...keeping decisions and dead ends verbatim",
      "keep pure helper in Core/Card.gd" in out and "mutating hand in place" in out, out)

# Simulate a second compaction where HANDOFF.md was trimmed: prior dead ends & examined files
# from the first summary survive via `--merge` without duplicating repeated decisions.
(tree / "HANDOFF.md").write_text(
    "# Handoff\n"
    "## Decisions (made in this session)\n"
    "- keep pure helper in Core/Card.gd - avoids scene tree dependency\n"
    "- cap bonus draw at hand size - matches rules\n\n"
    "## Next step\n"
    "- edit Core/Card.gd: add cap check\n",
    encoding="utf-8",
)
code2, out2, err2 = run_cli(
    tree, "--merge", out_file, "--read", "Core/Deck.gd", "--write", out_file, "--verify"
)
check("second compaction with --merge exits 0 and stays KEPT", code2 == 0, out2 + err2)
check("...retaining earlier dead end even after HANDOFF.md dropped it",
      "mutating hand in place" in out2, out2)
check("...combining earlier and new examined files",
      "Core/GameState.gd" in out2 and "Core/Deck.gd" in out2, out2)
check("...and deduplicating repeated decisions",
      out2.count("keep pure helper in Core/Card.gd") == 1, out2)

code_p, out_p, _ = run_cli(tree, "--smol-prompt")
check("--smol-prompt wraps the anchor with compaction instructions",
      code_p == 0 and "anchored iterative summarization" in out_p and "## Artifact Trail" in out_p,
      out_p)

# Generated Docs/ and .uid sidecars in the working tree must not break `--verify` with a false REDO.
(tree / "Docs" / "CODEBASE_MAP.md").write_text("# generated\n", encoding="utf-8")
(tree / "Core" / "Card.gd.uid").write_text("uid://abc\n", encoding="utf-8")
code_g, out_g, err_g = run_cli(tree, "--verify")
check("generated Docs/ and .uid edits do not cause a false REDO under --verify",
      code_g == 0 and "KEPT" in err_g and "Card.gd.uid" not in out_g, out_g + err_g)

plain = WORK / "not-git"
plain.mkdir(parents=True, exist_ok=True)
code_e, _, err_e = run_cli(plain)
check("non-git directory exits 2 with an explicit error",
      code_e == 2 and "not inside a git repository" in err_e, err_e)

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
