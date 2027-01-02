#!/usr/bin/env python3
"""Regression suite for Tools/pwsh_lint.py - the gate that keeps host detection off `$env:OS`.

    python Tools/pwsh_lint_test.py

Why this exists: the gate is green across the whole repository, which is exactly the state in which
a gate can quietly stop gating. Both failure directions matter, and they fail in opposite ways. Too
eager reddens the one thing that has to keep working - writing `$env:OS` from the runtime so a child
tool inherits the true host - and the natural fix for a red gate is to delete the write. Too lax
leaves the read a harness can misdirect, which is invisible here: the value is right on Linux and
right in CI, so the sweep that hangs is the only thing that notices.

The interesting cases are the ones that look like a read and are not (a comment, a single-quoted
message, a `<# ... #>` block) and the ones that look like something else and are (a double-quoted
interpolation, the .NET getter, the `Env:` provider), so each is pinned against a scratch tree this
suite writes, then the repository itself is judged the same way.

The same gate parses every script with PowerShell's own AST parser, so a syntax error in a script
that never reads `$env:OS` is pinned too - a broken branch nobody executes must still fail here.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import shutil
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("pwsh_lint.py")
REPO_ROOT = MODULE.resolve().parent.parent
WORK = Path(tempfile.mkdtemp(prefix="pwsh-lint-test-"))

spec = importlib.util.spec_from_file_location("pwsh_lint", MODULE)
pwsh_lint = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pwsh_lint)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def clear() -> None:
    if not WORK.is_dir():
        WORK.mkdir(parents=True, exist_ok=True)
        return
    for child in WORK.iterdir():
        if child.is_dir():
            shutil.rmtree(child)
        else:
            child.unlink()


def scene(scripts: dict) -> None:
    """Lays out one whole tree, so every run is judged end to end."""
    clear()
    for rel, text in scripts.items():
        path = WORK / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")


def run() -> tuple[int, str]:
    buffer = io.StringIO()
    with contextlib.redirect_stdout(buffer):
        code = pwsh_lint.lint(WORK)
    return code, buffer.getvalue()


def non_blank(text: str) -> str:
    for line in text.splitlines():
        if line.strip():
            return line.strip()
    return ""


# ------------------------------------------------------------------------ units
# The write is how preflight and the launcher hand a child the true host, so an eager rule that
# cannot tell it from a read would make the obvious fix for a red gate the wrong one.
check(
    "the assignment form is not a read",
    not pwsh_lint.ENV_OS_READ.search("if ($onWindows) { $env:OS = 'Windows_NT' }"),
)
check(
    "a comparison against Windows_NT is a read",
    bool(pwsh_lint.ENV_OS_READ.search("if ($env:OS -eq 'Windows_NT') { $pwsh = 'a' }")),
)
check(
    "a case-mangled `$Env:OS` is the same variable",
    bool(pwsh_lint.ENV_OS_READ.search("if ($Env:OS) { $unix = $true }")),
)
check(
    "a trailing comment is stripped before the rule looks",
    "$env:OS" not in pwsh_lint._code_only("$pwsh = 'a'  # never asks $env:OS here"),
)
check(
    "a single-quoted message is prose, not a read",
    "$env:OS" not in pwsh_lint._code_only("Write-Output 'the harness exported $env:OS'"),
)
check(
    "a double-quoted string interpolates, so it is a read",
    "$env:OS" in pwsh_lint._code_only('Write-Output "host is $env:OS"'),
)


# --------------------------------------------------------------- end to end, reads
scene({"Tools/leaky.ps1": "$ErrorActionPreference = 'Stop'\n$unix = $env:OS -eq 'Linux'\n"})
code, output = run()
check(
    "a launcher that branches on $env:OS is refused, at its own line",
    code == 1 and "Tools/leaky.ps1:2" in output,
    output,
)
check(
    "...and the fix names the runtime answer, not another environment variable",
    "FIX" in output and "$IsWindows" in output and "PSEdition" in output,
    output,
)

scene({"Tools/net.ps1": "$os = [Environment]::GetEnvironmentVariable('OS', 'Process')\n"})
code, output = run()
check("the .NET getter for `OS` is the same read", code == 1, output)

scene({"Tools/prov.ps1": "$os = (Get-Item Env:OS).Value\n"})
code, output = run()
check("the `Env:` provider read is the same read", code == 1, output)

scene({"Tools/interp.ps1": 'Write-Output "os=$env:OS"\n'})
code, output = run()
check("a double-quoted interpolation is caught, because it resolves", code == 1, output)

scene({"Tools/multi.ps1": "$a = $env:OS -eq 'Linux'\n$b = $env:OS -eq 'Windows_NT'\n"})
code, output = run()
check("every read is reported, not just the first", output.count("ERROR") == 2, output)


# SYNTAX: a broken script that never reads $env:OS must still fail the gate.
if pwsh_lint.find_shell():
    scene({"Tools/broken.ps1": "$ok = 1\nif ($true) {\n  Write-Output 'unclosed'\n"})
    code, output = run()
    check(
        "a script that does not parse is refused even when it never reads $env:OS",
        code == 1 and "Tools/broken.ps1:2" in output and "syntax error" in output,
        output,
    )

    scene({"Tools/broken.ps1": "Write-Output 'unterminated\n"})
    code, output = run()
    check(
        "an unterminated string is refused at its own line",
        code == 1 and "Tools/broken.ps1:1" in output and "syntax error" in output,
        output,
    )

real_find_shell = pwsh_lint.find_shell


def no_shell() -> str:
    return ""


pwsh_lint.find_shell = no_shell
scene({"Tools/good.ps1": "$ok = 1\n"})
code, output = run()
pwsh_lint.find_shell = real_find_shell
check(
    "the syntax parse announces its skip where no shell is on PATH",
    code == 0 and "syntax parse skipped" in output,
    output,
)

real_run = pwsh_lint.subprocess.run


class _FailedRun:
    returncode = 2
    stdout = ""
    stderr = "parser failed"


def fake_run(*args, **kwargs) -> _FailedRun:
    return _FailedRun()


def stub_shell() -> str:
    return "pwsh"


pwsh_lint.find_shell = stub_shell
pwsh_lint.subprocess.run = fake_run
scene({"Tools/good.ps1": "$ok = 1\n"})
code, output = run()
pwsh_lint.subprocess.run = real_run
pwsh_lint.find_shell = real_find_shell
check(
    "a parser run that exits non-zero with no findings fails closed",
    code == 1 and "failed to run" in output,
    output,
)

legacy_powershell = shutil.which("powershell")
if legacy_powershell:
    def legacy_shell() -> str:
        return legacy_powershell or ""

    pwsh_lint.find_shell = legacy_shell
    scene({
        "Tools/good.ps1": "$ok = 1\n",
        "Tools/also-good.ps1": "$ok = 2\n",
        "Tools/broken.ps1": "$ok = 1\nif ($true) {\n",
    })
    code, output = run()
    pwsh_lint.find_shell = real_find_shell
    check(
        "a multi-file tree parses under Windows PowerShell 5.1, reporting only the broken script",
        code == 1
        and output.count("ERROR") == 1
        and "Tools/broken.ps1:" in output
        and "unexpected output" not in output,
        output,
    )


# ------------------------------------------------------------ end to end, not reads
GOOD = (
    "$ErrorActionPreference = 'Stop'\n"
    "# The host comes from the runtime: a harness can export OS=Linux on a Windows host.\n"
    "$onWindows = ($PSVersionTable.PSEdition -eq 'Desktop') -or [bool]$IsWindows\n"
    "if ($onWindows) { $env:OS = 'Windows_NT' }\n"
    "Write-Output 'never reads $env:OS'\n"
)
scene({"Tools/good.ps1": GOOD})
code, output = run()
check("the runtime answer plus the normalising write passes", code == 0, output)

scene({"Tools/blocked.ps1":
       "<#\nThe old code was:\n  if ($env:OS -eq 'Windows_NT') { }\n#>\n$ok = 1\n"})
code, output = run()
check("a `<# ... #>` block that quotes the old code is a comment", code == 0, output)

scene({"Tools/trailing.ps1": "$pwsh = (Get-Process -Id $PID).Path  # not $env:OS\n"})
code, output = run()
check("a trailing comment is not a read", code == 0, output)

scene({"Tools/Card.psm1": "function Get-Path { return '/dev/null' }\n"})
code, output = run()
check("a module file is judged too", code == 0 and "1 script(s) checked" in output, output)

scene({".venv/Scripts/activate.ps1": "$unix = $env:OS -eq 'Linux'\n", "Tools/good.ps1": GOOD})
code, output = run()
check("a virtualenv's activate.ps1 is not first-party",
      code == 0 and "1 script(s) checked" in output, output)

scene({"Trash/old.ps1": "$unix = $env:OS -eq 'Linux'\n", "Tools/good.ps1": GOOD})
code, output = run()
check("Trash/ is scratch space, not the tree", code == 0, output)


# ------------------------------------------------------------- end to end, empty
clear()
code, output = run()
check(
    "a tree with no PowerShell script fails instead of reporting a green zero",
    code == 1 and "never judged" in output,
    output,
)


# -------------------------------------------------------- the repository itself
clear()
shutil.rmtree(WORK, ignore_errors=True)
checked = len(list(pwsh_lint._iter_scripts(REPO_ROOT)))
check("the walker finds the repository's PowerShell", checked >= 10, f"{checked} script(s)")
check(
    "this repository passes its own gate",
    pwsh_lint.lint(REPO_ROOT) == 0,
    "run `python Tools/pwsh_lint.py` for the detail",
)
check(
    "every repository script parses in PowerShell's AST parser",
    pwsh_lint.find_shell() == ""
    or not pwsh_lint._syntax_errors(REPO_ROOT, list(pwsh_lint._iter_scripts(REPO_ROOT))),
    "run `python Tools/pwsh_lint.py` for the detail",
)


# -------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {non_blank(detail)}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
