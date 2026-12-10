#!/usr/bin/env python3
"""Anchored iterative compaction: build, merge and verify a structured single-session summary.

    python Tools/compact_summary.py
    python Tools/compact_summary.py --write reports/session_summary.md --verify
    python Tools/compact_summary.py --merge reports/session_summary.md --read Core/Card.gd
    python Tools/compact_summary.py --smol-prompt

Why this exists: Factory's compression evaluation showed that regenerating a freeform summary on
every compaction drifts across repeated cycles and drops artifact paths, whereas *anchored iterative
summarization* (merging new state into fixed sections) preserves paths, decisions, dead ends and
next steps. Manus's context engineering adds *restorable compression*: large command/test logs
leave the chat window safely only when their saved log paths under `reports/` stay in the summary.

Exit codes: 0 built (and KEPT when `--verify` is passed), 1 `--verify` reported REDO, 2 not a git repo.
"""

from __future__ import annotations

import argparse
import importlib.util
import pathlib
import re
import subprocess
import sys
from types import ModuleType

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
DEFAULT_OUTPUT = pathlib.Path("reports") / "session_summary.md"
SYMBOLS_INDEX = pathlib.Path("Docs") / "symbols.tsv"
HANDOFF_FILE = pathlib.Path("HANDOFF.md")
PLAN_FILE = pathlib.Path("PLAN.md")

HEADING = re.compile(r"^#{1,6}\s+(?P<title>.+?)\s*$")
BULLET = re.compile(r"^\s*-\s+(?P<text>\S.*)$")
DECL_DIFF = re.compile(
    r"^[-+](static func|func|signal|class_name|const|var)\s+([A-Za-z_]\w*)"
)
SYMBOL_LOC = re.compile(r"^(?P<path>.+):(?P<start>\d+)-(?P<end>\d+)$")
CHECKBOX_OPEN = re.compile(r"^\s*-\s*\[\s*\]\s*(.+)$")
CHECKBOX_DONE = re.compile(r"^\s*-\s*\[[xX]\]\s*(.+)$")
CHECK_LINE = re.compile(r"^\s+[-*]?\s*Check:\s*(.+)$")
IGNORED_PREFIXES = ("Docs/", "reports/", ".godot/")


def load_tool(name: str) -> ModuleType:
    """Import a sibling script by path so shared rules live in one file."""
    spec = importlib.util.spec_from_file_location(f"tools_{name}", TOOLS_DIR / f"{name}.py")
    if spec is None or spec.loader is None:
        raise ImportError(f"cannot load {TOOLS_DIR / (name + '.py')}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def run_git(root: pathlib.Path, *args: str) -> tuple[int, str]:
    completed = subprocess.run(
        ["git", "-C", str(root), *args],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return completed.returncode, completed.stdout


def git_identity(root: pathlib.Path) -> tuple[str, str] | None:
    """Return `(branch, short_sha)` when `root` is a git repository root, else None."""
    code, top = run_git(root, "rev-parse", "--show-toplevel")
    if code != 0 or not top.strip():
        return None
    if pathlib.Path(top.strip()).resolve() != root.resolve():
        return None
    code_b, branch = run_git(root, "rev-parse", "--abbrev-ref", "HEAD")
    if code_b != 0:
        return None
    code_s, sha = run_git(root, "rev-parse", "--short", "HEAD")
    return branch.strip(), (sha.strip() if code_s == 0 else "unborn")


def read_artifact_trail(root: pathlib.Path) -> dict[str, list[str]]:
    """Created, modified and deleted paths from `git status --porcelain -uall`."""
    trail: dict[str, list[str]] = {"created": [], "modified": [], "deleted": []}
    code, output = run_git(root, "status", "--porcelain", "-uall")
    if code != 0:
        return trail
    for line in output.splitlines():
        if len(line) < 4:
            continue
        status = line[:2]
        path = line[3:].strip().strip('"').replace("\\", "/")
        if " -> " in path:
            path = path.split(" -> ", 1)[1].strip().strip('"').replace("\\", "/")
        if path in ("HANDOFF.md", "PLAN.md"):
            continue
        if path.startswith(IGNORED_PREFIXES) or path.endswith(".uid"):
            continue
        if status == "??" or "A" in status:
            trail["created"].append(path)
        elif "D" in status:
            trail["deleted"].append(path)
        else:
            trail["modified"].append(path)
    return trail


def read_symbol_ranges(root: pathlib.Path) -> dict[tuple[str, str], str]:
    """`(symbol_name, repo_path) -> 'start-end'` from `Docs/symbols.tsv`."""
    ranges: dict[tuple[str, str], str] = {}
    index_path = root / SYMBOLS_INDEX
    if not index_path.is_file():
        return ranges
    for line in index_path.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith("#") or not line.strip():
            continue
        fields = line.split("\t")
        if len(fields) < 3:
            continue
        match = SYMBOL_LOC.match(fields[2])
        if match is None:
            continue
        key = (fields[0], match.group("path"))
        ranges.setdefault(key, f"{match.group('start')}-{match.group('end')}")
    return ranges


def read_working_set(root: pathlib.Path) -> list[str]:
    """Changed `.gd` declarations enriched with symbol line ranges, plus body-only edits."""
    ranges = read_symbol_ranges(root)
    entries: list[str] = []
    named_files: set[str] = set()
    code, diff = run_git(root, "--no-pager", "diff", "-U0", "HEAD", "--", "*.gd")
    if code == 0 and diff:
        current = ""
        for line in diff.splitlines():
            if line.startswith("+++ b/"):
                current = line[6:].strip()
                continue
            if line.startswith("+++ /dev/null"):
                current = ""
                continue
            match = DECL_DIFF.match(line)
            if match and current:
                kind, name = match.group(1), match.group(2)
                named_files.add(current)
                span = ranges.get((name, current))
                suffix = f" (lines {span})" if span else ""
                item = f"{current}: {kind} {name}{suffix}"
                if item not in entries:
                    entries.append(item)
    code_u, untracked = run_git(root, "ls-files", "--others", "--exclude-standard", "--", "*.gd")
    if code_u == 0:
        for path in [p.strip() for p in untracked.splitlines() if p.strip()]:
            named_files.add(path)
            item = f"{path}: new script"
            if item not in entries:
                entries.append(item)
    code_f, changed_gd = run_git(root, "diff", "--name-only", "HEAD", "--", "*.gd")
    if code_f == 0:
        for path in [p.strip() for p in changed_gd.splitlines() if p.strip()]:
            if path not in named_files:
                entries.append(f"{path}: body-only edits")
    return entries


def read_markdown_sections(path: pathlib.Path) -> dict[str, list[str]]:
    """Parse `## Heading` sections into bullet lists (ignoring unfilled `<...>` placeholders)."""
    sections: dict[str, list[str]] = {}
    if not path.is_file():
        return sections
    current = ""
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        heading = HEADING.match(line.strip())
        if heading is not None:
            current = heading.group("title").strip()
            sections.setdefault(current, [])
            continue
        if not current:
            continue
        bullet = BULLET.match(line)
        if bullet is None:
            continue
        text = bullet.group("text").strip()
        if "<" in text and ">" in text:
            continue
        sections[current].append(text)
    return sections


def section_bullets(sections: dict[str, list[str]], prefix: str) -> list[str]:
    """Return bullets from the first section whose heading starts with `prefix`."""
    lowered = prefix.lower()
    for title, bullets in sections.items():
        if title.lower().startswith(lowered):
            return list(bullets)
    return []


def read_goal(root: pathlib.Path) -> str:
    """First filled `- Goal:` or `Goal:` line from `PLAN.md` or `HANDOFF.md`."""
    for name in (PLAN_FILE, HANDOFF_FILE):
        path = root / name
        if not path.is_file():
            continue
        for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
            match = re.match(r"^\s*(?:-\s*)?Goal:\s*(.+)$", line)
            if match:
                value = match.group(1).strip()
                if value and not ("<" in value and ">" in value):
                    return value
    return ""


def read_checklist(root: pathlib.Path) -> tuple[int, int, list[str]]:
    """Aggregate `(done, total, open_items_with_checks)` across `PLAN.md` and `HANDOFF.md`."""
    done = 0
    open_items: list[str] = []
    for name in (PLAN_FILE, HANDOFF_FILE):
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
            open_match = CHECKBOX_OPEN.match(line)
            if open_match:
                text = open_match.group(1).strip()
                for following in lines[index + 1 :]:
                    if not following.strip():
                        continue
                    check_match = CHECK_LINE.match(following)
                    if check_match:
                        text = f"{text} (Check: {check_match.group(1).strip()})"
                    break
                open_items.append(text)
            elif CHECKBOX_DONE.match(line):
                done += 1
    return done, done + len(open_items), open_items


def merge_unique(*lists: list[str]) -> list[str]:
    """Order-preserving deduplication across prior and current bullet lists."""
    merged: list[str] = []
    seen: set[str] = set()
    for group in lists:
        for item in group:
            cleaned = item.strip()
            if not cleaned or cleaned in seen:
                continue
            seen.add(cleaned)
            merged.append(cleaned)
    return merged


def normalise_paths(values: list[str]) -> list[str]:
    cleaned: list[str] = []
    for raw in values:
        item = raw.strip().strip('"').replace("\\", "/")
        while item.startswith("./"):
            item = item[2:]
        if item and item not in cleaned:
            cleaned.append(item)
    return cleaned


def _clean_prior(bullets: list[str]) -> list[str]:
    return [b for b in bullets if b.lower() not in ("none recorded yet.", "working tree: clean")]


def build_summary(
    root: pathlib.Path,
    previous_path: pathlib.Path | None = None,
    read_files: list[str] | None = None,
) -> tuple[str, dict[str, object]]:
    """Construct the structured anchored summary and its metadata."""
    identity = git_identity(root)
    if identity is None:
        raise ValueError("not inside a git repository root")
    branch, sha = identity
    verify = load_tool("verify_summary")
    gates = verify.read_gates(root)
    logs = verify.latest_failure_logs(root, limit=4)
    trail = read_artifact_trail(root)
    working_set = read_working_set(root)
    goal = read_goal(root)
    done_boxes, total_boxes, open_boxes = read_checklist(root)

    handoff_sections = read_markdown_sections(root / HANDOFF_FILE)
    prev_sections = (
        read_markdown_sections(previous_path)
        if previous_path is not None and previous_path.is_file()
        else {}
    )

    verified = merge_unique(
        [b for b in _clean_prior(section_bullets(prev_sections, "Verified"))
         if not b.startswith("Last gate sweep:")],
        section_bullets(handoff_sections, "Verified"),
    )
    decisions = merge_unique(
        _clean_prior(section_bullets(prev_sections, "Decisions")),
        section_bullets(handoff_sections, "Decisions"),
    )
    dead_ends = merge_unique(
        _clean_prior(section_bullets(prev_sections, "Dead ends")),
        section_bullets(handoff_sections, "Dead ends"),
    )
    open_questions = merge_unique(
        _clean_prior(section_bullets(prev_sections, "Open questions")),
        section_bullets(handoff_sections, "Open questions"),
    )
    examined = merge_unique(
        _clean_prior(section_bullets(prev_sections, "Files examined")),
        normalise_paths(read_files or []),
    )
    next_bullets = section_bullets(handoff_sections, "Next step")
    if not next_bullets:
        next_bullets = section_bullets(prev_sections, "Next step")

    passed_gates = [g for g in gates if g["status"] == "PASS"]
    failed_gates = [g for g in gates if g["status"] == "FAIL"]
    skipped_gates = [g for g in gates if g["status"] == "SKIP"]

    lines: list[str] = [
        "# Anchored Session Summary",
        "",
        "## Intent & Branch",
        f"- Branch / commit: `{branch}` @ `{sha}`",
    ]
    if goal:
        lines.append(f"- Goal: {goal}")
    if total_boxes > 0:
        lines.append(f"- Checklist: {done_boxes}/{total_boxes} criteria met")

    lines += ["", "## Verified Evidence"]
    if gates:
        lines.append(
            f"- Last gate sweep: {len(passed_gates)} PASS, {len(failed_gates)} FAIL, "
            f"{len(skipped_gates)} SKIP (`reports/last_gate_summary.txt`)"
        )
    else:
        lines.append("- Last gate sweep: none recorded (never claim done until preflight passes)")
    for item in verified:
        lines.append(f"- {item}")

    lines += ["", "## Active Failures & Restorable Logs"]
    if failed_gates:
        for gate in failed_gates:
            detail = f" - {gate['detail']}" if gate.get("detail") else ""
            lines.append(f"- FAIL `{gate['gate']}`{detail}")
    else:
        lines.append("- Active failing gates: none")
    for log_path in logs:
        lines.append(f"- Restorable log: `{log_path}`")

    lines += ["", "## Artifact Trail"]
    touched_any = False
    for kind in ("created", "modified", "deleted"):
        for path in trail[kind]:
            touched_any = True
            lines.append(f"- {kind}: `{path}`")
    if not touched_any:
        lines.append("- Working tree: clean")
    for entry in working_set[:12]:
        lines.append(f"- symbol: `{entry}`")
    if len(working_set) > 12:
        lines.append(f"- ... +{len(working_set) - 12} more symbol(s) in `git diff`")

    if examined:
        lines += ["", "## Files examined (read-only context)"]
        for path in examined:
            lines.append(f"- {path}")

    lines += ["", "## Decisions"]
    lines += [f"- {item}" for item in decisions] or ["- None recorded yet."]

    lines += ["", "## Dead ends (do not retry)"]
    lines += [f"- {item}" for item in dead_ends] or ["- None recorded yet."]

    if open_questions:
        lines += ["", "## Open questions"]
        lines += [f"- {item}" for item in open_questions]

    lines += ["", "## Next step"]
    if next_bullets:
        lines += [f"- {item}" for item in next_bullets]
    elif open_boxes:
        lines.append(f"- Next unchecked criterion: {open_boxes[0]}")
        first_touched = (trail["modified"] + trail["created"])[:1]
        if first_touched:
            lines.append(f"- Resume in `{first_touched[0]}` to close the criterion above.")
    else:
        first_touched = (trail["modified"] + trail["created"])[:1]
        if first_touched:
            lines.append(f"- Continue editing `{first_touched[0]}` and run `pwsh -File Tools/devloop.ps1`.")
        else:
            lines.append("- Nothing queued; working tree is clean.")

    if len(open_boxes) > 1:
        lines += ["", "## Remaining criteria"]
        lines += [f"- [ ] {item}" for item in open_boxes[1:6]]
        if len(open_boxes) > 6:
            lines.append(f"- ... +{len(open_boxes) - 6} more open criterion(a)")

    text = "\n".join(lines) + "\n"
    meta: dict[str, object] = {
        "branch": branch,
        "sha": sha,
        "failed_gates": len(failed_gates),
        "touched_paths": sum(len(trail[k]) for k in ("created", "modified", "deleted")),
        "decisions": len(decisions),
        "dead_ends": len(dead_ends),
        "open_boxes": len(open_boxes),
        "restorable_logs": len(logs),
    }
    return text, meta


def render_smol_prompt(summary_text: str, output_path: str) -> str:
    """Wrap the anchored summary as a direct instruction block for Cline's `/smol`."""
    header = [
        "Compact this conversation using anchored iterative summarization.",
        "Preserve every section, path, symbol range, failing gate, restorable log path, decision,",
        "dead end and unchecked criterion below verbatim. Drop raw command output, passing test",
        "logs, and exploration chatter. Never promote a FAIL gate or an unchecked `- [ ]` line.",
        f"(Full anchor saved at `{output_path}`.)",
        "",
    ]
    return "\n".join(header) + summary_text


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="Build, merge and verify an anchored iterative compaction summary.",
    )
    parser.add_argument("--root", default="", help="repository root (default: parent of Tools/)")
    parser.add_argument(
        "--merge",
        default="",
        help="previous summary markdown file to preserve decisions, dead ends and examined files from",
    )
    parser.add_argument(
        "--read",
        nargs="*",
        default=[],
        help="read-only files investigated this session to keep in the Files examined section",
    )
    parser.add_argument(
        "--write",
        default="",
        help=f"write the summary to this path (e.g. `{DEFAULT_OUTPUT.as_posix()}`)",
    )
    parser.add_argument(
        "--verify",
        action="store_true",
        help="run Tools/verify_summary.py against the generated summary and fail if REDO",
    )
    parser.add_argument(
        "--smol-prompt",
        action="store_true",
        help="print the summary wrapped as a copy-paste instruction for `/smol`",
    )
    args = parser.parse_args(argv)

    root = pathlib.Path(args.root).resolve() if args.root else TOOLS_DIR.parent
    previous = pathlib.Path(args.merge) if args.merge else None
    if previous is not None and not previous.is_absolute():
        previous = root / previous

    try:
        summary_text, _meta = build_summary(root, previous_path=previous, read_files=list(args.read))
    except ValueError as problem:
        print(f"compact_summary.py: {problem}.", file=sys.stderr)
        return 2

    target_rel = args.write or DEFAULT_OUTPUT.as_posix()
    if args.write:
        out_path = pathlib.Path(args.write)
        if not out_path.is_absolute():
            out_path = root / out_path
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(summary_text, encoding="utf-8")

    if args.smol_prompt:
        print(render_smol_prompt(summary_text, target_rel), end="")
    else:
        print(summary_text, end="")

    if args.verify:
        verify = load_tool("verify_summary")
        changed = verify.read_changed(root)
        if changed is None:
            print("compact_summary.py: git could not verify working tree.", file=sys.stderr)
            return 2
        # Apply the same generated/ephemeral exclusions `read_artifact_trail` uses so regenerated
        # `Docs/` pages, `.uid` sidecars or `HANDOFF.md` edits do not trigger false REDO verdicts.
        judged_changed = [
            p for p in changed
            if p not in ("HANDOFF.md", "PLAN.md")
            and not p.startswith(IGNORED_PREFIXES)
            and not p.endswith(".uid")
        ]
        flat_text = verify.flat(summary_text)
        checks = {
            "recall": verify.probe_recall(
                verify.read_gates(root), flat_text, logs=verify.latest_failure_logs(root)
            ),
            "artifact": verify.probe_artifact(judged_changed, flat_text),
            "continuation": verify.probe_continuation(summary_text),
            "preservation": verify.probe_preservation(root, summary_text),
        }
        failed = [(name, detail) for name, (ok, detail, _) in checks.items() if not ok]
        if failed:
            print("\ncompact_summary verify: REDO", file=sys.stderr)
            for name, detail in failed:
                print(f"  FAIL {name}: {detail}", file=sys.stderr)
            return 1
        print("\ncompact_summary verify: KEPT (4/4 probes passed)", file=sys.stderr)

    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
