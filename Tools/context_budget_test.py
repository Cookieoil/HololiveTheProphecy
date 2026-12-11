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
import json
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

# ------------------------------------------------- the MCP registry is a budget too
# The schemas are charged on every request, called or not, so the report measures the reply the
# client receives rather than the server file: a file's size moves with its own prose, and a tool
# nobody calls still costs its schema on every turn.
check("a checkout with no MCP server has no registry to measure",
      context_budget.tool_schema_bytes(repo("no-mcp", {".clinerules": "rules\n"})) is None, "")
measured = context_budget.tool_schema_bytes(TOOLS.parent)
check("this checkout's registry is measured from its tool list, not from the file's size",
      isinstance(measured, int) and 0 < measured < (TOOLS / "repo_mcp.py").stat().st_size, str(measured))
tiny = repo("tiny-mcp", {})
(tiny / "Tools").mkdir(parents=True, exist_ok=True)
(tiny / "Tools" / "repo_mcp.py").write_text(
    '"""' + ("x" * 4_000) + '"""\n\n\ndef tool_list():\n    return [{"name": "a"}]\n', encoding="utf-8"
)
small = context_budget.tool_schema_bytes(tiny)
check("...so a long docstring in the server does not inflate the number",
      isinstance(small, int) and small < 200, str(small))
registry_rows = [entry for entry in context_budget.collect(TOOLS.parent) if entry["group"] == "mcp"]
check("the registry is reported as its own group, with the cap the report enforces",
      len(registry_rows) == 1 and registry_rows[0]["cap"] == context_budget.MCP_CAP, str(registry_rows))
check("...and it is judged by the same `over` rule as every other row",
      context_budget.status({"bytes": context_budget.MCP_CAP + 1, "cap": context_budget.MCP_CAP}) == "over", "")
code, out = run(TOOLS.parent)
check("...while a report of this checkout prints it beside the always-loaded total",
      code == 0 and "MCP registry" in out, out)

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


# --------------------------------------------------------------- the registry against real use
# A tool nobody calls still costs its schema on every request, so the audit that decides what earns
# its place has to read what the server actually recorded - not what a reader remembers using.
check("a tree with no MCP server advertises no tools to audit",
      context_budget.tool_names(repo("audit-no-mcp", {".clinerules": "rules\n"})) == [], "")
check("this checkout's registry names its tools from the server, not from a list kept here",
      "repo_context" in context_budget.tool_names(TOOLS.parent),
      str(context_budget.tool_names(TOOLS.parent)[:5]))

check("an absent pressure log is 'nothing measured', not 'nothing called'",
      context_budget.tool_usage(repo("audit-no-log", {".clinerules": "rules\n"})) is None, "")

logged = repo("audit-log", {".clinerules": "rules\n"})
(logged / "reports").mkdir(parents=True, exist_ok=True)
rows_written = [
    {"at": 1, "tool": "repo_context", "chars": 1_000},
    {"at": 2, "tool": "repo_context", "chars": 500},
    {"at": 3, "tool": "compact", "chars": 0},
    {"at": 4, "tool": "repo_search", "chars": 200},
]
(logged / "reports" / "context_pressure.jsonl").write_text(
    "\n".join(json.dumps(row) for row in rows_written) + "\nnot json\n", encoding="utf-8"
)
usage = context_budget.tool_usage(logged)
check("a tool's calls and characters are summed from the server's own rows",
      usage is not None and usage.get("repo_context") == (2, 1_500), str(usage))
check("...a compaction marker is a session boundary, not a tool nobody called",
      usage is not None and context_budget.COMPACT_MARKER not in usage, str(usage))
check("...and a malformed line is skipped rather than counted as a tool",
      usage is not None and set(usage) == {"repo_context", "repo_search"}, str(usage))

code, out = run(logged, "--tools")
check("--tools is informational: a checkout with no server still exits 0",
      code == 0 and "no MCP server" in out, out)
(logged / "Tools").mkdir(parents=True, exist_ok=True)
(logged / "Tools" / "repo_mcp.py").write_text(
    'def tool_list():\n    return [{"name": "repo_context"}, {"name": "repo_never"}]', encoding="utf-8"
)
code, out = run(logged, "--tools")
check("--tools counts the called tools and names the ones that only cost their schema",
      code == 0 and "called 1 of 2" in out and "repo_never" in out and "never called in this log:" in out,
      out)
check("...exits 0 even with an unused tool, because retirement is a cadence and not a gate",
      code == 0, out)
check("--tools never changes the overrun verdict a report already made",
      run(fat, "--tools")[0] == run(fat)[0], run(fat, "--tools")[1])


# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
