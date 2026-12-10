#!/usr/bin/env python3
"""Deterministic criterion runner and attention-recitation card for `PLAN.md` / `HANDOFF.md`.

    python Tools/verify_criteria.py --list
    python Tools/verify_criteria.py --run
    python Tools/verify_criteria.py --run --index 1 --tick

Why this exists: Anthropic's *Effective Harnesses* warns that agents mark features done prematurely
when acceptance checklists are edited by hand, and Manus's context engineering notes that reciting
the active objective into recent context prevents goal drift across long single-session runs.

This tool reads the exact `- [ ]` / indented `Check:` shape `Tools/session_context.ps1` parses:
  * `--list` prints a compact recitation card (progress count + next open criterion and Check).
  * `--run` executes each open criterion's `Check:` command, logs full output to `reports/cmd-logs/`,
    and reports PASS/FAIL with exit code and failure tail.
  * `--tick` (only with `--run`) flips `- [ ]` to `- [x]` exclusively when that criterion's command
    exited 0, and appends the verified proof to `HANDOFF.md` under `## Verified`.

Exit codes: 0 all checked criteria passed (or `--list` succeeded), 1 a Check failed or a criterion
had no Check command, 2 invalid arguments or no criteria found when `--run` was requested.
"""

from __future__ import annotations

import argparse
import datetime
import pathlib
import re
import subprocess
import sys

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
DEFAULT_FILES = ("PLAN.md", "HANDOFF.md")
BOX_OPEN = re.compile(r"^(?P<indent>\s*)-\s*\[\s*\]\s*(?P<text>.+)$")
BOX_DONE = re.compile(r"^(?P<indent>\s*)-\s*\[[xX]\]\s*(?P<text>.+)$")
CHECK_LINE = re.compile(r"^\s+[-*]?\s*Check:\s*(?P<cmd>.+)$")


def strip_backticks(command: str) -> str:
    cleaned = command.strip()
    if len(cleaned) >= 2 and cleaned.startswith("`") and cleaned.endswith("`"):
        return cleaned[1:-1].strip()
    return cleaned


def parse_criteria(root: pathlib.Path, filenames: tuple[str, ...] = DEFAULT_FILES) -> list[dict[str, object]]:
    """Every checklist box across `PLAN.md` and `HANDOFF.md`, ignoring fenced code blocks."""
    items: list[dict[str, object]] = []
    for name in filenames:
        path = root / name
        if not path.is_file():
            continue
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
        in_fence = False
        for index, line in enumerate(lines):
            if line.strip().startswith("```"):
                in_fence = not in_fence
                continue
            if in_fence:
                continue
            open_m = BOX_OPEN.match(line)
            done_m = BOX_DONE.match(line) if open_m is None else None
            if open_m is None and done_m is None:
                continue
            match = open_m or done_m
            assert match is not None
            check_cmd = ""
            for following in lines[index + 1 :]:
                if not following.strip():
                    continue
                check_m = CHECK_LINE.match(following)
                if check_m:
                    check_cmd = strip_backticks(check_m.group("cmd"))
                break
            items.append(
                {
                    "file": name,
                    "line": index,
                    "done": done_m is not None,
                    "text": match.group("text").strip(),
                    "check": check_cmd,
                }
            )
    return items


def tick_criterion(root: pathlib.Path, item: dict[str, object]) -> bool:
    """Flip `- [ ]` to `- [x]` for `item`, re-locating by text if earlier edits shifted lines."""
    path = root / str(item["file"])
    if not path.is_file():
        return False
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    target_text = str(item["text"])
    line_no = int(item["line"])
    # Earlier `record_verified` writes into `## Verified` above the checklist shift line indices.
    if not (
        0 <= line_no < len(lines)
        and (m := BOX_OPEN.match(lines[line_no])) is not None
        and m.group("text").strip() == target_text
    ):
        line_no = -1
        in_fence = False
        for idx, line in enumerate(lines):
            if line.strip().startswith("```"):
                in_fence = not in_fence
                continue
            if in_fence:
                continue
            m = BOX_OPEN.match(line)
            if m is not None and m.group("text").strip() == target_text:
                line_no = idx
                break
    if line_no < 0:
        return False
    updated, count = re.subn(r"^(\s*-\s*)\[\s*\]", r"\1[x]", lines[line_no], count=1)
    if count != 1:
        return False
    lines[line_no] = updated
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return True


def record_verified(root: pathlib.Path, command: str, description: str) -> None:
    """Append an idempotent proof bullet under `## Verified` in `HANDOFF.md` when present."""
    handoff = root / "HANDOFF.md"
    if not handoff.is_file():
        return
    bullet = f"- `{command}` - {description}"
    lines = handoff.read_text(encoding="utf-8", errors="replace").splitlines()
    if any(line.strip() == bullet for line in lines):
        return
    heading_idx = -1
    for idx, line in enumerate(lines):
        if re.match(r"^#{1,6}\s+Verified\b", line.strip(), re.IGNORECASE):
            heading_idx = idx
            break
    if heading_idx < 0:
        return
    end_idx = len(lines)
    for idx in range(heading_idx + 1, len(lines)):
        if re.match(r"^#{1,6}\s+", lines[idx].strip()):
            end_idx = idx
            break
    body = [
        line for line in lines[heading_idx + 1 : end_idx]
        if not (line.strip().startswith("- ") and "<" in line and ">" in line)
    ]
    while body and not body[-1].strip():
        body.pop()
    rebuilt = lines[: heading_idx + 1] + body + [bullet]
    if end_idx < len(lines):
        rebuilt += [""] + lines[end_idx:]
    handoff.write_text("\n".join(rebuilt) + "\n", encoding="utf-8")


def run_check_command(root: pathlib.Path, command: str) -> tuple[int, str, str]:
    """Execute one Check command, saving full output to `reports/cmd-logs/`."""
    completed = subprocess.run(
        command,
        shell=True,
        cwd=str(root),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    combined = "\n".join(part for part in (completed.stdout, completed.stderr) if part).strip()
    log_dir = root / "reports" / "cmd-logs"
    log_dir.mkdir(parents=True, exist_ok=True)
    guard = root / "reports" / ".gdignore"
    if not guard.exists():
        guard.write_text(
            "# Written by Tools/verify_criteria.py - generated logs, not project resources.\n",
            encoding="utf-8",
        )
    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S-%f")
    log_path = log_dir / f"criterion-{stamp}.log"
    log_path.write_text(f"$ {command}\n\n{combined}\n", encoding="utf-8")
    rel_log = log_path.relative_to(root).as_posix()
    tail_lines = [line for line in combined.splitlines() if line.strip()][-6:]
    return completed.returncode, "\n".join(tail_lines), rel_log


def format_recitation(items: list[dict[str, object]]) -> list[str]:
    """Compact 2-6 line attention-recitation card of active criteria."""
    if not items:
        return ["criteria: none recorded in PLAN.md or HANDOFF.md"]
    done = sum(1 for item in items if item["done"])
    open_items = [(idx + 1, item) for idx, item in enumerate(items) if not item["done"]]
    lines = [f"criteria: {done}/{len(items)} met, {len(open_items)} open"]
    for number, item in open_items[:3]:
        cmd = str(item["check"]) or "(no Check command)"
        lines.append(f"  [{number}] {item['text']}")
        lines.append(f"      Check: {cmd}")
    if len(open_items) > 3:
        lines.append(f"  ... +{len(open_items) - 3} more open criterion(a)")
    return lines


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="List or deterministically execute Check commands for PLAN.md/HANDOFF.md criteria.",
    )
    parser.add_argument("--root", default="", help="repository root (default: parent of Tools/)")
    parser.add_argument("--list", action="store_true", help="print the compact recitation card")
    parser.add_argument("--run", action="store_true", help="execute open criteria Check commands")
    parser.add_argument(
        "--all",
        action="store_true",
        help="with --run, re-verify already-checked criteria as well as open ones",
    )
    parser.add_argument(
        "--index",
        type=int,
        default=0,
        help="1-based criterion index to run (with --run)",
    )
    parser.add_argument(
        "--tick",
        action="store_true",
        help="flip `- [ ]` to `- [x]` and record proof in HANDOFF.md when a Check exits 0",
    )
    args = parser.parse_args(argv)

    if args.tick and not args.run:
        print("verify_criteria.py: --tick requires --run.", file=sys.stderr)
        return 2

    root = pathlib.Path(args.root).resolve() if args.root else TOOLS_DIR.parent
    items = parse_criteria(root)

    if args.list or not args.run:
        for line in format_recitation(items):
            print(line)
        return 0

    if not items:
        print("verify_criteria.py: no checklist criteria found in PLAN.md or HANDOFF.md.", file=sys.stderr)
        return 2

    if args.index > 0:
        if args.index > len(items):
            print(
                f"verify_criteria.py: --index {args.index} out of range (1..{len(items)}).",
                file=sys.stderr,
            )
            return 2
        selected = [(args.index, items[args.index - 1])]
    else:
        selected = [
            (idx + 1, item)
            for idx, item in enumerate(items)
            if args.all or not item["done"]
        ]

    if not selected:
        print(f"criteria: all {len(items)}/{len(items)} already checked (use --all to re-verify).")
        return 0

    failures = 0
    for number, item in selected:
        cmd = str(item["check"]).strip()
        if not cmd:
            failures += 1
            print(f"FAIL [{number}] {item['text']} - missing indented `Check:` command")
            continue
        code, excerpt, log_rel = run_check_command(root, cmd)
        if code == 0:
            ticked = False
            if args.tick and not item["done"]:
                ticked = tick_criterion(root, item)
                if ticked:
                    record_verified(root, cmd, str(item["text"]))
            suffix = " [ticked]" if ticked else ""
            print(f"PASS [{number}] {item['text']}{suffix} (log: {log_rel})")
        else:
            failures += 1
            print(f"FAIL [{number}] (exit {code}) {item['text']} (log: {log_rel})")
            for line in excerpt.splitlines():
                print(f"       {line}")

    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
