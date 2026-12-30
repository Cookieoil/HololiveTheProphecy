#!/usr/bin/env python3
"""Score the AI workflow itself against repository evidence - deterministic, no LLM judge.

    python Tools/eval_workflow.py
    python Tools/eval_workflow.py --strict
    python Tools/eval_workflow.py --commits 20 --json
    python Tools/eval_workflow.py --root <checkout>

Why this exists: every large-lab report on coding agents - Anthropic's *Demystifying evals*,
Factory's compression benchmark, OpenAI's *Harness engineering* - makes the same point. A
harness improves only where its claims are measured, and a measurement that lives in a
session's memory rots the moment the session ends. This repository already *records* the
evidence (`reports/summary_history.jsonl`, `reports/gate_history.jsonl`, `git log`, the
steering caps) but nothing joins it into a verdict, so a regression in the workflow itself -
a suite picker that starts missing files, a keep-list that stops keeping decisions, a gate
that starts flaking - stays invisible until it has already cost turns.

Four checks, each scored against evidence that already exists on disk:

  * `scoping`    replay the last N commits: a commit that changed game code under `Core/`,
                 `Managers/`, `Scenes/`, `Shaders/` or `Skills/` must not get a scoped answer
                 that covers nothing. This is the only way to catch the picker's dangerous
                 direction - a scoped run that silently omits everything the change broke.
  * `compaction` per-probe pass rate from the rows of `reports/summary_history.jsonl` written
                 under `verify_summary.RECORD_SCHEMA`, so a keep-list that keeps losing the
                 same evidence is a number rather than a hunch, and a failure a later contract
                 retired is history instead of a permanent red.
  * `budget`     the always-loaded steering docs against the caps the anti-slop lint owns.
  * `gates`      gates failing more than a quarter of the sweeps that actually judged them,
                 which separates a real break from a gate that only ever skips.

The default run prints the scorecard and exits 0, because a fresh clone has no history yet
and a report that reddens a checkout for not having run anything is a gate that gets
switched off. `--strict` turns a regression into exit 1, which is what CI or a pre-push
hook wants.

Exit codes: 0 every check inside its threshold (or nothing recorded yet), 1 a check
regressed under `--strict`, 2 the root is not a directory.
"""

from __future__ import annotations

import argparse
import contextlib
import importlib.util
import io
import json
import pathlib
import subprocess
import sys
from types import ModuleType

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
# A commit is the unit of evidence: one commit is one change a reviewer merged, so replaying
# it asks whether the picker would have run the suite that commit actually touched.
COMMITS_DEFAULT = 15
# A gate failing more than a quarter of the sweeps that judged it is flaky or broken, and
# either way it costs a turn every time it lies. Judged, not run: a skip is not a pass.
GATE_FAIL_CEILING = 0.25
GATE_MIN_JUDGED = 5
# A probe failing more often than it passes is the keep-list's fault, not a bad summary's,
# which is the same rule `verify_summary.py --stats` prints beside the rate.
PROBE_FAIL_CEILING = 0.5
PROBE_MIN_RUNS = 3
# An eval measures the workflow that exists *now*, so both rate checks read a recent window.
# All-time rates belong to `Tools/gate_stats.py` and `verify_summary.py --stats`, which are
# the retro views; replaying a failure that a later commit fixed would keep this report red
# forever over evidence that describes a tree nobody can check out any more.
WINDOW_SWEEPS = 20
WINDOW_RUNS = 10
TEST_DIR = "GDTest"
# The game's own code, mirrored from `Tools/affected_tests.py`: a change here is one a scoped
# suite run has to have looked at, which is what makes silent emptiness a failure worth naming.
RUNTIME_PREFIXES = ("Core/", "Managers/", "Scenes/", "Shaders/", "Skills/")
PASS = "PASS"
FAIL = "FAIL"
SKIP = "SKIP"


def load_tool(name: str) -> ModuleType:
    """A sibling tool imported by path, so its rules stay in one file instead of a second copy."""
    spec = importlib.util.spec_from_file_location(f"eval_{name}", TOOLS_DIR / f"{name}.py")
    if spec is None or spec.loader is None:
        raise ImportError(f"cannot load {TOOLS_DIR / (name + '.py')}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def git_output(root: pathlib.Path, *arguments: str) -> list[str] | None:
    """One git listing, or None when git refused (no repository, no history)."""
    try:
        done = subprocess.run(
            ["git", "-C", str(root), *arguments],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            check=False,
        )
    except (OSError, subprocess.SubprocessError):
        return None
    if done.returncode != 0:
        return None
    return [line for line in done.stdout.splitlines() if line.strip()]


def recent_commits(root: pathlib.Path, limit: int) -> list[tuple[str, list[str]]]:
    """The last `limit` commits as `(sha, changed paths)`, oldest dropped first.

    One `git log` for the shas and one `git show` per commit, because the file list has to be
    the list *that commit* carried - a working-tree diff answers a different question and would
    grade the picker against work it never saw.
    """
    shas = git_output(root, "log", f"-n{limit}", "--format=%H")
    if not shas:
        return []
    commits: list[tuple[str, list[str]]] = []
    for sha in shas:
        paths = git_output(root, "show", "--name-only", "--format=", sha)
        if paths is None:
            continue
        commits.append((sha, [path.replace("\\", "/") for path in paths]))
    return commits


def runtime_paths(paths: list[str]) -> list[str]:
    """The game code a commit changed: what a scoped suite run has to have looked at."""
    return [
        path
        for path in paths
        if path.startswith(RUNTIME_PREFIXES) and path.endswith((".gd", ".tscn"))
    ]


def score_scoping(root: pathlib.Path, limit: int) -> dict[str, object]:
    """Replay commits: does a runtime change ever get a scoped answer that covers nothing?

    Two questions, and only the first is a failure. **Silent emptiness** is the dangerous
    direction: a commit changed game code and the picker answered "no suites, and not all of
    them", so a scoped run would have certified the change having looked at nothing. **Scoping
    efficiency** is the cost: an `ALL` answer is safe but runs every suite, so a tree where most
    runtime changes escalate has an inner loop that is really a full sweep wearing a filter.
    """
    affected = load_tool("affected_tests")
    suites = affected.load_suites(root)
    if not suites:
        return {"check": "scoping", "status": SKIP, "detail": f"no {TEST_DIR}/ suites to pick from"}
    commits = recent_commits(root, limit)
    if not commits:
        return {"check": "scoping", "status": SKIP, "detail": "git could not list a commit history"}
    silent: list[str] = []
    scoped = 0
    escalated = 0
    replayed = 0
    for sha, paths in commits:
        runtime = runtime_paths(paths)
        if not runtime:
            # A commit that touched no game code has no scoping question to answer; counting
            # it either way would dilute the rate with evidence it never produced.
            continue
        replayed += 1
        # `resolve` narrates an escalation on stderr; that is the tool's answer to a human,
        # not this report's, and letting it through would bury the scorecard.
        with contextlib.redirect_stderr(io.StringIO()):
            selected, run_all = affected.resolve(root, paths, suites)
        if run_all:
            escalated += 1
            continue
        if not selected:
            silent.append(f"{sha[:8]} changed {', '.join(runtime[:3])} but no suite was selected")
            continue
        scoped += 1
    if replayed == 0:
        return {
            "check": "scoping",
            "status": SKIP,
            "detail": f"none of the last {len(commits)} commit(s) changed game code",
        }
    status = FAIL if silent else PASS
    detail = f"{scoped}/{replayed} runtime change(s) scoped to suites, {escalated} escalated to ALL"
    return {
        "check": "scoping",
        "status": status,
        "detail": detail,
        "silent": len(silent),
        "scoped": scoped,
        "escalated": escalated,
        "replayed": replayed,
        "misses": silent[:8],
    }


def head_commit_time(root: pathlib.Path) -> str:
    """HEAD's commit time in ISO form, or '' when git cannot answer."""
    stamp = git_output(root, "log", "-1", "--format=%cI")
    if not stamp:
        return ""
    return stamp[0].strip()


def score_compaction(root: pathlib.Path) -> dict[str, object]:
    """Per-probe failure rate from the recent summary checks, not from all history."""
    verify = load_tool("verify_summary")
    history = verify.read_history(root)
    if not history:
        return {"check": "compaction", "status": SKIP, "detail": "no summary check recorded yet"}
    current = [row for row in history if verify.row_schema(row) == verify.RECORD_SCHEMA]
    legacy = len(history) - len(current)
    rows = current[-WINDOW_RUNS:]
    if len(rows) < PROBE_MIN_RUNS:
        tail = f" ({legacy} legacy row(s) not scored)" if legacy else ""
        return {
            "check": "compaction",
            "status": SKIP,
            "detail": f"{len(rows)} run(s) under the current contract; a rate needs {PROBE_MIN_RUNS}{tail}",
        }
    rates: dict[str, float] = {}
    worst: list[str] = []
    for probe in verify.PROBES:
        judged = [row for row in rows if verify.probe_status(row, probe) in ("PASS", "FAIL")]
        if not judged:
            continue
        failed = sum(1 for row in judged if verify.probe_status(row, probe) == "FAIL")
        rate = failed / len(judged)
        rates[probe] = round(rate, 4)
        if rate > PROBE_FAIL_CEILING:
            worst.append(f"{probe} fails {failed}/{len(judged)} ({rate:.0%})")
    status = FAIL if worst else PASS
    detail = "; ".join(worst) if worst else f"{len(rows)} run(s), every probe under {PROBE_FAIL_CEILING:.0%}"
    if legacy:
        detail += f" ({legacy} legacy row(s) not scored)"
    # A rate measured before the current HEAD describes a tree nobody can check out any more,
    # so a stale record says so rather than reading as a live verdict on this commit.
    newest = str(rows[-1].get("when", ""))
    head = head_commit_time(root)
    stale = bool(newest and head and newest < head[: len(newest)])
    if stale:
        # A record older than HEAD describes a tree nobody can check out any more, so it is
        # reported but not scored against this commit - the same rule `verify_done.ps1` applies
        # to a sweep that ran before the last edit. The rate stays in the detail, so the failure
        # is still visible; only the verdict on *this* HEAD is withheld.
        detail += f" (stale: newest run {newest} predates HEAD {head[:19]})"
        return {
            "check": "compaction",
            "status": SKIP,
            "detail": detail,
            "probes": rates,
            "stale": True,
        }
    return {
        "check": "compaction",
        "status": status,
        "detail": detail,
        "probes": rates,
        "stale": False,
    }


def score_budget(root: pathlib.Path) -> dict[str, object]:
    """The always-loaded steering docs against the caps the anti-slop lint owns."""
    budget = load_tool("context_budget")
    rows = [entry for entry in budget.collect(root) if entry["group"] == "always"]
    if not rows:
        return {"check": "budget", "status": SKIP, "detail": "no always-loaded doc in this tree"}
    over = budget.overruns(rows, False)
    sizes = {str(entry["label"]): entry["bytes"] for entry in rows}
    if over:
        names = ", ".join(str(entry["label"]) for entry in over)
        return {"check": "budget", "status": FAIL, "detail": f"over cap: {names}", "bytes": sizes}
    total = sum(int(entry["bytes"]) for entry in rows if entry["bytes"] is not None)
    return {
        "check": "budget",
        "status": PASS,
        "detail": f"{len(rows)} doc(s), {total:,} B always loaded",
        "bytes": sizes,
    }


def score_gates(root: pathlib.Path) -> dict[str, object]:
    """Gates failing more than a quarter of the recent sweeps that actually judged them."""
    stats = load_tool("gate_stats")
    history = root / "reports" / "gate_history.jsonl"
    if not history.is_file():
        return {"check": "gates", "status": SKIP, "detail": "no sweep history recorded yet"}
    sweeps, _ = stats.read_sweeps(history)
    if not sweeps:
        return {"check": "gates", "status": SKIP, "detail": "the sweep history holds no readable record"}
    rows = stats.gate_rows(sweeps[-WINDOW_SWEEPS:])
    flaky: list[str] = []
    judged_any = 0
    for name, row in sorted(rows.items()):
        judged = row["PASS"] + row["FAIL"]
        if judged < GATE_MIN_JUDGED:
            continue
        judged_any += 1
        rate = stats.failure_rate(row)
        if rate > GATE_FAIL_CEILING:
            flaky.append(f"{name} fails {row['FAIL']}/{judged} ({rate:.0%})")
    if not judged_any:
        return {
            "check": "gates",
            "status": SKIP,
            "detail": f"no gate was judged {GATE_MIN_JUDGED}+ times",
        }
    status = FAIL if flaky else PASS
    detail = "; ".join(flaky) if flaky else f"{judged_any} gate(s) under {GATE_FAIL_CEILING:.0%} failures"
    return {"check": "gates", "status": status, "detail": detail, "sweeps": len(sweeps)}


def render(checks: list[dict[str, object]]) -> list[str]:
    """One line per check, the failing ones first so the fix is what a reader sees."""
    order = {FAIL: 0, SKIP: 1, PASS: 2}
    lines = ["eval_workflow: the AI workflow scored against this repository's own evidence"]
    for check in sorted(checks, key=lambda entry: order.get(str(entry["status"]), 9)):
        lines.append(f"  {str(check['status']):<5} {str(check['check']):<11} {check['detail']}")
        for miss in check.get("misses", []):
            lines.append(f"        - {miss}")
    failed = [check for check in checks if check["status"] == FAIL]
    skipped = [check for check in checks if check["status"] == SKIP]
    lines.append("")
    if failed:
        names = ", ".join(str(check["check"]) for check in failed)
        lines.append(f"REGRESSED: {len(failed)} check(s) - {names}")
    else:
        note = f" ({len(skipped)} skipped for lack of recorded evidence)" if skipped else ""
        lines.append(f"OK: every check inside its threshold{note}.")
    return lines


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=TOOLS_DIR.parent,
        help="Repository root (defaults to the parent of Tools/).",
    )
    parser.add_argument("--commits", type=int, default=COMMITS_DEFAULT, help="How many commits to replay.")
    parser.add_argument(
        "--strict",
        action="store_true",
        help="Exit 1 when a check regressed (the default only reports).",
    )
    parser.add_argument("--json", action="store_true", help="Emit the scorecard as one JSON object.")
    arguments = parser.parse_args()

    root = arguments.root.resolve()
    if not root.is_dir():
        print(f"eval_workflow.py: {root} is not a directory.")
        return 2

    limit = max(1, arguments.commits)
    checks = [
        score_scoping(root, limit),
        score_compaction(root),
        score_budget(root),
        score_gates(root),
    ]
    failed = [check for check in checks if check["status"] == FAIL]

    if arguments.json:
        print(json.dumps({"checks": checks, "failed": len(failed)}, indent=2))
    else:
        for line in render(checks):
            print(line)

    if arguments.strict and failed:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
