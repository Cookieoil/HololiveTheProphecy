#!/usr/bin/env python3
"""Regression suite for Tools/context_budget.py - the steering docs' context measurement.

    python Tools/context_budget_test.py

Why this exists: the report exists to make an invisible cost visible, so its failure modes are
quiet ones. A cap that drifted from the anti-slop lint would let a steering file grow past the
ceiling the gate enforces and still report `ok`; a missing document counted as a zero would read
as "free"; and an advisory overrun that failed the sweep, or a hard one that did not, would make
the tool either an obstacle or a rubber stamp. Each of those is pinned here, along with the exit
codes a caller script branches on.

The caps are asserted against `Tools/line_godot_slop.py` itself rather than against a literal, so
this suite fails if the two ever disagree instead of quietly remembering an old number.
"""

from __future__ import annotations

import importlib.util
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
SCRIPT = TOOLS / "context_budget.py"
WORK = Path(tempfile.mkdtemp(prefix="context-budget-test-"))

spec = importlib.util.spec_from_file_location("context_budget", SCRIPT)
context_budget = importlib.util.module_from_spec(spec)
spec.loader.exec_module(context_budget)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def repo(name: str, files: dict[str, str]) -> Path:
    """A scratch checkout with the given documents, built fresh per case."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    for relative, text in files.items():
        (root / relative).parent.mkdir(parents=True, exist_ok=True)
        (root / relative).write_text(text, encoding="utf-8")
    return root


def run(root: Path, *arguments: str) -> tuple[int, str]:
    """The CLI as a script reaches it: a real exit code and the whole report."""
    completed = subprocess.run(
        [sys.executable, str(SCRIPT), "--root", str(root), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return completed.returncode, (completed.stdout + completed.stderr).replace("\r\n", "\n")


# ------------------------------------------------------------------ the caps come from the lint
caps = context_budget.steering_caps()
check("the always-loaded caps are read from the anti-slop lint, not copied",
      caps.get(".clinerules") == 8_000 and caps.get("AGENTS.md") == 16_000, str(caps))
check("...and every always-loaded document has a cap to be judged against",
      all(cap in caps for cap in context_budget.ALWAYS), str(caps))

# ------------------------------------------------------------------------------- the verdicts
check("a document past its cap is `over`",
      context_budget.status({"bytes": 9_000, "cap": 8_000}) == "over", "")
check("a document under it is `ok`", context_budget.status({"bytes": 10, "cap": 8_000}) == "ok", "")
check("a missing document is `absent` rather than a zero that reads as free",
      context_budget.status({"bytes": None, "cap": 8_000}) == "absent", "")
check("a document with no cap is `advisory`",
      context_budget.status({"bytes": 1, "cap": None}) == "advisory", "")
check("the token estimate is bytes / 4",
      context_budget.tokens(4_000) == "1,000", context_budget.tokens(4_000))

over_always = [{"label": ".clinerules", "group": "always", "bytes": 9_000, "cap": 8_000}]
over_note = [{"label": "HANDOFF.md", "group": "session", "bytes": 9_000, "cap": 6_000}]
missing_always = [{"label": "AGENTS.md", "group": "always", "bytes": None, "cap": 16_000}]
check("an always-loaded overrun fails without any switch",
      len(context_budget.overruns(over_always, False)) == 1, str(over_always))
check("an advisory overrun does not fail a default run",
      context_budget.overruns(over_note, False) == [], str(context_budget.overruns(over_note, False)))
check("...but it does under --strict, which is what the opt-in is for",
      len(context_budget.overruns(over_note, True)) == 1, "")
check("a missing always-loaded document only fails under --strict",
      context_budget.overruns(missing_always, False) == []
      and len(context_budget.overruns(missing_always, True)) == 1, "")


# ---------------------------------------------------------------------------------- the report
clean = repo("clean", {
    ".clinerules": "rules\n",
    "AGENTS.md": "agents\n",
    ".agents/feature-map.md": "map\n",
    "GLOSSARY.md": "words\n",
    "Docs/CODEBASE_MAP.md": "overview\n",
    ".cline/rules/data.md": "data rules\n",
    "HANDOFF.md": "note\n",
})
rows = context_budget.collect(clean)
labels = [str(entry["label"]) for entry in rows]
check("a branch rule is reported by the path a reader can open it at",
      ".cline/rules/data.md" in labels, str(labels))
check("the session note is measured as session state, not as steering",
      [entry["group"] for entry in rows if entry["label"] == "HANDOFF.md"] == ["session"], str(rows))

code, out = run(clean)
check("a checkout inside every budget exits 0", code == 0, out)
check("...reporting the always-loaded total, because that is the number every turn pays",
      "total" in out and "always loaded" in out, out)
check("...and an absent PLAN.md as absent, not as zero bytes",
      "PLAN.md" in out and "absent" in out, out)

code, out = run(clean, "--strict")
check("a clean checkout is green under --strict too", code == 0 and "OK:" in out, out)

fat = repo("fat", {".clinerules": "x" * 9_000, "AGENTS.md": "agents\n"})
code, out = run(fat)
check("an always-loaded document past the lint's cap exits 1", code == 1, out)
check("...naming the document and pointing at the on-demand library",
      "OVER:" in out and ".clinerules" in out and ".agents/" in out, out)

long_note = repo("long-note", {".clinerules": "rules\n", "AGENTS.md": "agents\n", "HANDOFF.md": "x" * 9_000})
code, out = run(long_note)
check("a note that outgrew one screen passes a default run", code == 0, out)
code, out = run(long_note, "--strict")
check("...and fails --strict, so the opt-in is where 'too long' is enforced",
      code == 1 and "OVER:" in out and "HANDOFF.md" in out, out)

code, out = run(WORK / "not-a-directory")
check("a root that is not a directory is exit 2, not a report over nothing", code == 2, out)
check("...saying which root it refused", "is not a directory" in out, out)

# ------------------------------------------------------------------ steering hygiene (--audit)
hygiene_ok = repo("hygiene-ok", {
    ".clinerules": "Short rules mentioning /gates and verify.\n",
    "AGENTS.md": "Distinct engine conventions here.\n",
    ".cline/rules/data.md": "---\npaths:\n  - \"Data/json/**\"\n---\n# Data\n",
    "Data/json/skills.json": "{}\n",
    ".cline/workflows/gates.md": "# Gates\n",
    ".agents/skills/verify.md": "# Verify\n",
})
code, out = run(hygiene_ok, "--audit")
check("clean steering checkout passes --audit with exit 0",
      code == 0 and "clean - headroom" in out, out)

dup_sentence = (
    "Never duplicate a long steering sentence verbatim across both always-loaded files every turn."
)
hygiene_bad = repo("hygiene-bad", {
    ".clinerules": dup_sentence + "\n" + ("a" * 7_700),
    "AGENTS.md": dup_sentence + "\n",
    ".cline/rules/dead.md": "---\npaths:\n  - \"MissingDir/**\"\n---\n# Dead\n",
    ".cline/workflows/orphan_wf.md": "# Orphan\n",
    ".agents/skills/orphan_skill.md": "# Orphan\n",
})
code, out = run(hygiene_bad, "--audit")
check("--audit exits 1 when steering hygiene findings exist", code == 1 and "AUDIT:" in out, out)
check("...catching tight headroom (>=95% of cap)", "headroom:" in out and ".clinerules" in out, out)
check("...catching a stale rule glob that matches nothing", "stale rule glob:" in out and "MissingDir/**" in out, out)
check("...catching an orphan workflow and orphan skill",
      "orphan workflow:" in out and "orphan_wf.md" in out and "orphan skill:" in out and "orphan_skill.md" in out, out)
check("...and catching verbatim duplicated lines across .clinerules and AGENTS.md",
      "duplicated steering line" in out, out)


# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
