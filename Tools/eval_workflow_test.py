#!/usr/bin/env python3
"""Regression suite for Tools/eval_workflow.py - the workflow scored against its own evidence.

    python Tools/eval_workflow_test.py

Why this exists: this tool is the one that decides whether the *workflow* regressed, so a
wrong verdict either hides a broken picker or reddens a healthy tree. Every case below pins a
direction that goes wrong silently:

  * a commit whose game code the picker answers with nothing is a FAIL, because a scoped run
    that skips everything the change broke is the failure the picker exists to prevent;
  * a runtime script no suite names is *not* that failure, because the picker escalates it to
    ALL - grading the safe direction as a miss would teach a caller to distrust the report;
  * a stale summary record is reported but not scored against HEAD, the same rule
    `Tools/verify_done.ps1` applies to a sweep that ran before the last edit;
  * all-time history is never replayed - a failure a later commit fixed must not keep the
    report red forever, which is what the recent-window rule exists for.

Every case builds a scratch repository the suite writes itself and drives the real script,
so the pinned behaviour is the tool's, not a copy of its logic.
"""

from __future__ import annotations

import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("eval_workflow.py")
WORK = Path(tempfile.mkdtemp(prefix="eval-workflow-test-"))
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def git(root: Path, *arguments: str) -> None:
    subprocess.run(
        ["git", "-C", str(root), "-c", "user.email=t@example.invalid",
         "-c", "user.name=t", *arguments],
        capture_output=True,
        text=True,
        check=False,
    )


def make_repo(name: str, runtime: bool = True) -> Path:
    """A scratch repository with one suite and (optionally) one runtime script, committed."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    (root / "Tools").mkdir(parents=True)
    (root / "Core").mkdir(parents=True)
    (root / "GDTest").mkdir(parents=True)
    (root / "reports").mkdir(parents=True)
    (root / "AGENTS.md").write_text("# agents\n", encoding="utf-8")
    (root / ".clinerules").write_text("# rules\n", encoding="utf-8")
    (root / "project.godot").write_text("[autoload]\n", encoding="utf-8")
    if runtime:
        (root / "Core" / "Widget.gd").write_text("class_name Widget\nextends Node\n", encoding="utf-8")
    (root / "GDTest" / "WidgetTest.gd").write_text("extends GdUnitTestSuite\n", encoding="utf-8")
    git(root, "init", "-q")
    git(root, "add", ".")
    git(root, "commit", "-q", "-m", "stub")
    return root


def run(root: Path, *args: str) -> tuple[int, str]:
    done = subprocess.run(
        [sys.executable, str(SCRIPT), "--root", str(root), *args],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return done.returncode, (done.stdout + done.stderr).replace("\r\n", "\n")


def run_json(root: Path, *args: str) -> tuple[int, dict]:
    code, out = run(root, "--json", *args)
    try:
        parsed = json.loads(out)
    except json.JSONDecodeError:
        parsed = {}
    return code, parsed if isinstance(parsed, dict) else {}


def by_name(payload: dict) -> dict[str, dict]:
    checks = payload.get("checks")
    if not isinstance(checks, list):
        return {}
    return {str(entry.get("check")): entry for entry in checks if isinstance(entry, dict)}


# --- the empty tree: every check skips rather than inventing a verdict -----------------------
repo_empty = make_repo("empty", runtime=False)
code, payload = run_json(repo_empty)
checks = by_name(payload)
check("an empty checkout exits 0", code == 0, json.dumps(payload)[:300])
check("...skipping scoping for lack of a runtime change",
      checks.get("scoping", {}).get("status") == "SKIP", str(checks.get("scoping")))
check("...skipping compaction for lack of a recorded check",
      checks.get("compaction", {}).get("status") == "SKIP", str(checks.get("compaction")))
check("...skipping gates for lack of a sweep history",
      checks.get("gates", {}).get("status") == "SKIP", str(checks.get("gates")))
check("...and passing the budget over the always-loaded docs it does have",
      checks.get("budget", {}).get("status") == "PASS", str(checks.get("budget")))


# --- scoping: silent emptiness fails, an ALL escalation does not -----------------------------
repo_scope = make_repo("scope")
# A suite that names the runtime script, so a change to it is a scoped hit rather than an
# escalation - this is the healthy shape the check has to call PASS.
(repo_scope / "GDTest" / "WidgetTest.gd").write_text(
    "extends GdUnitTestSuite\n# drives Core/Widget.gd through Widget\n", encoding="utf-8"
)
(repo_scope / "Core" / "Widget.gd").write_text("class_name Widget\nextends Node\nvar a := 1\n",
                                               encoding="utf-8")
git(repo_scope, "add", ".")
git(repo_scope, "commit", "-q", "-m", "scope the widget")
code, payload = run_json(repo_scope, "--commits", "5")
scoping = by_name(payload).get("scoping", {})
check("a runtime change the picker scopes passes", scoping.get("status") == "PASS", str(scoping))
check("...reporting it as a scoped hit rather than an escalation",
      int(scoping.get("scoped", 0)) >= 1, str(scoping))
check("...with no silent miss", int(scoping.get("silent", -1)) == 0, str(scoping))

# The dangerous direction: runtime code no suite names, so the picker's own rule escalates to
# ALL - which is safe. Strip the escalation by making the script reachable by name but giving
# the tree a suite set that still selects nothing, and the check must call it silent.
repo_silent = make_repo("silent")
(repo_silent / "Core" / "Orphan.gd").write_text("extends Node\nvar b := 2\n", encoding="utf-8")
git(repo_silent, "add", ".")
git(repo_silent, "commit", "-q", "-m", "an orphan script")
code, payload = run_json(repo_silent, "--commits", "5")
silent_check = by_name(payload).get("scoping", {})
# `Tools/affected_tests.py` escalates an unnamed *runtime* script to ALL, so this case is a
# PASS with an escalation - the assertion pins that safe behaviour rather than a silent pass.
check("an unnamed runtime script escalates to ALL rather than passing silently",
      silent_check.get("status") == "PASS" and int(silent_check.get("escalated", 0)) >= 1,
      str(silent_check))

# The failure the check exists for: game code the picker answers with *nothing* and does not
# escalate. A scene is the shape that reaches it - `unscoped_reason` only escalates an unnamed
# `.gd`, so a `.tscn` no suite references and no script backs is a scoped run of zero suites,
# which certifies a change nobody looked at.
repo_void = make_repo("void")
(repo_void / "Scenes").mkdir(parents=True)
(repo_void / "Scenes" / "Orphan.tscn").write_text(
    '[gd_scene format=3]\n\n[node name="Orphan" type="Node2D"]\n', encoding="utf-8"
)
git(repo_void, "add", ".")
git(repo_void, "commit", "-q", "-m", "a scene no suite names")
code, payload = run_json(repo_void, "--commits", "5")
void_check = by_name(payload).get("scoping", {})
check("game code the picker answers with nothing FAILS",
      void_check.get("status") == "FAIL", str(void_check))
check("...counting it as a silent miss rather than an escalation",
      int(void_check.get("silent", 0)) >= 1, str(void_check))
check("...and naming the commit and the path that was dropped",
      any("Orphan.tscn" in str(miss) for miss in void_check.get("misses", [])),
      str(void_check.get("misses")))
code, _ = run(repo_void, "--strict")
check("...so --strict exits 1 on that direction", code == 1, f"exit={code}")


# --- compaction: a live failing record fails, a stale one only skips ------------------------
def write_summaries(root: Path, rows: list[dict]) -> None:
    path = root / "reports" / "summary_history.jsonl"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(json.dumps(row) for row in rows) + "\n", encoding="utf-8")


def summary_row(when: str, artifact: str, preservation: str) -> dict:
    return {
        "schema": 2,
        "when": when,
        "source": "test",
        "passed": artifact == "PASS" and preservation == "PASS",
        "probes": {
            "intent": "PASS",
            "recall": "PASS",
            "artifact": artifact,
            "continuation": "PASS",
            "preservation": preservation,
        },
        "missing": {},
    }


repo_live = make_repo("live")
# Timestamps far in the future, so the record is newer than any commit and reads as live.
write_summaries(repo_live, [
    summary_row("2999-01-01T00:00:01", "FAIL", "FAIL"),
    summary_row("2999-01-01T00:00:02", "FAIL", "FAIL"),
    summary_row("2999-01-01T00:00:03", "FAIL", "PASS"),
])
code, payload = run_json(repo_live)
compaction = by_name(payload).get("compaction", {})
check("a live summary record that keeps losing artifacts FAILS",
      compaction.get("status") == "FAIL", str(compaction))
check("...naming artifact as the probe to tune",
      "artifact" in str(compaction.get("detail", "")), str(compaction))

repo_stale = make_repo("stale")
# Timestamps from before any commit, so the record describes a tree nobody can check out.
write_summaries(repo_stale, [
    summary_row("2000-01-01T00:00:01", "FAIL", "FAIL"),
    summary_row("2000-01-01T00:00:02", "FAIL", "FAIL"),
    summary_row("2000-01-01T00:00:03", "FAIL", "FAIL"),
])
code, payload = run_json(repo_stale)
compaction = by_name(payload).get("compaction", {})
check("a stale summary record skips rather than judging HEAD",
      compaction.get("status") == "SKIP", str(compaction))
check("...saying why, so the reader knows to re-run the check",
      "stale" in str(compaction.get("detail", "")), str(compaction))
check("...and still showing the rate the stale record measured",
      "artifact" in str(compaction.get("detail", "")), str(compaction))

repo_few = make_repo("few")
write_summaries(repo_few, [summary_row("2999-01-01T00:00:01", "FAIL", "FAIL")])
code, payload = run_json(repo_few)
compaction = by_name(payload).get("compaction", {})
check("one recorded run skips, because a rate needs a denominator",
      compaction.get("status") == "SKIP", str(compaction))

# SCHEMA: a row recorded under a superseded checker contract is history, not a live rate.
repo_legacy = make_repo("legacy")
write_summaries(repo_legacy, [
    {"when": "2999-01-01T00:00:01", "source": "old", "passed": False,
     "probes": {"preservation": "FAIL"}, "missing": {"preservation": 4}},
    {"when": "2999-01-01T00:00:02", "source": "old", "passed": False,
     "probes": {"preservation": "FAIL"}, "missing": {"preservation": 4}},
    {"when": "2999-01-01T00:00:03", "source": "old", "passed": False,
     "probes": {"preservation": "FAIL"}, "missing": {"preservation": 4}},
])
code, payload = run_json(repo_legacy)
compaction = by_name(payload).get("compaction", {})
check("a pre-schema record is not scored against the current contract",
      compaction.get("status") == "SKIP", str(compaction))
check("...and the legacy rows it skipped are counted rather than hidden",
      "3 legacy row(s) not scored" in str(compaction.get("detail", "")), str(compaction))

# Mixed history: legacy rows beside enough current rows for a rate; the verdict must name them.
repo_mixed = make_repo("mixed")
write_summaries(repo_mixed, [
    {"when": "2999-01-01T00:00:01", "source": "old", "passed": False,
     "probes": {"preservation": "FAIL"}, "missing": {"preservation": 4}},
    {"when": "2999-01-01T00:00:02", "source": "old", "passed": False,
     "probes": {"preservation": "FAIL"}, "missing": {"preservation": 4}},
    summary_row("2999-01-01T00:00:03", "PASS", "PASS"),
    summary_row("2999-01-01T00:00:04", "PASS", "PASS"),
    summary_row("2999-01-01T00:00:05", "PASS", "PASS"),
])
code, payload = run_json(repo_mixed)
compaction = by_name(payload).get("compaction", {})
check("legacy rows beside enough current rows are not scored into the rate",
      compaction.get("status") == "PASS", str(compaction))
check("...and the scored verdict still names the legacy rows it skipped",
      "2 legacy row(s) not scored" in str(compaction.get("detail", "")), str(compaction))


# --- gates: a flaky gate in the recent window fails; an ancient one does not ----------------
def write_history(root: Path, sweeps: list[dict]) -> None:
    path = root / "reports" / "gate_history.jsonl"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(json.dumps(sweep) for sweep in sweeps) + "\n", encoding="utf-8")


def sweep(status: str) -> dict:
    return {"when": "2999-01-01T00:00:00", "mode": "full", "head": "x",
            "gates": [{"name": "Flaky gate", "status": status, "ms": 1}]}


repo_flaky = make_repo("flaky")
# 10 judged sweeps, 4 failures: above the quarter ceiling, so it must FAIL.
write_history(repo_flaky, [sweep("FAIL") for _ in range(4)] + [sweep("PASS") for _ in range(6)])
code, payload = run_json(repo_flaky)
gates = by_name(payload).get("gates", {})
check("a gate failing a quarter of the recent sweeps FAILS", gates.get("status") == "FAIL", str(gates))
check("...naming the gate and its rate", "Flaky gate" in str(gates.get("detail", "")), str(gates))

repo_old = make_repo("oldflaky")
# The same flakiness, but pushed out of the recent window by 20 clean sweeps after it. A
# workflow that was fixed must read as fixed, or the report stays red over a tree nobody has.
write_history(
    repo_old,
    [sweep("FAIL") for _ in range(10)] + [sweep("PASS") for _ in range(25)],
)
code, payload = run_json(repo_old)
gates = by_name(payload).get("gates", {})
check("a failure the recent window no longer contains does not fail the report",
      gates.get("status") == "PASS", str(gates))

repo_thin = make_repo("thin")
write_history(repo_thin, [sweep("FAIL") for _ in range(3)])
code, payload = run_json(repo_thin)
gates = by_name(payload).get("gates", {})
check("a gate judged fewer than the minimum skips rather than reporting a rate",
      gates.get("status") == "SKIP", str(gates))


# --- budget: an always-loaded doc past its cap fails ----------------------------------------
repo_fat = make_repo("fat")
(repo_fat / "AGENTS.md").write_text("x" * 40_000, encoding="utf-8")
code, payload = run_json(repo_fat)
budget = by_name(payload).get("budget", {})
check("an always-loaded doc past its cap FAILS", budget.get("status") == "FAIL", str(budget))
check("...naming the document", "AGENTS.md" in str(budget.get("detail", "")), str(budget))


# --- --strict is what turns a regression into a non-zero exit -------------------------------
code, _ = run(repo_flaky, "--strict")
check("--strict exits 1 on a regression", code == 1, f"exit={code}")
code, _ = run(repo_empty, "--strict")
check("--strict exits 0 when every check skips or passes", code == 0, f"exit={code}")
code, _ = run(repo_flaky)
check("without --strict a regression still exits 0, so it is a report and not a gate",
      code == 0, f"exit={code}")

code, _ = run(Path(tempfile.gettempdir()) / "definitely-not-a-directory", "--json")
check("a root that is not a directory exits 2", code == 2, f"exit={code}")

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in failures:
    print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
