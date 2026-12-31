#!/usr/bin/env python3
"""Regression suite for Tools/wait_pr_checks.ps1 - the detached wait on a pull request's CI.

    python Tools/wait_pr_checks_test.py

Why this exists: the tool exists because a hand-typed `gh pr checks` loop stops a turn, and the
thing it replaced is still the failure to prevent - a poll that reads as an error while the pull
request is fine, and, worse, a read that calls something green that never ran. So each case drives
the real script through `pwsh -File` against a stand-in `gh` and pins one direction of that
promise: green is green, a failed *or cancelled* check is red, pending is neither, an answer that
cannot be read or a list that is empty is never a pass, the wait loops while it is pending, and a
timeout is a failure rather than an infinite wait.

The stand-in is a `.ps1` that answers one call per invocation, so no case needs a network, a
repository, or a real pull request. Where `pwsh` is genuinely absent the suite says so and exits 0.
"""

from __future__ import annotations

import itertools
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("wait_pr_checks.ps1")

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def tail(text: str, limit: int = 400) -> str:
    return text[-limit:]


def find_pwsh() -> str:
    for name in ("pwsh", "powershell"):
        found = shutil.which(name)
        if found:
            return found
    return ""


PWSH = find_pwsh()
if not PWSH:
    print("SKIPPED: no pwsh on PATH, so the CI wait wrapper cannot be run here.")
    print("The suite runs wherever PowerShell 7 does; CI installs it or skips this line.")
    raise SystemExit(0)

WORK = Path(tempfile.mkdtemp(prefix="wait-pr-checks-test-"))


def green(name: str, link: str = "https://example.invalid/job") -> str:
    return f'{{"name":"{name}","state":"SUCCESS","bucket":"pass","link":"{link}"}}'


def pending(name: str) -> str:
    return f'{{"name":"{name}","state":"IN_PROGRESS","bucket":"pending","link":"https://example.invalid/p"}}'


def fake_gh(directory: Path, answers: list[tuple[str, int]]) -> Path:
    """A stand-in `gh`: one answer per invocation, the last one repeating.

    A PowerShell script rather than a compiled binary keeps the suite building nothing on either
    platform - `& <path>` runs it from the tool under test, and a called script's `exit N` still
    lands in `$LASTEXITCODE`, which is exactly the contract `Invoke-CheckQuery` reads. It records
    the arguments it was handed, so a case can prove the machine-readable interface was asked for.
    """
    directory.mkdir(parents=True, exist_ok=True)
    entries = ",\n    ".join(
        "@{ text = '" + text.replace("'", "''") + "'; code = " + str(code) + " }" for text, code in answers
    )
    body = (
        "$dir = $PSScriptRoot\n"
        "Set-Content -LiteralPath (Join-Path $dir 'args.txt') -Value ($args -join ' ') -Encoding utf8\n"
        "$countPath = Join-Path $dir 'calls.txt'\n"
        "$n = 0\n"
        "if (Test-Path -LiteralPath $countPath) { $n = [int]((Get-Content -LiteralPath $countPath -Raw).Trim()) }\n"
        "$n++\n"
        "Set-Content -LiteralPath $countPath -Value ([string]$n) -Encoding utf8\n"
        "$answers = @(\n    " + entries + "\n)\n"
        "$pick = $answers[[Math]::Min($n - 1, $answers.Count - 1)]\n"
        "Write-Output $pick.text\n"
        "exit $pick.code\n"
    )
    path = directory / "fake_gh.ps1"
    path.write_text(body, encoding="utf-8")
    return path


def run(*arguments: str) -> tuple[int, str]:
    completed = subprocess.run(
        [PWSH, "-NoProfile", "-NonInteractive", "-File", str(SCRIPT), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return completed.returncode, (completed.stdout + completed.stderr).replace("\r\n", "\n")


case_counter = itertools.count(1)


def fixture(answers: list[tuple[str, int]]) -> Path:
    """A fresh stand-in per case, so a counter never carries over from the previous one."""
    return fake_gh(WORK / f"case{next(case_counter)}", answers)


# ------------------------------------------------------------------- green is the only green
gh = fixture([("[" + green("Scripts and tests") + "," + green("validate") + "]", 0)])
code, out = run("-Pr", "7", "-Once", "-GhPath", str(gh))
check("a green set exits 0 and says how many were green",
      code == 0 and "PASSED: PR #7 - 2/2 checks green" in out, tail(out))
check("...naming each check it counted",
      "ok       Scripts and tests" in out and "ok       validate" in out, tail(out))
check("...having asked gh for the machine-readable answer",
      "--json" in (gh.parent / "args.txt").read_text(encoding="utf-8"), tail(out))

# A skipped optional check gates nothing, so it must not hold the branch - the same rule GitHub's
# own required-checks use.
gh = fixture([('[{"name":"docs","state":"SKIPPED","bucket":"skipping","link":"https://example.invalid/s"},'
               + green("validate") + "]", 0)])
code, out = run("-Pr", "7", "-Once", "-GhPath", str(gh))
check("a skipped check does not hold a branch that is otherwise green",
      code == 0 and "2/2 checks green" in out, tail(out))

# ------------------------------------------------------------------- red, from both buckets
gh = fixture([("["
               '{"name":"Scripts and tests","state":"FAILURE","bucket":"fail","link":"https://example.invalid/red"},'
               + green("validate") + "]", 1)])
code, out = run("-Pr", "7", "-Once", "-GhPath", str(gh))
check("a failing check exits 1", code == 1, str(code))
check("...and names the check with the link that explains it",
      "FAILED: PR #7 - 1 check(s) not green" in out
      and "Scripts and tests  https://example.invalid/red" in out, tail(out))
check("...without listing the green ones as if they carried the verdict",
      "ok       validate" not in out, tail(out))

gh = fixture([("["
               '{"name":"validate","state":"CANCELLED","bucket":"cancel","link":"https://example.invalid/cancel"},'
               + green("Scripts and tests") + "]", 1)])
code, out = run("-Pr", "7", "-Once", "-GhPath", str(gh))
check("a cancelled check is red: a job that never finished proves nothing",
      code == 1 and "CANCELLED" in out, tail(out))

# --------------------------------------------------------------- pending is neither, and waits
gh = fixture([("[" + pending("Scripts and tests") + "]", 8)])
code, out = run("-Pr", "7", "-Once", "-GhPath", str(gh))
check("-Once answers pending with exit 3, the state a caller reads as 'come back later'",
      code == 3, str(code))
check("...and says which checks are still running",
      "PENDING: PR #7 - 1 check(s) running" in out, tail(out))
check("...never reporting that as green", "PASSED" not in out, tail(out))

# A pull request whose workflow has not registered a job yet answers `[]`. Reading that as green
# is the false certificate this tool exists to refuse.
gh = fixture([("[]", 0)])
code, out = run("-Pr", "7", "-Once", "-GhPath", str(gh))
check("no checks reported yet is pending, not green",
      code == 3 and "no checks reported yet, so nothing has passed" in out, tail(out))

# ----------------------------------------------------------- an answer it cannot read is exit 2
gh = fixture([("GraphQL: Could not resolve to a PullRequest with the number of 7.", 1)])
code, out = run("-Pr", "7", "-Once", "-GhPath", str(gh))
check("an answer that is not JSON exits 2 rather than claiming a verdict", code == 2, str(code))
check("...quoting the message that explains it",
      "not a pass" in out and "Could not resolve to a PullRequest" in out, tail(out))

# ------------------------------------------------------------------------ the wait, not one pass
gh = fixture([("[" + pending("Scripts and tests") + "]", 8),
              ("[" + pending("Scripts and tests") + "]", 8),
              ("[" + green("Scripts and tests") + "]", 0)])
code, out = run("-Pr", "7", "-AllowWait", "-Interval", "1", "-GhPath", str(gh))
calls = int((gh.parent / "calls.txt").read_text(encoding="utf-8").strip())
check("the -AllowWait wait polls until the checks finish instead of classifying once",
      code == 0 and calls == 3, f"{code} {calls}")
check("...and reports the number of polls beside the verdict", "3 poll(s)" in out, tail(out))

gh = fixture([("[" + pending("Scripts and tests") + "]", 8)])
code, out = run("-Pr", "7", "-AllowWait", "-Interval", "1", "-TimeoutSeconds", "1", "-GhPath", str(gh))
check("a wait that times out exits 1: a stuck runner is a failure, not an infinite wait",
      code == 1, str(code))
check("...saying it timed out rather than that the checks failed", "timeout 1s" in out, tail(out))

# WHY: a bare wait held a turn for hours; auto-merge lands the PR, so the wait is refused.
gh = fixture([("[" + pending("Scripts and tests") + "]", 8)])
code, out = run("-Pr", "7", "-GhPath", str(gh))
check("a blocking wait without -AllowWait is refused with exit 2",
      code == 2 and "-AllowWait" in out, tail(out))
check("...naming the auto-merge that ends the turn instead",
      "gh pr merge 7 --auto --merge" in out, tail(out))
check("...and never asking gh a single time", not (gh.parent / "calls.txt").exists(), tail(out))

gh = fixture([("[" + green("validate") + "]", 0)])
_, out = run("-Pr", "7", "-Once", "-GhPath", str(gh))
check("-Once is not refused: it reads the verdict and returns",
      "PASSED: PR #7" in out and "-AllowWait" not in out, tail(out))

# --------------------------------------------------- the verdict survives a detached job's log
# Tools/bg_run.ps1 surfaces only lines starting PASS/FAIL/SKIP/VERIFIED/OK, so a verdict line that
# does not match would leave a detached wait reporting nothing but its exit code.
verdict_scan = re.compile(r"^\s*(PASS|FAIL|SKIP|VERIFIED|OK\b)")
for label, answers in (
    ("green", [("[" + green("validate") + "]", 0)]),
    ("red", [('[{"name":"validate","state":"FAILURE","bucket":"fail","link":"x"}]', 1)]),
):
    gh = fixture(answers)
    _, out = run("-Pr", "7", "-Once", "-GhPath", str(gh))
    first = [line for line in out.splitlines() if line.strip()][0]
    check(f"the {label} verdict line is one Tools/bg_run.ps1 surfaces",
          verdict_scan.match(first) is not None, first)

# ------------------------------------------------------------------------- the usage contract
code, out = run()
check("no pull request is a usage error, not a silent pass",
      code == 2 and "no pull request given" in out, tail(out))
code, out = run("-Pr", "7", "-Once", "-GhPath", str(WORK / "no-such-gh.ps1"))
check("a gh that is not there is refused rather than reported as a pass",
      code == 2 and "no gh on PATH" in out, tail(out))

shutil.rmtree(WORK, ignore_errors=True)

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
sys.exit(1 if failures else 0)


