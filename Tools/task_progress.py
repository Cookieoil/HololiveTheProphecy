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

Standard library only, like the rest of `Tools/`.

Exit codes: 0 the mode answered, 1 a usage error or a `--run` whose check failed.
"""

from __future__ import annotations

import argparse
import datetime
import json
import pathlib
import subprocess
import sys

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
STATE_RELATIVE = pathlib.PurePosixPath("reports/task_progress.json")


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
    if not isinstance(next_id, int):
        next_id = max((int(item.get("id", 0)) for item in found if isinstance(item, dict)), default=0) + 1
    return {"items": found, "next_id": next_id}


def save(root: pathlib.Path, state: dict[str, object]) -> None:
    """Write the state, creating `reports/` the way every other tool does."""
    path = state_path(root)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(state, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def items(state: dict[str, object]) -> list[dict[str, object]]:
    """The item dicts, skipping anything a hand-edit left malformed."""
    found = state.get("items")
    if not isinstance(found, list):
        return []
    return [item for item in found if isinstance(item, dict) and isinstance(item.get("id"), int)]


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
    identity = identity if isinstance(identity, int) else len(found) + 1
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


def run_check(root: pathlib.Path, identity: int) -> tuple[dict[str, object] | None, int, str]:
    """Run an item's check command; flip `passes` on exit 0 and record the proof. `(item, code, output)`."""
    item = find(root, identity)
    if item is None:
        return None, 1, f"task_progress.py: no task {identity}."
    command = str(item.get("check", "")).strip()
    if not command:
        return item, 1, f"task_progress.py: task {identity} has no check command, so it cannot be verified."
    try:
        done = subprocess.run(
            command, cwd=str(root), shell=True, capture_output=True, text=True,
            encoding="utf-8", errors="replace", check=False,
        )
    except (OSError, subprocess.SubprocessError) as failure:
        return item, 1, f"task_progress.py: could not run the check: {failure}"
    output = (done.stdout + done.stderr).strip()
    passed = done.returncode == 0
    state = load(root)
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
    save(root, state)
    return item, done.returncode, output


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
    parser.add_argument("--run", type=int, default=0, help="run the check for this task id")
    parser.add_argument("--remove", type=int, default=0, help="drop this task id")
    arguments = parser.parse_args(argv)

    root = pathlib.Path(arguments.root).resolve() if arguments.root else TOOLS_DIR.parent

    if arguments.add.strip():
        item = add(root, arguments.add, arguments.check)
        print(f"added task {int(item['id'])}: {describe(item)}")
        return 0
    if arguments.remove:
        if remove(root, arguments.remove):
            print(f"removed task {arguments.remove}")
            return 0
        print(f"task_progress.py: no task {arguments.remove}.")
        return 1
    if arguments.run:
        item, code, output = run_check(root, arguments.run)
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
