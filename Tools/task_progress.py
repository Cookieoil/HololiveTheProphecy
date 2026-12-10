#!/usr/bin/env python3
"""A verification-gated task list, so "done" is a passing command rather than a checkbox.

    python Tools/task_progress.py --add "add the collision test" --check "python Tools/collision_test.py"
    python Tools/task_progress.py --list
    python Tools/task_progress.py --run 2            # flips passes only on a green check
    python Tools/task_progress.py --open             # the one line a summary carries
    python Tools/task_progress.py --json

Why this exists: Anthropic's *Effective Harnesses for Long-Running Agents* found that a prose
checklist is the thing an agent softens under pressure - a `- [ ]` box gets promoted to done because
the prompt is long and the box is easy to cross, not because a command passed. This is the same
feature list that post recommends, adapted to one session and to this repository's tool-as-script
rule (`.agents/adr/0007-session-state-is-a-tool-not-a-hook.md`): a JSON file under the gitignored
`reports/` that a command owns, where an item only reaches `passes: true` by running its own
`check` command to exit 0. A summary anchored to this file cannot restate a task as done that the
run never proved.

The state is `reports/task_progress.json` (gitignored, tool-owned), so it never becomes a committed
artifact and the artifact trail in `Tools/session_context.ps1` never sees it as work in progress.

A `Check:` line is written in whichever shell the session was in, so `--shell` decides how it runs:
`auto` (default) re-routes a PowerShell-shaped command to `pwsh`, because `shell=True` means
`cmd.exe` on Windows and `Get-ChildItem; ...` is not a cmd command - it would report a red check for
a criterion nobody managed to run. `cmd` and `pwsh` force one. A check that outlives `--timeout` is
recorded as `124` (the shell convention) with the `Tools/bg_run.ps1` command that would run it
detached, so a hanging criterion names its own escape hatch instead of stalling the turn.

Standard library only, like the rest of `Tools/`.

Exit codes: 0 the mode answered, 1 a usage error or a `--run` whose check failed.
"""

from __future__ import annotations

import argparse
import datetime
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
STATE_RELATIVE = pathlib.PurePosixPath("reports/task_progress.json")

# A check that never returns would hang the tool (and the MCP server that calls it), so a run is
# bounded: a timeout is a failed check, which is the honest answer - done was not proven.
DEFAULT_TIMEOUT = 120
# The shell convention a timeout is recorded as, so a red check says "never finished" rather than
# looking like the check itself returned 1.
TIMEOUT_EXIT_CODE = 124
# Constructs only PowerShell understands, so a cmd-style `"<exe>" -c "..."` keeps running in the
# platform shell while a `Get-ChildItem; Write-Output ...` check stops failing as "not recognized".
POWERSHELL_MARKERS = (
    "$env:", "$LASTEXITCODE", "Get-", "Set-", "Invoke-", "Test-Path", "-ErrorAction",
    "Write-Output", "Where-Object", "ForEach-Object", "Select-String", ";",
)
SHELL_MODES = ("auto", "cmd", "pwsh")


def is_int(value: object) -> bool:
    """A real integer id, never a bool (`isinstance(True, int)` is true, and `"id": true` is not an id)."""
    return isinstance(value, int) and not isinstance(value, bool)


def state_path(root: pathlib.Path) -> pathlib.Path:
    """The one file this tool owns; every other answer is a view over it."""
    return root.joinpath(*STATE_RELATIVE.parts)


def load(root: pathlib.Path) -> dict[str, object]:
    """The task state, tolerating a missing or truncated file (an empty list is the honest default)."""
    path = state_path(root)
    if not path.is_file():
        return {"items": [], "next_id": 1}
    try:
        decoded = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {"items": [], "next_id": 1}
    if not isinstance(decoded, dict):
        return {"items": [], "next_id": 1}
    found = decoded.get("items")
    next_id = decoded.get("next_id")
    if not isinstance(found, list):
        found = []
    if not is_int(next_id):
        next_id = max((int(item.get("id", 0)) for item in found if isinstance(item, dict)), default=0) + 1
    return {"items": found, "next_id": next_id}


def save(root: pathlib.Path, state: dict[str, object]) -> None:
    """Write the state atomically, creating `reports/` the way every other tool does.

    A truncate-in-place write interrupted mid-flight would leave a half-written file that `load()`
    reads as empty - the whole list lost to a crash. A temp file renamed over the target means the
    old state survives a failure and the new one appears whole.
    """
    path = state_path(root)
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(json.dumps(state, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    os.replace(temporary, path)


def items(state: dict[str, object]) -> list[dict[str, object]]:
    """The item dicts, skipping anything a hand-edit left malformed."""
    found = state.get("items")
    if not isinstance(found, list):
        return []
    return [item for item in found if isinstance(item, dict) and is_int(item.get("id"))]


def now() -> str:
    return datetime.datetime.now().isoformat(timespec="seconds")


def describe(item: dict[str, object]) -> str:
    text = str(item.get("description", "")).strip()
    check = str(item.get("check", "")).strip()
    return f"{text} (Check: {check})" if check else text


def add(root: pathlib.Path, description: str, check: str) -> dict[str, object]:
    """Append one task; a description is required, a check command is what makes it completable."""
    state = load(root)
    found = items(state)
    identity = state.get("next_id")
    identity = identity if is_int(identity) else len(found) + 1
    item = {"id": identity, "description": description.strip(), "check": check.strip(),
            "passes": False, "added": now()}
    found.append(item)
    state["items"] = found
    state["next_id"] = identity + 1
    save(root, state)
    return item


def remove(root: pathlib.Path, identity: int) -> bool:
    """Drop one task by id; `True` when something was removed."""
    state = load(root)
    before = items(state)
    kept = [item for item in before if int(item.get("id", 0)) != identity]
    state["items"] = kept
    save(root, state)
    return len(kept) != len(before)


def find(root: pathlib.Path, identity: int) -> dict[str, object] | None:
    for item in items(load(root)):
        if int(item.get("id", 0)) == identity:
            return item
    return None


def _unquoted(command: str) -> str:
    """The command with quoted spans removed, so a `;` inside `-c "import sys; ..."` is not a marker."""
    return re.sub(r'"[^"]*"|\'[^\']*\'', "", command)


def powershell_shaped(command: str) -> bool:
    """True when the command uses a construct only PowerShell understands, never cmd.exe."""
    bare = _unquoted(command)
    return any(marker in bare for marker in POWERSHELL_MARKERS)


def command_argv(command: str, shell: str = "auto") -> tuple[list[str] | str, bool]:
    """`(argv, use_shell)` for a Check line, re-routing only a PowerShell-shaped one under `auto`.

    `shell=True` is `cmd.exe` on Windows, so a `Get-ChildItem; ...` criterion would fail as "not
    recognized" - a red check for a command that was never wrong. `cmd` and `pwsh` force one answer,
    and a machine with no `pwsh` keeps the old behaviour rather than failing outright.
    """
    mode = shell if shell in SHELL_MODES else "auto"
    if mode == "pwsh" or (mode == "auto" and powershell_shaped(command)):
        found = shutil.which("pwsh") or shutil.which("powershell")
        if found:
            return [found, "-NoProfile", "-Command", command], False
    return command, True


def run_check(
    root: pathlib.Path,
    identity: int,
    timeout: int = DEFAULT_TIMEOUT,
    shell: str = "auto",
) -> tuple[dict[str, object] | None, int, str]:
    """Run an item's check command; flip `passes` on exit 0 and record the proof. `(item, code, output)`.

    A check that overruns `timeout` is a failed check, not a hang: the task stays un-passed and the
    reason says why, which is the same honest answer a red exit code gives.
    """
    item = find(root, identity)
    if item is None:
        return None, 1, f"task_progress.py: no task {identity}."
    command = str(item.get("check", "")).strip()
    if not command:
        return item, 1, f"task_progress.py: task {identity} has no check command, so it cannot be verified."
    argv, use_shell = command_argv(command, shell)
    code = 1
    output = ""
    try:
        done = subprocess.run(
            argv, cwd=str(root), shell=use_shell, capture_output=True, text=True,
            encoding="utf-8", errors="replace", check=False, timeout=timeout,
        )
        code = done.returncode
        output = (done.stdout + done.stderr).strip()
    except subprocess.TimeoutExpired as expired:
        partial = expired.stdout or ""
        if isinstance(partial, bytes):
            partial = partial.decode("utf-8", "replace")
        code = TIMEOUT_EXIT_CODE
        output = (str(partial) + f"\ntask_progress.py: the check did not finish within {timeout}s"
                  + f"\n  detached re-run: pwsh -File Tools/bg_run.ps1 -Run '{command}'").strip()
    except (OSError, subprocess.SubprocessError) as failure:
        output = f"task_progress.py: could not run the check: {failure}"
    passed = code == 0
    state = load(root)
    updated = item
    for entry in items(state):
        if int(entry.get("id", 0)) != identity:
            continue
        entry["passes"] = passed
        if passed:
            entry["verified_command"] = command
            entry["verified_at"] = now()
        else:
            entry.pop("verified_command", None)
            entry.pop("verified_at", None)
        updated = entry
    save(root, state)
    return updated, code, output


def summary_line(state: dict[str, object]) -> str:
    """The single compaction-friendly line: the met count, then the next task with its proof."""
    found = items(state)
    if not found:
        return "tasks: none recorded"
    total = len(found)
    done = sum(1 for item in found if item.get("passes") is True)
    if done == total:
        return f"tasks: {done}/{total} met - re-run each Check before calling it done"
    pending = next(item for item in found if item.get("passes") is not True)
    return f"tasks: {done}/{total} met, next: {describe(pending)}"


def render_list(state: dict[str, object]) -> str:
    found = items(state)
    if not found:
        return 'task_progress.py: no tasks recorded (add one with --add "<description>" --check "<command>").'
    lines = []
    for item in found:
        mark = "x" if item.get("passes") is True else " "
        lines.append(f"[{mark}] {int(item.get('id', 0))}  {describe(item)}")
    return "\n".join(lines)


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="A verification-gated task list for one session.")
    parser.add_argument("--root", default="", help="repository root (default: this file's parent)")
    parser.add_argument("--add", default="", help="append a task with this description")
    parser.add_argument("--check", default="", help="the command that proves the added task is done")
    parser.add_argument("--list", action="store_true", help="print every task with its state")
    parser.add_argument("--open", action="store_true", help="the one-line summary a compaction carries")
    parser.add_argument("--json", action="store_true", help="print the whole state as JSON")
    parser.add_argument("--run", type=int, default=None, help="run the check for this task id")
    parser.add_argument("--remove", type=int, default=None, help="drop this task id")
    parser.add_argument("--timeout", type=int, default=DEFAULT_TIMEOUT,
                        help=f"seconds a --run check may take before it counts as failed (default {DEFAULT_TIMEOUT})")
    parser.add_argument("--shell", choices=SHELL_MODES, default="auto",
                        help="how a Check line runs: auto re-routes a PowerShell-shaped one to pwsh "
                             "(default), cmd and pwsh force one")
    arguments = parser.parse_args(argv)

    root = pathlib.Path(arguments.root).resolve() if arguments.root else TOOLS_DIR.parent

    if arguments.add.strip():
        item = add(root, arguments.add, arguments.check)
        print(f"added task {int(item['id'])}: {describe(item)}")
        return 0
    if arguments.remove is not None:
        if remove(root, arguments.remove):
            print(f"removed task {arguments.remove}")
            return 0
        print(f"task_progress.py: no task {arguments.remove}.")
        return 1
    if arguments.run is not None:
        item, code, output = run_check(root, arguments.run, arguments.timeout, arguments.shell)
        if item is None:
            print(output)
            return 1
        line = summary_line(load(root))
        if code == 0:
            print(f"task {arguments.run} verified: {item.get('check', '')}")
            if output:
                print(output)
            print(line)
            return 0
        print(f"task {arguments.run} FAILED its check (exit {code}): {item.get('check', '')}")
        if output:
            print(output)
        print(line)
        return 1
    if arguments.json:
        print(json.dumps(load(root), indent=2, ensure_ascii=False))
        return 0
    if arguments.list:
        print(render_list(load(root)))
        return 0
    if arguments.open:
        print(summary_line(load(root)))
        return 0

    print("task_progress.py: pick --add, --list, --open, --json, --run or --remove.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
