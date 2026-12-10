#!/usr/bin/env python3
"""Regression suite for Tools/verify_criteria.py - deterministic criterion verification.

    python Tools/verify_criteria_test.py

Pins:
  * fenced `- [ ]` examples are ignored (never executed or counted),
  * `--list` prints a compact recitation card with the open count and Check commands,
  * `--run --tick` flips `- [ ]` to `- [x]` and appends proof under `## Verified` only on exit 0,
  * a failing Check command leaves `- [ ]` unticked and returns exit 1 with a saved log path,
  * a criterion without an indented `Check:` fails honestly rather than passing by omission,
  * `--tick` without `--run` is refused with exit 2.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import shutil
import sys
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("verify_criteria.py")
WORK = Path(tempfile.mkdtemp(prefix="verify-criteria-test-"))

spec = importlib.util.spec_from_file_location("verify_criteria", MODULE)
verify_criteria = importlib.util.module_from_spec(spec)
spec.loader.exec_module(verify_criteria)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def run_cli(root: Path, *arguments: str) -> tuple[int, str, str]:
    stdout, stderr = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
        code = verify_criteria.main([*arguments, "--root", str(root)])
    return code, stdout.getvalue(), stderr.getvalue()


py_exe = f'"{sys.executable}"'
root = WORK / "basic"
root.mkdir(parents=True)
(root / "HANDOFF.md").write_text(
    "# Handoff\n"
    "## Verified (ran and passed)\n"
    "- `<exact command>` - <what it proved>\n\n"
    "## Acceptance criteria\n"
    "```markdown\n"
    "- [ ] example inside fence must not count\n"
    f"      Check: `{py_exe} -c \"import sys; sys.exit(1)\"`\n"
    "```\n"
    "- [ ] Passing criterion\n"
    f"      Check: `{py_exe} -c \"print('ok-proof')\"`\n"
    "- [ ] Failing criterion\n"
    f"      Check: `{py_exe} -c \"import sys; print('boom'); sys.exit(3)\"`\n"
    "- [ ] Unchecked criterion without command\n",
    encoding="utf-8",
)

items = verify_criteria.parse_criteria(root)
check("fenced example boxes are ignored", len(items) == 3, str(items))
check("Check command strips surrounding backticks",
      not str(items[0]["check"]).startswith("`"), str(items[0]["check"]))

code, out, _ = run_cli(root, "--list")
check("--list exits 0 and prints open count and Check command",
      code == 0 and "0/3 met, 3 open" in out and "Passing criterion" in out, out)

# Run only index 1 with --tick: must pass, flip box 1 to [x], and record proof in ## Verified.
code, out, err = run_cli(root, "--run", "--index", "1", "--tick")
check("--run --index 1 --tick exits 0 on passing command", code == 0, out + err)
check("...reporting [ticked] and a saved log path",
      "[ticked]" in out and "reports/cmd-logs/criterion-" in out, out)
updated = (root / "HANDOFF.md").read_text(encoding="utf-8")
check("...flipping only criterion 1 to [x]",
      "- [x] Passing criterion" in updated and "- [ ] Failing criterion" in updated, updated)
check("...replacing the Verified placeholder with the recorded proof",
      "<exact command>" not in updated and "Passing criterion" in updated, updated)

# Run index 2 with --tick: must exit 1 and keep `- [ ]` untouched.
code, out, _ = run_cli(root, "--run", "--index", "2", "--tick")
check("failing Check exits 1 with failure excerpt", code == 1 and "boom" in out, out)
still_open = (root / "HANDOFF.md").read_text(encoding="utf-8")
check("...and never ticks a failing criterion", "- [ ] Failing criterion" in still_open, still_open)

# Run index 3 (missing Check): must fail honestly.
code, out, _ = run_cli(root, "--run", "--index", "3")
check("criterion with no Check command fails instead of passing",
      code == 1 and "missing indented" in out, out)

# --tick without --run refused.
code, _, err = run_cli(root, "--tick")
check("--tick without --run exits 2", code == 2 and "--tick requires --run" in err, err)

# Multi-criterion tick in one `--run --tick`: inserting into `## Verified` shifts line numbers
# below it, so both boxes must still flip to `[x]` and reports/.gdignore must be created.
multi = WORK / "multi"
multi.mkdir(parents=True)
(multi / "HANDOFF.md").write_text(
    "# Handoff\n"
    "## Verified (ran and passed)\n"
    "- existing proof\n\n"
    "## Acceptance criteria\n"
    "- [ ] First passing box\n"
    f"      Check: `{py_exe} -c \"print('one')\"`\n"
    "- [ ] Second passing box\n"
    f"      Check: `{py_exe} -c \"print('two')\"`\n",
    encoding="utf-8",
)
code_m, out_m, err_m = run_cli(multi, "--run", "--tick")
multi_text = (multi / "HANDOFF.md").read_text(encoding="utf-8")
check("multi-criterion --run --tick flips both boxes even after ## Verified grows above them",
      code_m == 0
      and "- [x] First passing box" in multi_text
      and "- [x] Second passing box" in multi_text,
      out_m + err_m + "\n" + multi_text)
check("...and writes reports/.gdignore alongside criterion logs",
      (multi / "reports" / ".gdignore").is_file(), "")

# A Check that outlives --timeout must fail as exit 124 with the detached re-run named in the log,
# because the phone/Kanban shell budget is 30 s and a silent hang leaves no verdict at all.
slow = WORK / "slow"
slow.mkdir(parents=True)
(slow / "HANDOFF.md").write_text(
    "# Handoff\n"
    "## Acceptance criteria\n"
    "- [ ] Hanging check\n"
    f"      Check: `{py_exe} -c \"import time; time.sleep(30)\"`\n",
    encoding="utf-8",
)
code_t, out_t, _ = run_cli(slow, "--run", "--timeout", "1", "--tick")
slow_text = (slow / "HANDOFF.md").read_text(encoding="utf-8")
slow_logs = sorted((slow / "reports" / "cmd-logs").glob("criterion-*.log"))
slow_log = slow_logs[-1].read_text(encoding="utf-8") if slow_logs else ""
check("a Check past --timeout exits 1 and reports the timeout",
      code_t == 1 and "timed out after 1s" in out_t, out_t)
check("...naming Tools/bg_run.ps1 as the detached re-run", "bg_run.ps1" in slow_log, slow_log)
check("...and never ticks the criterion it could not verify", "- [ ] Hanging check" in slow_text, slow_text)

# Shell routing is a pure decision, so it is pinned without depending on which shell exists here.
pwsh_argv, pwsh_shell = verify_criteria.shell_invocation("Write-Output 'sh-ping'", "pwsh")
check("--shell pwsh routes a PowerShell-shaped Check through pwsh",
      isinstance(pwsh_argv, list) and pwsh_shell is False, str(pwsh_argv))
cmd_style = f'{py_exe} -c "import sys; print(\'keep\'); sys.exit(0)"'
cmd_argv, cmd_shell = verify_criteria.shell_invocation(cmd_style)
check("a cmd-style quoted argument keeps the platform shell even with a `;` inside quotes",
      cmd_argv == cmd_style and cmd_shell is True, str(cmd_argv))
forced_argv, forced_shell = verify_criteria.shell_invocation(cmd_style, "cmd")
check("--shell cmd forces the platform shell", forced_argv == cmd_style and forced_shell is True, "")

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
