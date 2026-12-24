#!/usr/bin/env python3
"""PowerShell tooling gate: the host is asked of the runtime, never of `$env:OS`.

`Tools/bg_run.ps1` used to decide "am I on Windows?" with `$env:OS -eq 'Windows_NT'` at six call
sites. A shell that exports `OS=Linux` - an agent harness does it by accident, and the probe written
to reproduce this bug did it on purpose - then took the Unix branch *on Windows*, where
`-RedirectStandard*` forces `UseShellExecute = $false` with `bInheritHandles = TRUE`: the runner
inherited the caller's stdout pipe and a 5 s job held `preflight.ps1 -Summary` for 6.2 s instead of
handing back a job id in 0.4 s.

Nothing else in this repository reads the variable, and this gate is what keeps it that way. The
failure is also invisible wherever the line is reviewed: the value is correct on Linux, correct in
CI, and wrong only on the machine a parent process leaked it onto - so a careful reading and a green
sweep both pass over the one line that hangs the sweep.

`$IsWindows` is the answer the runtime gives (`$PSVersionTable.PSEdition -eq 'Desktop'` covers
Windows PowerShell 5.1, which has no `$IsWindows`). Writing the variable is not a violation, and is
the other half of the fix: `Tools/preflight.ps1` and `Tools/bg_run.ps1` set it from the runtime so
the children they launch - python, ruff, godot, a job's own command - inherit the true host instead
of what the shell was handed.

Usage:
    python Tools/pwsh_lint.py            # repo root inferred from this file
    python Tools/pwsh_lint.py --root .   # explicit root

Exit codes: 0 clean, 1 at least one violation.
"""

from __future__ import annotations

import argparse
import pathlib
import re
import sys

# Package managers and scratch space are never first-party, and the one PowerShell file a naive walk
# finds most often is a virtualenv's `Scripts/activate.ps1`. Every dot-directory is skipped too.
EXCLUDED_PARTS = {"addons", "Trash", "bin", "reports", "node_modules", "__pycache__", "Playground"}

## A read of the inherited value: `$env:OS` judged only when it is not the left side of an
## assignment, because writing it from the runtime is exactly what preflight and the launcher do.
ENV_OS_READ = re.compile(r"(?i)\$env:OS\b(?!\s*=)")
## The same read through the .NET API, which no `$env:` search would catch.
DOTNET_OS_READ = re.compile(r"""(?i)\[Environment\]::GetEnvironmentVariable\(\s*['"]OS['"]""")
## And through the provider cmdlets, where `Env:` is a drive rather than a variable.
PROVIDER_OS_READ = re.compile(r"(?i)\b(?:Get-Item|Get-ChildItem|Get-Variable)\b[^|\n]*\bEnv:OS\b")

RULES = (
    (ENV_OS_READ, "reads `$env:OS`", True),
    (DOTNET_OS_READ, "reads `OS` from `[Environment]::GetEnvironmentVariable`", False),
    (PROVIDER_OS_READ, "reads `Env:OS` through the environment provider", False),
)

FIX = (
    "  FIX: ask the runtime - `$IsWindows`, plus `$PSVersionTable.PSEdition -eq 'Desktop'` for\n"
    "  Windows PowerShell 5.1, which has no `$IsWindows`. A shell or harness behind this process can\n"
    "  export `OS=Linux` on a Windows host, so the branch would be chosen by what it inherited.\n"
    "  Writing `$env:OS` for your own children is fine, and is what preflight and bg_run do."
)


def _code_only(line: str, blank_literals: bool = True) -> str:
    """One line with comments removed, so only code is judged.

    `blank_literals` also blanks the contents of single-quoted strings, because a single-quoted
    string is prose: `Write-Output 'never read $env:OS'` is a message, not a read. A double-quoted
    one is not - `"$env:OS"` interpolates, which is the read this gate exists for - so its contents
    stay visible. The .NET rule needs the literals *intact* (`GetEnvironmentVariable('OS')`), so it
    is the one rule that asks for `blank_literals=False`. `#` outside a quote starts a comment, and
    a backtick escapes the next character inside double quotes.
    """
    kept: list[str] = []
    index = 0
    quote = ""
    while index < len(line):
        char = line[index]
        if quote == "'":
            quote = "" if char == "'" else quote
            kept.append(" " if blank_literals else char)
        elif quote == '"':
            if char == "`":
                kept.append(line[index:index + 2])
                index += 1
            elif char == '"':
                quote = ""
                kept.append(char)
            else:
                kept.append(char)
        elif char in "'\"":
            quote = char
            kept.append(char)
        elif char == "#":
            break
        else:
            kept.append(char)
        index += 1
    return "".join(kept)


def _iter_code_lines(text: str):
    """`(line number, masked code, code with literals)` for every line, `<# ... #>` blocks dropped."""
    in_block = False
    for line_no, line in enumerate(text.splitlines(), start=1):
        if in_block:
            in_block = "#>" not in line
            continue
        if line.lstrip().startswith("<#"):
            in_block = "#>" not in line[2:]
            continue
        yield line_no, _code_only(line), _code_only(line, blank_literals=False)


def _iter_scripts(root: pathlib.Path):
    """Every first-party PowerShell script, module files included, in a stable order."""
    for path in sorted(list(root.rglob("*.ps1")) + list(root.rglob("*.psm1"))):
        parts = path.relative_to(root).parts
        if any(part in EXCLUDED_PARTS or part.startswith(".") for part in parts):
            continue
        yield path


def lint(root: pathlib.Path) -> int:
    """Judge every first-party `.ps1`; returns 0 when none reads the inherited host."""
    errors: list[str] = []
    checked = 0
    for path in _iter_scripts(root):
        rel = path.relative_to(root).as_posix()
        checked += 1
        for line_no, masked, literal in _iter_code_lines(path.read_text(encoding="utf-8")):
            for pattern, verb, blank_literals in RULES:
                if not pattern.search(masked if blank_literals else literal):
                    continue
                errors.append(f"{rel}:{line_no}: ERROR: {verb}, so this branch is chosen by the "
                              f"environment the process inherited rather than by the machine it is "
                              f"on.\n{FIX}")
                break

    if checked == 0:
        errors.append(
            "no PowerShell script was read, so the rule was never judged.\n"
            "  FIX: run from the repository root (`python Tools/pwsh_lint.py --root .`)."
        )

    if errors:
        print("\n".join(errors))
        print(f"\nPowerShell lint failed: {len(errors)} violation(s) over {checked} script(s).")
        return 1
    print(f"PowerShell lint passed ({checked} script(s) checked).")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=pathlib.Path(__file__).resolve().parent.parent,
        help="Repository root (defaults to the parent of Tools/).",
    )
    args = parser.parse_args()
    return lint(args.root.resolve())


if __name__ == "__main__":
    sys.exit(main())
