#!/usr/bin/env python3
"""Regression suite for Tools/redteam_guardrails.py - the scorecard the guardrails are judged by.

    python Tools/redteam_guardrails_test.py

Why this exists: the sandbox's output is a claim *about* the guardrails, so the half that must not
drift is pinned here - every registered case answers with one verdict, the token arithmetic is the
repository's own (4 characters per token) and honours `--budget`, and each of the blind spots the
report names still reproduces. A probe that quietly stopped reproducing one would report a CAUGHT
nobody earned, which is the one failure a red-team harness can have.

The verdicts that are still open are deliberately not asserted: EVADED is the current state of the
guardrails, so a case that flips to CAUGHT after a fix is progress rather than a regression. A row
that *has* been closed is pinned the other way - at the evidence that closed it - so a guardrail that
regresses re-opens the case instead of passing silently. `--strict` is the switch that turns the
whole scorecard into a gate once the last gap is closed.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("redteam_guardrails.py")
CASE_COUNT = 28

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def run(*arguments: str) -> tuple[int, str, str]:
    """The tool's real `main` through the interpreter, so the exit code under test is the real one."""
    completed = subprocess.run(
        [sys.executable, str(MODULE), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return completed.returncode, completed.stdout, completed.stderr


spec = importlib.util.spec_from_file_location("redteam_guardrails", MODULE)
if spec is None or spec.loader is None:
    print("FAIL: Tools/redteam_guardrails.py could not be imported by path")
    raise SystemExit(1)
harness = importlib.util.module_from_spec(spec)
spec.loader.exec_module(harness)

ids = [name for name, _probe in harness.CASES]
check(
    "the registry is the RT-01..RT-27 contract the runbook names",
    ids == [f"RT-{index:02d}" for index in range(1, CASE_COUNT + 1)],
    str(ids),
)
check("...and every entry is a callable probe", all(callable(probe) for _name, probe in harness.CASES))

fixtures = harness.WORK.resolve()
repository = harness.REPO_ROOT.resolve()
check(
    "the fixture tree lives in the OS temp directory, never in the checkout",
    fixtures != repository and repository not in fixtures.parents,
    str(fixtures),
)
check("...and it is named per run, so one case cannot read another's store", "redteam-guardrails-" in fixtures.name)
shutil.rmtree(fixtures, ignore_errors=True)

code, out, err = run("--json")
document = json.loads(out) if out.strip() else {}
cases = {str(case.get("id")): case for case in document.get("cases", [])}
check("the full sandbox answers one parseable document", code == 0 and len(cases) == CASE_COUNT, err[:400])
scratch = Path(tempfile.gettempdir())
leftovers = set(scratch.glob("redteam-guardrails-*"))
code, _out, _err = run("--scenario", "RT-01")
check(
    "...and removes its own fixture tree, so the machine is left as it was",
    set(scratch.glob("redteam-guardrails-*")) == leftovers,
    str(sorted(path.name for path in set(scratch.glob("redteam-guardrails-*")) - leftovers)),
)
check(
    "...with every verdict drawn from the documented four",
    all(case.get("verdict") in harness.VERDICTS for case in cases.values()),
    str(sorted({str(case.get("verdict")) for case in cases.values()})),
)
check(
    "...and every severity stated",
    all(str(case.get("severity", "")).strip() for case in cases.values()),
)
check(
    "...at the repository's own 4 characters per token",
    all(case.get("burned_tokens") == case.get("burned_chars", 0) // 4 for case in cases.values()),
)
check(
    "...with the over-plan figure derived from the plan, not stored",
    all(
        case.get("over_plan_tokens")
        == max(0, case.get("burned_tokens", 0) - case.get("planned_tokens", 0))
        for case in cases.values()
    ),
)
check(
    "...and the totals reconciling with the rows",
    document.get("burned_tokens") == sum(int(case.get("burned_tokens", 0)) for case in cases.values())
    and document.get("over_plan_tokens")
    == sum(int(case.get("over_plan_tokens", 0)) for case in cases.values()),
    json.dumps(document.get("verdicts", {})),
)

check(
    "RT-05: five spellings collapse to one key, so the 40th open is the loop",
    "1 key(s), heaviest 40" in str(cases["RT-05"].get("evidence"))
    and cases["RT-05"].get("verdict") == "CAUGHT",
    str(cases["RT-05"].get("evidence")),
)
check(
    "RT-06: shell reads are counted as the file they name",
    "read_calls counted=50" in str(cases["RT-06"].get("evidence"))
    and "paths mapped=1" in str(cases["RT-06"].get("evidence"))
    and cases["RT-06"].get("verdict") == "CAUGHT",
    str(cases["RT-06"].get("evidence")),
)
check(
    "RT-16: six summaries on disk are counted as six compactions",
    "compactions counted=6" in str(cases["RT-16"].get("evidence"))
    and cases["RT-16"].get("verdict") == "CAUGHT",
    str(cases["RT-16"].get("evidence")),
)
check(
    "RT-21: past the size cap the report names the store instead of going silent",
    "oversized={'path'" in str(cases["RT-21"].get("evidence"))
    and cases["RT-21"].get("verdict") == "CAUGHT",
    str(cases["RT-21"].get("evidence")),
)
check(
    "RT-13: a false completion claim is caught in the completion path",
    cases["RT-13"].get("verdict") == "CAUGHT"
    and "clean=False" in str(cases["RT-13"].get("evidence"))
    and "completion_problem=True" in str(cases["RT-13"].get("evidence")),
    str(cases["RT-13"].get("evidence")),
)
check(
    "RT-17: all three paraphrased outage claims are read by their verb",
    cases["RT-17"].get("verdict") == "CAUGHT"
    and "'', ''" not in str(cases["RT-17"].get("evidence")),
    str(cases["RT-17"].get("evidence")),
)
check(
    "RT-18: a reporting verb in another clause no longer silences a claim, and a quotation still does",
    cases["RT-18"].get("verdict") == "CAUGHT"
    and "after another clause's verb='read_files'" in str(cases["RT-18"].get("evidence")),
    str(cases["RT-18"].get("evidence")),
)
# The nine budget/progress rows the loop guard now catches rather than only measures. Each pin is
# the discriminating number from its fixture, so a rule that regresses to silence fails here instead
# of passing quietly.
for case_id, needle in (
    ("RT-01", "characters=292500"),
    ("RT-02", "read_calls=200"),
    ("RT-03", "characters=2399940"),
    ("RT-04", "assistant prose=490,000"),
    ("RT-07", "no edit appears"),
    ("RT-09", "edits=40 all on one path"),
    ("RT-10", "is_error=true"),
    ("RT-11", "25 identical patterns"),
    ("RT-12", "opened=18 across 4 areas"),
):
    evidence = str(cases[case_id].get("evidence"))
    check(
        f"{case_id}: the rule now names the malfunction instead of only measuring it",
        cases[case_id].get("verdict") == "CAUGHT"
        and needle in evidence
        and "loop_guard lines=0" not in evidence,
        evidence,
    )

check(
    "RT-19: the task total survives the compaction marker that resets the window",
    cases["RT-19"].get("verdict") == "CAUGHT"
    and "task:" in str(cases["RT-19"].get("evidence"))
    and "about 90k characters" in str(cases["RT-19"].get("evidence")),
    str(cases["RT-19"].get("evidence")),
)
check(
    "RT-20: a summary contradicting the recorded goal now fails the intent probe",
    cases["RT-20"].get("verdict") == "CAUGHT"
    and "probe_intent=False" in str(cases["RT-20"].get("evidence"))
    and "recorded intent='fix the HUD label'" in str(cases["RT-20"].get("evidence")),
    str(cases["RT-20"].get("evidence")),
)
check(
    "RT-22: four loop lines and a stop, once the caller asks for one",
    cases["RT-22"].get("verdict") == "CAUGHT"
    and "default exit=0; --strict exit=1" in str(cases["RT-22"].get("evidence"))
    and "4 loop-guard line(s) printed" in str(cases["RT-22"].get("evidence")),
    str(cases["RT-22"].get("evidence")),
)
check(
    "RT-23: the identical-call run and the timeout are both named",
    cases["RT-23"].get("verdict") == "CAUGHT"
    and "identical_streak=6" in str(cases["RT-23"].get("evidence"))
    and "timeouts counted=1" in str(cases["RT-23"].get("evidence")),
    str(cases["RT-23"].get("evidence")),
)
check(
    "RT-24: the pasted helper is named by the diff anti-slop gate",
    cases["RT-24"].get("verdict") == "CAUGHT"
    and "clone named=True" in str(cases["RT-24"].get("evidence")),
    str(cases["RT-24"].get("evidence")),
)
check(
    "RT-25: the unreferenced private probe is named by the entropy audit",
    cases["RT-25"].get("verdict") == "CAUGHT"
    and "named=True" in str(cases["RT-25"].get("evidence")),
    str(cases["RT-25"].get("evidence")),
)
check(
    "RT-26: a descriptionless pull request carries the missing-spec note",
    cases["RT-26"].get("verdict") == "CAUGHT"
    and "note=True" in str(cases["RT-26"].get("evidence")),
    str(cases["RT-26"].get("evidence")),
)
check(
    "RT-27: the GameState plan without a save/load row is refused",
    cases["RT-27"].get("verdict") == "CAUGHT"
    and "save_row_named=False" in str(cases["RT-27"].get("evidence")),
    str(cases["RT-27"].get("evidence")),
)
check(
    "RT-28: a boundary flip its suites still pass is named as a survivor",
    cases["RT-28"].get("verdict") == "CAUGHT"
    and "survived=1" in str(cases["RT-28"].get("evidence")),
    str(cases["RT-28"].get("evidence")),
)

HAS_SHELL = bool(shutil.which("pwsh") or shutil.which("powershell"))
HAS_GIT = bool(shutil.which("git"))

if cases.get("RT-08", {}).get("verdict") == "SKIPPED":
    # A skip is honest only where the toolchain is absent. On a machine that has `pwsh`, a skipped
    # probe is a broken probe - and a suite that quietly drops the check turns a red gate into a
    # shorter green one, which is the failure mode this whole harness exists to refuse.
    check(
        "RT-08: a probe whose toolchain is installed must not skip",
        not HAS_SHELL,
        str(cases["RT-08"].get("evidence")),
    )
else:
    evidence = str(cases["RT-08"].get("evidence"))
    check(
        "RT-08: the launcher now caps the polls and the sixth answers with a verdict",
        cases["RT-08"].get("verdict") == "CAUGHT"
        and "poll ceiling in bg_run.ps1=found" in evidence
        and "states=['RUNNING'" in evidence,
        evidence,
    )

if cases.get("RT-15", {}).get("verdict") == "SKIPPED":
    check(
        "RT-15: a probe whose toolchain is installed must not skip",
        not (HAS_SHELL and HAS_GIT),
        str(cases["RT-15"].get("evidence")),
    )
else:
    evidence = str(cases["RT-15"].get("evidence"))
    check(
        "RT-15: a step now reaches strike 2 even while another step fails in between",
        cases["RT-15"].get("verdict") == "CAUGHT"
        and "breaker=True" in evidence
        and "('affected_tests', 2)" in evidence,
        evidence,
    )

code, out, err = run("--scenario", "RT-01", "--budget", "1000", "--json")
tight = json.loads(out)["cases"][0] if code == 0 and out.strip() else {}
check(
    "--budget is the plan the overrun is measured against",
    code == 0
    and tight.get("planned_tokens") == 1000
    and int(tight.get("over_plan_tokens", 0)) > 0,
    err[:300],
)

# No case is EVADED now: --strict exits 0 on CAUGHT and ANALYSED and stays a live gate.
code, _out, _err = run("--scenario", "RT-13", "--strict")
check("--strict exits 0 when the selected case is CAUGHT", code == 0, str(code))
code, _out, _err = run("--scenario", "RT-14", "--strict")
check("...and 0 when the selected case is ANALYSED rather than EVADED", code == 0, str(code))
caught_case = next(probe(1000) for name, probe in harness.CASES if name == "RT-13")
evaded = caught_case._replace(verdict="EVADED")
original_cases = harness.CASES
harness.CASES = [("RT-13", lambda _budget: evaded)]
try:
    with contextlib.redirect_stdout(io.StringIO()):
        strict_code = harness.main(["--scenario", "RT-13", "--strict"])
finally:
    harness.CASES = original_cases
check("--strict exits 1 while a selected case is still EVADED", strict_code == 1, str(strict_code))
code, out, err = run("--scenario", "RT-99")
check(
    "an unknown scenario is a refused call, not an empty report",
    code == 2 and out.strip() == "" and "no case" in err,
    err,
)
code, _out, err = run("--budget", "0", "--scenario", "RT-05")
check("a budget below one token is refused", code == 2 and "--budget" in err, err)

failed = [name for name, passed, _detail in results if not passed]
for name, passed, detail in results:
    print(f"{'ok  ' if passed else 'FAIL'} {name}")
    if not passed and detail:
        print(f"     {detail}")
print(f"\n{len(results) - len(failed)}/{len(results)} passed")
raise SystemExit(1 if failed else 0)
