#!/usr/bin/env python3
"""Regression suite for the toolchain half of Tools/preflight.ps1 - `-Toolchain`.

    python Tools/preflight_test.py

Why this exists: the sweep reports a gate SKIPPED when a tool it needs is not on `PATH`, and on a
machine where the tool is installed that reads as a broken gate. The cause is not the tool but the
launcher: Cline's shell, the Kanban board and a GUI-started MCP server each hand their children a
stripped `PATH`, so node, deno, psql, gitleaks and actionlint installed after that launcher started
were invisible to every gate - three FAILs and three SKIPs over a host that runs all six. The fix is
the two persisted `PATH` keys appended *after* the inherited entries, and `-Toolchain` is the one
call that shows the result without running a gate.

The two directions are pinned here: a stripped `PATH` still finds the tools the machine persisted,
and an explicit caller `PATH` still wins over them - the second is what keeps the fallback from
quietly overriding a caller who pinned a different toolchain.
"""

from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("preflight.ps1")
LINE = re.compile(r"^(\w+)\s+(\S.*)$")
TOOLS = ("git", "python", "pwsh", "godot", "node", "deno", "psql", "actionlint", "gitleaks", "ruff")
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def find_pwsh() -> str:
    for name in ("pwsh", "powershell"):
        found = shutil.which(name)
        if found:
            return found
    return ""


def toolchain(path: str) -> tuple[int, dict[str, str], str]:
    """`(exit code, {tool: resolved}, raw)` for one `-Toolchain` run with a chosen `PATH`."""
    environment = {key: value for key, value in os.environ.items() if key.upper() != "PATH"}
    environment["PATH"] = path
    completed = subprocess.run(
        [PWSH, "-NoProfile", "-NonInteractive", "-File", str(SCRIPT), "-Toolchain"],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
        env=environment,
    )
    raw = (completed.stdout + completed.stderr).replace("\r\n", "\n")
    parsed: dict[str, str] = {}
    for line in raw.splitlines():
        match = LINE.match(line.strip())
        if match:
            parsed[match.group(1)] = match.group(2).strip()
    return completed.returncode, parsed, raw


PWSH = find_pwsh()
if not PWSH:
    print("SKIPPED: no pwsh on PATH, so the sweep cannot be asked here.")
    raise SystemExit(0)

WORK = Path(tempfile.mkdtemp(prefix="preflight-test-"))
SYSTEM32 = str(Path(os.environ.get("SystemRoot", r"C:\Windows")) / "System32")

# ------------------------------------------------- an explicit PATH still wins
# A `node.cmd` shim first on `PATH`: the sweep must run that one, because a caller who pinned a
# toolchain means it. Reading the registry's `C:\Program Files\nodejs\` instead would be the
# fallback overriding a decision.
shim = WORK / "shim"
shim.mkdir(parents=True, exist_ok=True)
(shim / "node.cmd").write_text("@echo off\r\nexit /b 0\r\n", encoding="utf-8")
code, found, raw = toolchain(os.pathsep.join([str(shim), SYSTEM32]))
check("an explicit PATH entry wins over the persisted toolchain",
      "shim" in found.get("node", "") and "nodejs" not in found.get("node", ""),
      f"node -> {found.get('node', '')}\n{raw[-300:]}")
check("...and the report is one line per tool, not a gate run",
      all(tool in found for tool in TOOLS) and "Godot:" not in raw,
      f"{sorted(found)}\n{raw[-300:]}")
check("...exiting on the tools every gate needs, not on a gated optional one",
      code in (0, 1), f"exit {code}\n{raw[-300:]}")
check("...naming a path that exists, never an invented one",
      all(value == "MISSING" or Path(value).exists() for value in found.values()),
      str(found))

# --------------------------------------- a stripped PATH still finds the machine's tools
# What Cline's shell hands a child: no tool directories at all. On Windows the persisted keys are
# the whole point of the fallback, so git (needed by the ledger, the review and the linter gate)
# must resolve anyway. Off Windows there is no registry to read and `PATH` is the caller's list, so
# the case is Windows-only rather than pinned to a success the fallback never promised.
if sys.platform == "win32":
    code, found, raw = toolchain(SYSTEM32)
    check("a stripped PATH still resolves the tools the machine persisted",
          found.get("git", "MISSING") != "MISSING", f"git -> {found.get('git', '')}\n{raw[-300:]}")
    check("...so the sweep no longer calls an installed node missing",
          found.get("node", "MISSING") != "MISSING", f"node -> {found.get('node', '')}")

# PGCTL: piped `pg_ctl start` hangs - the daemon keeps the pipe - so the gate waits on its process.
source = SCRIPT.read_text(encoding="utf-8")
check("the cluster start waits on pg_ctl's process, not its pipe",
      not re.search(r"&\s*\$pgCtl\.Source", source),
      "call Invoke-ClusterControl: a piped pg_ctl waits for a close the daemon never sends")
check("...and the start and the stop each carry the clock that bounds them",
      source.count("Invoke-ClusterControl -FilePath $pgCtl.Source") == 2
      and "WaitForExit($ClockMs)" in source,
      "expected one bounded start and one bounded stop through the helper")

# LAUNCH: Start-Process -NoNewWindow leaves a Godot gate unable to spawn its own child process.
non_comment = "\n".join(
    line for line in source.splitlines() if not line.lstrip().startswith("#"))
check("gates launch through ProcessStartInfo, never Start-Process -NoNewWindow",
      "start-process" not in non_comment.lower(),
      "`-ReviewOnly` fails on a Godot gate that shells out: use ProcessStartInfo")
check("only the capturing path hides the child's console, so a live run still streams",
      "$psi.CreateNoWindow = [bool]$Summary" in non_comment,
      "a hidden console keeps a gate's diagnostics off the caller's terminal")
check("gates start where the caller is, not where the PowerShell process started",
      "$psi.WorkingDirectory = (Get-Location).ProviderPath" in non_comment,
      "ProcessStartInfo ignores Set-Location, so a relative gate path would resolve elsewhere")

# BEHAVIOUR: Invoke-Gate is lifted out of the script and driven against a probe gate, exit 3.
gate_function = source[source.index("function Invoke-Gate {"):source.index("function Invoke-GateParallel")]
PYTHON = sys.executable
PROBE_GATE = WORK / "gate-probe.py"
PROBE_GATE.write_text(
    "import subprocess, sys\n"
    "print('MARKER-OUT')\n"
    "print('MARKER-ERR', file=sys.stderr)\n"
    "child = subprocess.run([sys.executable, '-c', \"print('CHILD-MARKER')\"],\n"
    "                       capture_output=True, text=True)\n"
    "print(child.stdout.strip())\n"
    "raise SystemExit(int(sys.argv[1]))\n",
    encoding="utf-8",
)


def probe(summary: bool, exit_code: int) -> str:
    harness = WORK / f"invoke-gate-{'summary' if summary else 'live'}-{exit_code}.ps1"
    harness.write_text(
        "param([switch]$Summary)\n"
        "$ErrorActionPreference = 'Continue'\n"
        "$script:failed = @()\n"
        "function Write-FailureExcerpt { param([string]$Name, [object[]]$Blocks)\n"
        "    foreach ($block in $Blocks) { Write-Output $block } }\n"
        "function Add-GateResult { param([string]$Name, [string]$Status, [string]$Detail = '', "
        "[int]$DurationMs = 0) }\n"
        f"{gate_function}\n"
        f"Invoke-Gate -Name 'probe' -FilePath '{PYTHON}' "
        f"-Arguments @('{PROBE_GATE}', '{exit_code}')\n",
        encoding="utf-8",
    )
    arguments = [PWSH, "-NoProfile", "-NonInteractive", "-File", str(harness)]
    if summary:
        arguments.append("-Summary")
    done = subprocess.run(arguments, capture_output=True, text=True, check=False,
                          encoding="utf-8", errors="replace")
    return done.stdout + done.stderr


live_pass = probe(False, 0)
summary_pass = probe(True, 0)
live_fail = probe(False, 3)
summary_fail = probe(True, 3)
check("a passing gate streams live, and the child it spawns reaches the caller with it",
      all(marker in live_pass for marker in ("MARKER-OUT", "MARKER-ERR", "CHILD-MARKER"))
      and "PASSED: probe" in live_pass,
      live_pass[-400:])
check("...while a -Summary run captures a passing gate's chatter instead of printing it",
      "PASSED: probe" in summary_pass and "MARKER-OUT" not in summary_pass,
      summary_pass[-400:])
check("a failing gate's own output reaches a live run's caller",
      "MARKER-OUT" in live_fail and "FAILED (exit 3)" in live_fail,
      live_fail[-400:])
check("...and a -Summary run replays it in the failure excerpt",
      "MARKER-OUT" in summary_fail and "FAILED (exit 3)" in summary_fail,
      summary_fail[-400:])

CONSOLE_GATE = WORK / "gate-console.py"
CONSOLE_GATE.write_text(
    "import ctypes, sys\n"
    "console = ctypes.windll.kernel32.GetConsoleWindow()\n"
    "open(sys.argv[1], 'w').write('console' if console else 'detached')\n",
    encoding="utf-8",
)


def console_probe(gate_source: str) -> str:
    """Whether a live gate's child gets a console, when the harness runs in one of its own."""
    harness = WORK / "invoke-gate-console.ps1"
    result = WORK / "console-result.txt"
    if result.exists():
        result.unlink()
    harness.write_text(
        "param([switch]$Summary)\n"
        "$ErrorActionPreference = 'Continue'\n"
        "$script:failed = @()\n"
        "function Write-FailureExcerpt { param([string]$Name, [object[]]$Blocks) }\n"
        "function Add-GateResult { param([string]$Name, [string]$Status, [string]$Detail = '', "
        "[int]$DurationMs = 0) }\n"
        f"{gate_source}\n"
        f"Invoke-Gate -Name 'console' -FilePath '{PYTHON}' "
        f"-Arguments @('{CONSOLE_GATE}', '{result}')\n",
        encoding="utf-8",
    )
    subprocess.run(
        [PWSH, "-NoProfile", "-NonInteractive", "-File", str(harness)],
        creationflags=getattr(subprocess, "CREATE_NEW_CONSOLE", 0),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return result.read_text(encoding="utf-8") if result.exists() else "<no result>"


if sys.platform == "win32":
    console_live = console_probe(gate_function)
    console_hidden = console_probe(gate_function.replace(
        "$psi.CreateNoWindow = [bool]$Summary", "$psi.CreateNoWindow = $true"))
    check("a live gate's child shares the caller's console, so its output is on screen",
          console_live == "console",
          f"the console probe finished with {console_live!r}")
    check("...and this probe catches the CreateNoWindow live gate that hides that output",
          console_hidden == "detached",
          f"the mutated gate finished with {console_hidden!r}")

# SYNC: the same table lives in preflight.ps1; a key added to one copy alone is silent in both.
def domain_patterns(path: Path) -> dict[str, str]:
    text = path.read_text(encoding="utf-8")
    start = text.index("DOMAIN_PATTERNS = [ordered]@{")
    block = text[start:text.index("}", start)]
    return dict(re.findall(r"^\s*(\w+)\s*=\s*'([^']*)'", block, re.M))

sweep_patterns = domain_patterns(SCRIPT)
stop_patterns = domain_patterns(SCRIPT.with_name("verify_done.ps1"))
check("preflight.ps1 and verify_done.ps1 declare the same -Scoped domains",
      sweep_patterns == stop_patterns and bool(sweep_patterns),
      f"preflight={sweep_patterns}\nverify_done={stop_patterns}")

failed = [name for name, passed, _detail in results if not passed]
for name, passed, detail in results:
    print(f"{'ok  ' if passed else 'FAIL'} {name}")
    if not passed and detail:
        print(f"     {detail}")
print(f"\n{len(results) - len(failed)}/{len(results)} passed")
raise SystemExit(1 if failed else 0)
