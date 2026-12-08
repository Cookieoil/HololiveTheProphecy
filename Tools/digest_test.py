#!/usr/bin/env python3
"""Regression suite for Tools/digest.ps1 - the generic output filter.

    python Tools/digest_test.py

Why this exists: the whole point of the wrapper is that it never invents a verdict and never
loses the evidence, so the cases pin exactly those two promises - the honest exit code, the
failure-shaped excerpt, and the named full log that keeps the rest one read away. A filter
that quietly swallows a failing command's only clue would be worse than no filter at all.

Each case runs the real script through `pwsh -File` and reads its stdout, so what is pinned
is the tool's behaviour rather than a Python copy of its rules. Where `pwsh` is genuinely
absent the suite says so and exits 0: a skip on a machine that cannot run the script is
honest, and silence is not.
"""

from __future__ import annotations

import re
import shutil
import subprocess
from pathlib import Path

SCRIPT = Path(__file__).with_name("digest.ps1")
LOG_MARKER = "Full log: "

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
    print("SKIPPED: no pwsh on PATH, so the digest wrapper cannot be run here.")
    print("The suite runs wherever PowerShell 7 does; CI installs it or skips this line.")
    raise SystemExit(0)


def run(*arguments: str) -> tuple[int, str]:
    completed = subprocess.run(
        [PWSH, "-NoProfile", "-NonInteractive", "-File", str(SCRIPT), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    text = (completed.stdout + completed.stderr).replace("\r\n", "\n")
    return completed.returncode, text


def logged_path(output: str) -> Path | None:
    """The log the script named on its last line, so the suite reads what a session would."""
    for line in reversed(output.splitlines()):
        if LOG_MARKER in line:
            return Path(line.split(LOG_MARKER, 1)[1].strip())
    return None


# --------------------------------------------------------------- a quiet, successful command
# 200 lines is exactly the shape that rots a context window, and none of them is a verdict.
code, out = run("--", PWSH, "-NoProfile", "-Command", "1..200 | ForEach-Object { 'line ' + $_ }")
check("a long success prints one OK line instead of the output",
      "OK: 200 line(s) of output, none matching the keep pattern." in out, tail(out))
check("...keeping every one of those lines out of the excerpt", "line 37" not in out, tail(out))
check("...and still exiting 0", code == 0, str(code))
log = logged_path(out)
check("...while naming the full log",
      log is not None and log.is_file(), tail(out))
check("...which holds the lines the excerpt dropped",
      log is not None and log.is_file() and "line 37" in log.read_text(encoding="utf-8"),
      str(log))

# ------------------------------------------------------------ the failure excerpt and the exit
code, out = run("--", PWSH, "-NoProfile", "-Command",
                "Write-Output 'starting'; Write-Output 'FATAL: disk gone'; exit 3")
check("a failing command keeps its own exit code", code == 3, str(code))
check("...and prints the line that explains it", "FATAL: disk gone" in out, tail(out))
check("...without the chatter above it", "starting" not in out, tail(out))

code, out = run("--", PWSH, "-NoProfile", "-Command",
                "Write-Output 'one'; Write-Output 'two'; exit 1")
check("a silent failure still shows its tail instead of an empty pass",
      code == 1 and "two" in out, tail(out))

# ------------------------------------------------------------------- the keep pattern is ours
code, out = run("-Keep", "keepme", "--", PWSH, "-NoProfile", "-Command",
                "Write-Output 'drop me'; Write-Output 'keepme: 1'")
check("-Keep replaces the default pattern rather than adding to it",
      code == 0 and "keepme: 1" in out and "drop me" not in out, tail(out))

code, out = run("-Keep", "keepme", "-Max", "2", "--", PWSH, "-NoProfile", "-Command",
                "1..6 | ForEach-Object { 'keepme ' + $_ }")
check("-Max caps the excerpt and says how many lines it held back",
      "keepme 1" in out and "keepme 3" not in out and "4 more matching line(s)" in out, tail(out))

# ------------------------------------------------------------------------- the usage contract
code, out = run()
check("no command is a usage error, not an empty pass", code == 2 and "no command given" in out,
      tail(out))
code, out = run("-Max")
check("an option with no value is refused before anything runs",
      code == 2 and "requires a value" in out, tail(out))
code, out = run("--", "definitely-not-a-real-binary-xyz")
check("an unknown command is refused rather than reported as a pass",
      code == 2 and "command not found" in out, tail(out))

# Nothing above may have leaked an excerpt without naming the log it came from.
code, out = run("--", PWSH, "-NoProfile", "-Command", "Write-Output 'nothing wrong here'")
last = [line for line in out.splitlines() if line.strip()][-1]
check("the verdict line names the exit code, the size and the log, in that order",
      re.match(r"^exit 0 \| 1 line\(s\) \| Full log: .+cmd-\d{8}-\d{6}-\d{3}\.log$", last)
      is not None, last)


# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
