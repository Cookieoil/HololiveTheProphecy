#!/usr/bin/env python3
"""A local MCP server that hands a session this repository's own tools as bounded calls.

    python Tools/repo_mcp.py                    # serve MCP over stdio (how the client launches it)
    python Tools/repo_mcp.py --list-tools       # the registry as JSON, for a config or a test
    python Tools/repo_mcp.py --call repo_context '{"argument": "Core/Card.gd"}'
    python Tools/repo_mcp.py --mark-compaction  # a session boundary in the pressure log

Why this exists: `context_pack.py`, `hydrate.py`, `find_refs.py`, `affected_tests.py`,
`review_bundle.py`, `diff_summary.py`, `session_lessons.py`, `gate_stats.py`, `verify_summary.py`,
`transcript_search.py`, `quick_check.ps1`, `run_test.ps1` and `session_context.ps1` answer the
questions a session asks constantly, but reaching one costs a shell invocation, a PowerShell
start-up, a quoting rule and a full stdout - and that ritual is paid again on every turn that runs
one. MCP is the transport the
client already speaks, so one call with a schema replaces it. Every handler below is a thin wrapper
over the script that owns the rule: nothing here re-implements a rule, so a fix to the script is a
fix to the tool. One handler instead reads what `reports/` already holds: a verbose step's whole log
stays on disk, so `repo_log_tail` returns the verdict-shaped lines rather than the file.

The cap is the point, not an afterthought: a result longer than `MAX_RESULT_CHARS` is written
whole to `reports/mcp/<tool>.log` and only its head travels back, so the log stays one read away
while the conversation stays a screen long. `reports/` is gitignored, so a capped result never
becomes a committed artifact.

Three things here follow Anthropic's "Writing effective tools for agents" rather than the shape a
human-facing CLI needs, because the caller is a model: every tool advertises MCP `annotations`
(read-only / destructive / idempotent) so a client can decide what to auto-approve or retry; every
error result ends with a `next:` line naming the recovery, because a bare exit code is a dead end
the model has to re-derive; and the two calls that open a symbol (`repo_context`,
`repo_read_symbol`) append one line to `reports/session_reads.txt`, so a compaction keep-list can
name what has already been read instead of the next turn opening it again.

Standard library only - the rule the rest of `Tools/` follows - because a wrapper that needs an
install step is a wrapper a resumed session cannot count on.

Exit codes: 0 the mode succeeded, 1 the call named no tool or answered with an error.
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
import time

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
ROOT = TOOLS_DIR.parent
SERVER_NAME = "hololive-the-prophecy-repo"
SERVER_VERSION = "1.9.0"
DEFAULT_PROTOCOL = "2025-06-18"
SUPPORTED_PROTOCOLS = ("2024-11-05", "2025-03-26", "2025-06-18")
MAX_RESULT_CHARS = 6000
# One flat ceiling cannot be right for every answer: a search whose whole point is the hit list and
# a pass summary of a green run are different shapes, and one cap for both either truncates a
# verdict or lets a list spend the window. These are the ceilings for the tools measured spending
# the most (a session's own `reports/context_pressure.jsonl`), and every other tool keeps the flat
# `MAX_RESULT_CHARS`. The whole answer still lands in `reports/mcp/<tool>.log`, so lowering a cap
# costs one read, never the output.
RESULT_CAPS: dict[str, int] = {
    "repo_search": 2500,
    "repo_transcript_search": 3000,
    "repo_quick_check": 2500,
    "repo_bg_run": 3000,
    "repo_diagnostics": 3000,
    "repo_gate_ledger": 4000,
    "repo_verify_edits": 4000,
}
# Hits a transcript search prints before the rest becomes a count. The transcript is a wall of
# prose, so the default is half `transcript_search.py`'s own 40: a post-compaction recovery wants
# the one message that answers the question, not every place the word appears.
TRANSCRIPT_HITS = 20
LOG_DIR_RELATIVE = pathlib.PurePosixPath("reports/mcp")
GATE_LEDGER = "reports/last_gate_summary.txt"
SYMBOL_INDEX = "Docs/symbols.tsv"
# The success-path counterpart of the `next:` recovery line: a KEPT summary has finished one job and
# started another, and the card that starts it is one call away rather than a step re-read from the
# workflow prose. Named here so the one place that prints it and the test that pins it agree.
REANCHOR_HINT = 'next: repo_session {"mode":"reanchor"} - paste that card as the first message after /smol'
# The session's read trail: one line per declaration a call has already opened, newest last. It is
# gitignored like every other file under `reports/`, and capped, so a long session can name what it
# has read without the file becoming a log a summary has to carry.
READ_TRAIL = "reports/session_reads.txt"
READ_TRAIL_LIMIT = 20
# The session's own context pressure: one row per tool call with how many characters it returned.
# Context rot is a measured effect - recall degrades as the window fills well before the model's
# hard limit - and a session cannot see its own window. It can see this: the sizes of the answers it
# asked for. Reading it back turns "this thread feels long" into a number on the boot card.
PRESSURE_LOG = "reports/context_pressure.jsonl"
# A gap this long between two calls is a new session, not a long one: the file survives compaction,
# editor restarts and yesterday, so without a boundary the total would only ever grow.
PRESSURE_SESSION_GAP = 6 * 60 * 60
# The second boundary, and the one a long session hits: `/smol` replaces the transcript, so the
# reading before it describes a window that was thrown away. `--mark-compaction` writes this row, and
# `Tools/session_context.ps1 -Reanchor` calls it on the card pasted right after `/smol` - so the
# pressure line restarts at zero instead of warning about a conversation nobody can see any more.
COMPACT_MARKER = "compact"
# Rows kept in the log: generous enough for a full day of one session, bounded so a year of sessions
# cannot grow the file without limit.
PRESSURE_TRIM = 400
PRESSURE_WARN_CHARS = 40_000
PRESSURE_WARN_CALLS = 25

# Every verbose step the tooling runs already writes its whole log under one of these dirs, so a
# failure's evidence exists on disk; `repo_log_tail` reads it back bounded instead of as a file.
CAPTURE_LOG_DIRS = ("reports/cmd-logs", "reports/test-logs", "reports/mcp")
CAPTURE_LOG_SUFFIXES = (".log", ".txt")
MAX_LOG_LISTING = 30
# The real-renderer capture `Tools/snapshot_runner.tscn` writes: one PNG per canonical screen
# plus a manifest. It lives under `reports/` like every other capture, so the shots are gitignored
# and the tool's answer is the only thing that reaches the conversation.
SNAPSHOT_DIR = "reports/ui-snapshots"
SNAPSHOT_MANIFEST = "manifest.json"
SNAPSHOT_SCENE = "res://Tools/snapshot_runner.tscn"
SNAPSHOT_ARG = "--output-dir"
# The failure shapes `Tools/digest.ps1` keeps: a line that names a verdict rather than mood - an
# error, a warning, a conflict, or the `at: SomeCall (res://x.gd:12)` address that makes it fixable.
FAILURE_LINE = re.compile(
    r"(?i)\b(errors?|failed|failure|fatal|invalid|warnings?|cannot|could not|not found|missing"
    r"|conflict|denied|traceback|exception)\b|^\s*at:.*:\d+"
)
ANSI_ESCAPE = re.compile(r"\x1b\[[0-9;]*m")

# The methods a client actually sends. Anything else is answered with -32601 rather than
# silence, because a client waiting on a reply it never gets looks exactly like a crash.
JSONRPC_METHOD_NOT_FOUND = -32601
JSONRPC_INVALID_PARAMS = -32602
JSONRPC_PARSE_ERROR = -32700


class ToolError(ValueError):
    """An argument a handler cannot work with; reported to the caller as `isError`."""


def bounded(name: str, text: str, root: pathlib.Path, reserve: int = 0, cap: int = 0) -> str:
    """The head of a long result, with the whole of it left on disk under `reports/mcp/`.

    `reserve` is room the caller needs *after* the head - the `next:` recovery line of a failed
    call - so the cap cannot cut off the one sentence that says what to do about the failure.
    `cap` is the tool's own ceiling from `RESULT_CAPS`, and zero means the flat `MAX_RESULT_CHARS`.
    """
    budget = max((cap or MAX_RESULT_CHARS) - max(reserve, 0), 1)
    if len(text) <= budget:
        return text
    log = root.joinpath(*LOG_DIR_RELATIVE.parts) / f"{name}.log"
    try:
        log.parent.mkdir(parents=True, exist_ok=True)
        log.write_text(text, encoding="utf-8")
        pointer = f"\n... truncated at {budget} chars; full output: {log.relative_to(root).as_posix()}"
    except OSError:
        # A read-only checkout must not turn a useful answer into an error: the head is
        # still the head, and where the rest went is the only thing lost.
        pointer = f"\n... truncated at {budget} chars; the full output could not be written"
    return text[:budget].rstrip() + pointer


def record_read(root: pathlib.Path, label: str) -> None:
    """One line into `reports/session_reads.txt`: a declaration this session has already opened.

    A compaction keeps the files the tree *changed* and drops the ones the turn *read*, which is
    the artifact half of Factory's compression benchmark: the next turn re-opens a file the
    transcript already covered. Best-effort by design - a read-only checkout, a locked file or a
    missing `reports/` must never turn a useful answer into an error, because the trail is a hint
    for the next summary, not a fact any gate reads. A repeated label moves to the end rather than
    appearing twice, so the tail is the most recently opened and the file cannot grow unbounded.
    Every line break is folded into one space, not just `\\n`: a label carrying `\\r\\n` would
    otherwise read back as two entries, and the trail is read with `splitlines()` in three places.
    """
    cleaned = " ".join(label.split())
    if not cleaned:
        return
    trail = root / READ_TRAIL
    try:
        existing: list[str] = []
        if trail.is_file():
            existing = [line.strip() for line in trail.read_text(encoding="utf-8").splitlines() if line.strip()]
        kept = [line for line in existing if line != cleaned]
        kept.append(cleaned)
        trail.parent.mkdir(parents=True, exist_ok=True)
        trail.write_text("\n".join(kept[-READ_TRAIL_LIMIT:]) + "\n", encoding="utf-8")
    except OSError:
        return


def record_pressure(root: pathlib.Path, tool: str, chars: int) -> None:
    """One row per tool call into `reports/context_pressure.jsonl`: the size of the answer it got.

    Best-effort like every other `reports/` trail - a locked file or a read-only checkout must never
    turn a working call into an error - because this is a hint for the next boot card, not a fact a
    gate reads. The file is trimmed to a bounded tail so a year of sessions cannot grow it without
    limit; the trimming is generous enough to keep a full day of one session.
    """
    row = {"at": int(datetime.datetime.now().timestamp()), "tool": tool, "chars": int(chars)}
    log = root / PRESSURE_LOG
    try:
        existing: list[str] = []
        if log.is_file():
            existing = [line for line in log.read_text(encoding="utf-8").splitlines() if line.strip()]
        kept = [*existing, json.dumps(row)]
        log.parent.mkdir(parents=True, exist_ok=True)
        log.write_text("\n".join(kept[-PRESSURE_TRIM:]) + "\n", encoding="utf-8")
    except OSError:
        return


def read_pressure_log(root: pathlib.Path) -> list[dict[str, object]] | None:
    """Every row in `reports/context_pressure.jsonl`, oldest first; None when absent or unreadable.

    Shared by the window reading and the task reading, so the two can never parse the same file
    differently: they disagree about where the session starts, never about what a row holds.
    """
    log = root / PRESSURE_LOG
    if not log.is_file():
        return None
    rows: list[dict[str, object]] = []
    try:
        for line in log.read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue
            try:
                row = json.loads(line)
            except json.JSONDecodeError:
                continue
            if isinstance(row, dict):
                rows.append(row)
    except OSError:
        return None
    return rows or None


def session_start(stamps: list[int]) -> int | None:
    """The index where the newest session begins, or None when the newest row belongs to an older one.

    A gap wider than `PRESSURE_SESSION_GAP` is a new session (a new day, an editor restart) rather
    than a long one, and the file survives all of them - so without this boundary the total would
    only ever grow. `stamps` is each row's parsed `at`, `-1` where it is unreadable; the walk stops
    at the first row the newest session does not reach back to.
    """
    newest = max(stamps)
    now = int(datetime.datetime.now().timestamp())
    if newest < 0 or now - newest > PRESSURE_SESSION_GAP:
        return None
    start = len(stamps) - 1
    while start > 0 and 0 <= stamps[start] - stamps[start - 1] <= PRESSURE_SESSION_GAP:
        start -= 1
    return start


def pressure_rows(root: pathlib.Path) -> list[dict[str, object]] | None:
    """This session's rows, oldest first, or None when nothing in the log belongs to it.

    Two things start a session and the later one wins: a gap wider than `PRESSURE_SESSION_GAP` (a new
    day, an editor restart) and a `compact` marker (a summary replaced the transcript). The marker is
    what keeps the number honest right after `/smol` - the reading it would otherwise describe is the
    window that was thrown away - so the card restarts instead of repeating a warning nobody can act
    on. None rather than zeros when the log holds nothing, is unreadable, or belongs to an earlier
    session: each of those is "nothing measured", not "nothing spent".
    """
    rows = read_pressure_log(root)
    if rows is None:
        return None
    stamps = [int(row["at"]) if isinstance(row.get("at"), (int, float)) else -1 for row in rows]
    start = session_start(stamps)
    if start is None:
        return None
    for index in range(len(rows) - 1, -1, -1):
        if rows[index].get("tool") == COMPACT_MARKER:
            start = max(start, index + 1)
            break
    session = rows[start:]
    return session or None


def task_pressure_totals(root: pathlib.Path) -> tuple[int, int] | None:
    """This task's spend across every compaction, as `(calls, characters)`; None when unmeasured.

    `pressure_rows` is the *window*: a compaction replaces the transcript, so the reading correctly
    restarts there. The task is not the window - it keeps spending across all of them - so this
    reading starts where the session did and steps over the markers, which is what names the 90k
    already spent after a marker restarted the window at 200 characters (RT-19 in
    `.agents/runbooks/guardrail-redteam-cases.md`).
    """
    rows = read_pressure_log(root)
    if rows is None:
        return None
    stamps = [int(row["at"]) if isinstance(row.get("at"), (int, float)) else -1 for row in rows]
    start = session_start(stamps)
    if start is None:
        return None
    spent = [row for row in rows[start:] if row.get("tool") != COMPACT_MARKER]
    sizes = [int(row["chars"]) for row in spent if isinstance(row.get("chars"), (int, float))]
    if not sizes:
        return None
    return len(sizes), sum(sizes)


def pressure_totals(root: pathlib.Path) -> tuple[int, int, int] | None:
    """This session's output so far as `(calls, characters, size of the newest row)`, or None.

    Only the contiguous tail counts, so the number always describes the session reading it.
    """
    session = pressure_rows(root)
    if session is None:
        return None
    sizes = [int(row["chars"]) for row in session if isinstance(row.get("chars"), (int, float))]
    if not sizes:
        return None
    return len(sizes), sum(sizes), sizes[-1]


def pressure_spenders(root: pathlib.Path, top: int = 2) -> list[tuple[str, int]]:
    """The tools that spent this session's window, biggest first.

    A total says the window is filling; it does not say what filled it, which is the only part a
    reader can act on ("stop opening whole files to read one function"). Empty when nothing was
    measured, so the line it decorates is unchanged on a fresh session.
    """
    session = pressure_rows(root)
    if session is None:
        return []
    totals: dict[str, int] = {}
    for row in session:
        tool = row.get("tool")
        chars = row.get("chars")
        if not isinstance(tool, str) or not isinstance(chars, (int, float)):
            continue
        totals[tool] = totals.get(tool, 0) + int(chars)
    if not totals:
        return []
    ranked = sorted(totals.items(), key=lambda item: (-item[1], item[0]))
    return ranked[: max(top, 1)]


def within_budget(calls: int, chars: int) -> bool:
    """Whether a session's reading is still cheap enough to keep going without compressing."""
    return chars < PRESSURE_WARN_CHARS and calls < PRESSURE_WARN_CALLS


def pressure_line(root: pathlib.Path) -> str:
    """The one line a boot card carries when this session has asked for a lot of output, else ""."""
    measured = pressure_totals(root)
    if measured is None:
        return ""
    calls, total, _ = measured
    lines: list[str] = []
    if not within_budget(calls, total):
        line = (
            f"context: {calls} tool result(s), about {total // 1000}k characters this session - "
            "run /compress before the window fills, not after"
        )
        spenders = pressure_spenders(root)
        if spenders:
            named = ", ".join(f"{tool} {chars // 1000}k" for tool, chars in spenders)
            line = f"{line} - biggest: {named}"
        lines.append(line)
    # The window reading restarts at a compaction, which is right for the transcript that was
    # replaced and wrong for the task, which keeps spending. So the same two ceilings are held
    # against the task too - and printed only when the window is *not* already warning, because a
    # task line that repeats a window line is one more line a reader learns to skip.
    spend = task_pressure_totals(root)
    if not lines and spend is not None and (
        spend[1] >= PRESSURE_WARN_CHARS or spend[0] >= PRESSURE_WARN_CALLS
    ):
        lines.append(
            f"task:   about {spend[1] // 1000}k characters across {spend[0]} tool result(s) since "
            "this task began, though the window restarted at a compaction - compress against the "
            "task, not the window"
        )
    return "\n".join(lines)


def next_step_bullet(note: str) -> str:
    """The first bullet under the note's `## Next step` heading, or `""` when it has none.

    Matched on the heading title rather than the whole line, because the note writes
    `## Next step` and a hand-written section may carry a trailing qualifier.
    """
    inside = False
    for line in note.splitlines():
        stripped = line.strip()
        if stripped.startswith("#"):
            inside = stripped.lstrip("#").strip().lower().startswith("next step")
            continue
        if inside and stripped.startswith("- "):
            return stripped[2:].strip()
    return ""


def session_recitation(root: pathlib.Path) -> str:
    """The session's goal and its next action, restated beside a pressure line.

    Manus's own lesson from running one long agent: context drifts, and re-stating the task inside
    the recency window is what stops a turn solving the wrong sub-problem while the goal sits
    thousands of tokens back. Both halves already exist on disk - `reports/session_intent.txt` holds
    the goal `-Intent` recorded, and `HANDOFF.md` holds the note's next step - so this invents
    nothing and cannot disagree with the cards that read the same two facts. Empty when neither
    exists, which is what keeps the answer of a session that recorded no goal byte-identical.
    """
    parts: list[str] = []
    intent = root / "reports/session_intent.txt"
    try:
        if intent.is_file():
            text = intent.read_text(encoding="utf-8", errors="replace")
            goal = next((line.strip() for line in text.splitlines() if line.strip()), "")
            if goal:
                parts.append(f"goal: {goal[:160]}")
    except OSError:
        pass
    note = root / "HANDOFF.md"
    try:
        if note.is_file():
            step = next_step_bullet(note.read_text(encoding="utf-8", errors="replace"))
            if step:
                parts.append(f"next: {step[:160]}")
    except OSError:
        pass
    return " | ".join(parts)


def pressure_notice(root: pathlib.Path) -> str:
    """One footer line, on the call that *crossed* the budget, and only that one.

    The boot card warns on the next resume, reanchor or compaction card - which a long turn may
    never ask for, while an automatic compaction fires without asking and writes the lossy summary.
    So the crossing is announced where it happens. Only the crossing: the totals include the row
    just recorded, so `total - newest` and `calls - 1` are the same session one call earlier, and a
    budget already spent before this call means the reader has been told. That is why there is no
    marker file to keep in step - a footer repeated on every answer is noise a reader learns to
    skip, and a marker would be one more `reports/` file to go stale.
    """
    measured = pressure_totals(root)
    if measured is None:
        return ""
    calls, total, newest = measured
    if within_budget(calls, total) or not within_budget(calls - 1, total - newest):
        return ""
    line = (
        f"context: {calls} tool result(s), about {total // 1000}k characters this session - "
        "run /compress now, while the transcript still carries the evidence"
    )
    # The recitation rides the same footer: the crossing is the one moment the turn is told its
    # window is filling, and the goal plus the next action are the two facts a long context loses
    # first. Absent when the session recorded neither, so a fresh session's answer is unchanged.
    recital = session_recitation(root)
    return f"{line}\n{recital}" if recital else line


def annotations(title: str, *, read_only: bool, destructive: bool = False, idempotent: bool = True) -> dict[str, object]:
    """The MCP hint block a client reads before it decides to auto-approve or retry a call.

    `openWorldHint` is always false: every tool here answers from the checkout it was started in,
    never from the network. The three other booleans are the ones a client acts on - a read-only
    call is safe to approve in advance, a destructive one is not, and a tool that is not idempotent
    (`repo_task_progress`, whose `add` is not a retry) must not be repeated blindly.
    """
    return {
        "title": title,
        "readOnlyHint": read_only,
        "destructiveHint": destructive,
        "idempotentHint": idempotent,
        "openWorldHint": False,
    }


def python_tool(name: str, *arguments: str) -> list[str]:
    """A sibling `Tools/<name>.py`, run by the interpreter already running this server."""
    return [sys.executable, str(TOOLS_DIR / f"{name}.py"), *arguments]


def shell_tool() -> str:
    """The PowerShell to run a `.ps1` gate with, or `""` where the machine has none."""
    for candidate in ("pwsh", "powershell"):
        found = shutil.which(candidate)
        if found:
            return found
    return ""


def ordered_path(parts: list[str]) -> list[str]:
    """`parts` without the blanks or the repeats, first occurrence winning.

    A `PATH` is resolved left to right, so a directory listed twice buys nothing and a stale
    spelling in front of a fresh one buys the opposite of what a launcher meant. Windows compares
    paths without regard to case, so `C:/Tools` and `c:/tools` are one directory there and the
    first spelling is the one kept.
    """
    seen: set[str] = set()
    ordered: list[str] = []
    for part in parts:
        if not part:
            continue
        key = part.lower() if sys.platform == "win32" else part
        if key in seen:
            continue
        seen.add(key)
        ordered.append(part)
    return ordered


def windows_path_entries() -> list[str]:
    """The `PATH` a Windows host persists in its registry: the directories a launcher may omit.

    A GUI client starts this server with whatever environment its own launcher had, so a `godot`,
    `node` or `deno` installed after that launcher started is on the machine and invisible to every
    child shell - the sweep then reports the tool as absent over a host where it runs. The two
    registry keys are what a new terminal would be handed, so reading them costs one call and needs
    no configuration to lose. Empty off Windows, where there is no such registry to read.
    """
    if sys.platform != "win32":
        return []
    import winreg  # local, because the module exists only on the Windows build

    entries: list[str] = []
    for hive, key, access in (
        (
            winreg.HKEY_LOCAL_MACHINE,
            r"SYSTEM\CurrentControlSet\Control\Session Manager\Environment",
            winreg.KEY_READ | winreg.KEY_WOW64_64KEY,
        ),
        (winreg.HKEY_CURRENT_USER, "Environment", winreg.KEY_READ),
    ):
        try:
            with winreg.OpenKey(hive, key, 0, access) as handle:
                value, _kind = winreg.QueryValueEx(handle, "Path")
        except OSError:
            continue
        if not isinstance(value, str):
            continue
        for part in value.split(";"):
            # `%USERPROFILE%`-style references are expanded here: a child shell resolves them too,
            # but a caller reading this list back would otherwise compare two spellings of one path.
            expanded = os.path.expandvars(part.strip())
            if expanded:
                entries.append(expanded)
    return entries


## The extensions Windows resolves a bare command name against. A launcher that hands a child
## `PATHEXT=.CPL` alone makes `Get-Command node`, `where git` and every gate that spawns `python`
## answer "not found" over a host where each one runs: the executable is on `PATH` and its
## extension is never searched.
WINDOWS_PATHEXT = ".COM;.EXE;.BAT;.CMD;.VBS;.VBE;.JS;.JSE;.WSF;.WSH;.MSC;.CPL"


def restored_pathext(value: str) -> str:
    """`value` with the executable extensions a stripped launcher dropped put back.

    The inherited spellings keep their order and win, because a caller that narrowed `PATHEXT` on
    purpose still means what it said; only the extensions it never mentioned are appended.
    """
    present = [part.strip() for part in value.split(";") if part.strip()]
    seen = {part.upper() for part in present}
    for part in WINDOWS_PATHEXT.split(";"):
        if part.upper() not in seen:
            present.append(part)
            seen.add(part.upper())
    return ";".join(present)


def repaired_executable_resolution(environment: dict[str, str]) -> dict[str, str]:
    """`environment` with a `PATHEXT` that can find a `.exe` and a `ComSpec` that can run a `.cmd`.

    The same stripped launcher that hides a tool from `PATH` also truncates the two variables a
    child resolves it *with*: a harness handing this server `PATHEXT=.CPL` and no `ComSpec`
    (measured on this workspace's Cline host) left every gate answering "node not found" over a
    machine that ran it, and the sweep's own `git` call reported the checkout as "not inside a git
    repository". Both are restored the way `PATH` is - the inherited value wins, the host default
    fills only what it forgot - and every spelling of the two keys is dropped first, for the same
    byte-wise-sort reason documented on `child_environment`.
    """
    inherited = {key.upper(): value for key, value in environment.items()}
    repaired = {
        key: value
        for key, value in environment.items()
        if key.upper() not in ("PATHEXT", "COMSPEC")
    }
    repaired["PATHEXT"] = restored_pathext(inherited.get("PATHEXT", ""))
    system_root = inherited.get("SYSTEMROOT") or inherited.get("WINDIR") or r"C:\WINDOWS"
    repaired["COMSPEC"] = inherited.get("COMSPEC") or system_root.rstrip("\\") + r"\system32\cmd.exe"
    return repaired


def child_environment() -> dict[str, str]:
    """The environment every child shell gets: this server's own interpreter first on `PATH`, UTF-8 on.

    A client launches this server with whatever `PATH` its own launcher had, and that need not contain
    the interpreter running *this* process - so a gate the server spawns can answer "python not found"
    over a tree where every tool runs, which is a false red on the one call made after every edit.
    Prepending the running interpreter's directory is the fix that needs no configuration.

    The same gap hides the *other* tools: a launcher started before `godot`, `node` or `deno` was
    installed hands every child a `PATH` without them, so `repo_bg_run` reads its own sweep as a
    missing tool. The host's persisted entries go after the inherited ones, because an explicit
    `PATH` is the caller's decision and the registry is only what it forgot.

    One `PATH` key, always spelled `PATH`. Windows treats the environment block as case-insensitive
    but sorts it byte-wise, so an inherited `Path` *and* this dict's `PATH` are two entries and the
    one that sorts last wins inside the child - which made a whole toolchain invisible to a `pwsh`
    that a `git`-only shell could see. Every `path` spelling is dropped before the computed one is
    set, so the value this function builds is the one the child resolves. The two variables a child
    resolves an executable *with* get the same repair on Windows - `repaired_executable_resolution`.
    """
    interpreter_dir = str(pathlib.Path(sys.executable).parent)
    inherited = [part for part in os.environ.get("PATH", "").split(os.pathsep) if part]
    ordered = ordered_path([interpreter_dir, *inherited, *windows_path_entries()])
    # A child Python inherits the console code page when its stdout is a pipe, which turns the
    # `—` these tools print into a replacement character before this process ever reads it.
    environment = {key: value for key, value in os.environ.items() if key.upper() != "PATH"}
    environment["PATH"] = os.pathsep.join(ordered)
    environment["PYTHONIOENCODING"] = "utf-8"
    environment["PYTHONUTF8"] = "1"
    if sys.platform == "win32":
        environment = repaired_executable_resolution(environment)
    return environment


def run_code(argv: list[str], root: pathlib.Path, stdin_text: str | None = None) -> tuple[str, int]:
    """One child process as `(text, exit code)`: stdout, then the stderr that explains a failure.

    The code is returned rather than folded into a boolean because one caller's non-zero code is a
    *state*, not a failure: `Tools/bg_run.ps1` answers 3 for a job that is still running.
    """
    if not argv:
        return "the shell this tool needs is not on PATH (pwsh/powershell)", 1
    environment = child_environment()
    try:
        done = subprocess.run(
            argv,
            cwd=str(root),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            check=False,
            input=stdin_text,
            env=environment,
        )
    except (OSError, subprocess.SubprocessError) as failure:
        return f"could not run {argv[0]}: {failure}", 1
    text = done.stdout.rstrip()
    if done.stderr.strip():
        text = f"{text}\n{done.stderr.rstrip()}".strip()
    if not text:
        text = f"(no output; exit code {done.returncode})"
    return text, done.returncode


def run(argv: list[str], root: pathlib.Path, stdin_text: str | None = None) -> tuple[str, bool]:
    """One child process as `(text, is_error)`: stdout, then the stderr that explains a failure."""
    text, code = run_code(argv, root, stdin_text)
    return text, code != 0


def required_text(arguments: dict[str, object], key: str) -> str:
    """A string argument a handler cannot work without."""
    value = arguments.get(key)
    if not isinstance(value, str) or not value.strip():
        raise ToolError(f"`{key}` is required and must be a non-empty string")
    return value.strip()


def optional_limit(
    arguments: dict[str, object],
    default: int,
    key: str = "limit",
    maximum: int = 200,
) -> str:
    """A numeric cap argument, clamped so one call cannot ask for the whole tree.

    `key` because not every tool spells its cap `limit`: `repo_diagnostics` takes `commits`,
    and reading the wrong key answers the default instead of failing - a `{"commits": 400}` call
    that silently replays 15 commits reads as a working tool with a smaller answer, which is the
    one shape a caller has no way to notice.
    """
    value = arguments.get(key, default)
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ToolError(f"`{key}` must be a number")
    return str(min(max(int(value), 1), maximum))


def string_list(arguments: dict[str, object], key: str) -> list[str]:
    """A `key` argument that may be one string or a list of them, as the shell's own shape."""
    value = arguments.get(key)
    if value is None:
        return []
    if isinstance(value, str):
        return [value.strip()] if value.strip() else []
    if isinstance(value, list) and all(isinstance(entry, str) for entry in value):
        return [entry.strip() for entry in value if entry.strip()]
    raise ToolError(f"`{key}` must be a string or a list of strings")


def optional_paths(arguments: dict[str, object]) -> list[str]:
    """A `paths` argument: one changed path or a list of them, in the shell's own shape."""
    return string_list(arguments, "paths")


def handle_context(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`context_pack.py`: the declaration, its doc, its callers and its suites in one block.

    `concise` is the exploration setting: the block keeps the declaration and its suite, and cuts
    the caller and member lists to a handful, because the turn that is *deciding* whether to edit
    the file needs to know it exists and what reaches it, not every line that mentions it. An
    explicit `limit` still wins, so the two are one override rather than two settings. `--root` is
    passed explicitly: the wrapped script defaults to *its own* parent directory, so without it the
    server's `--root` would be silently ignored and every answer would describe this checkout.
    """
    argument = required_text(arguments, "argument")
    default = 4 if arguments.get("concise") is True else 12
    argv = python_tool("context_pack", argument, "--root", str(root), "--limit", optional_limit(arguments, default))
    text, failed = run(argv, root)
    if not failed:
        record_read(root, f"repo_context: {argument}")
    return text, failed


def handle_hydrate(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`hydrate.py`: the whole pre-edit packet (feature rows, rules, ADRs, suites) in one call.

    Stripe's minions hydrating a task deterministically before the first edit is the pattern: the
    five lookups this replaces are five turns of exploration, and each one costs a call, a schema
    and a screen of output. `feature` takes the player's own words, `targets` take symbols or
    paths, and `changed` reads the working-tree diff - at least one, because a packet assembled
    from nothing is not an answer.
    """
    feature = arguments.get("feature")
    if feature is not None and (not isinstance(feature, str) or not feature.strip()):
        raise ToolError("`feature` must be a non-empty string when given")
    targets = string_list(arguments, "targets")
    changed = arguments.get("changed") is True
    if not targets and not changed and feature is None:
        raise ToolError("pass `feature`, `targets` or `changed: true` - a packet needs a target")
    argv = python_tool("hydrate", "--root", str(root))
    # `--limit` is bounded like every other count here, and it comes before the positional targets
    # so a target that begins with a dash is a target rather than an option.
    argv += ["--limit", optional_limit(arguments, 8)]
    if feature is not None:
        argv += ["--feature", feature.strip()]
    if changed:
        argv.append("--changed")
    if arguments.get("json") is True:
        argv.append("--json")
    argv += targets
    text, failed = run(argv, root)
    if not failed:
        label = feature.strip() if isinstance(feature, str) else ", ".join(targets) or "the working-tree diff"
        record_read(root, f"repo_hydrate: {label}")
    return text, failed


def handle_refs(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`find_refs.py`: one line per reference, labelled with the declaration it sits in.

    `--root` is explicit for the same reason it is in `repo_context`: the wrapped script defaults to
    its own parent, so the server's root would otherwise be ignored.
    """
    symbol = required_text(arguments, "symbol")
    argv = python_tool("find_refs", symbol, "--root", str(root), "--limit", optional_limit(arguments, 40))
    return run(argv, root)


def handle_search(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`search_bounded.py`: a regex search capped at `limit` hits, for text the index cannot name.

    `repo_refs` answers "who uses this symbol"; this answers "where does this string appear" - a
    prompt, a JSON key, a TODO - and the cap is what keeps a tree-sized grep out of the window. A
    search that finds nothing is a successful call, because "no matches" is the answer.
    """
    pattern = required_text(arguments, "pattern")
    argv = python_tool("search_bounded", "--limit", optional_limit(arguments, 60))
    for path in optional_paths(arguments):
        argv += ["--path", path]
    if arguments.get("fixed") is True:
        argv.append("--fixed")
    if arguments.get("ignore_case") is True:
        argv.append("--ignore-case")
    # The pattern goes last, behind `--`: searching for `--strict` or `-1` is a question about a file,
    # not an option, and a leading dash would otherwise be refused before the search ever ran.
    argv += ["--", pattern]
    return run(argv, root)


def handle_data_lookup(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`data_lookup.py`: one entry of `Data/json/`, or the ids that match a field, not the file.

    `Data/json/skills.json` is one object per skill and a balance edit touches one of them, so a
    whole-file read buys fourteen entries nobody is changing - the just-in-time half of context
    engineering, where the answer is the narrow question instead of the document that holds it.
    """
    argv = python_tool("data_lookup", "--root", str(root))
    for key in ("file", "entry"):
        value = arguments.get(key)
        if isinstance(value, str) and value.strip():
            argv.append(value.strip())
    where = arguments.get("where")
    if isinstance(where, str) and where.strip():
        argv += ["--where", where.strip()]
    if arguments.get("files") is True:
        argv.append("--files")
    return run(argv, root)


def symbol_rows(root: pathlib.Path) -> list[list[str]]:
    """Every row of `Docs/symbols.tsv` as `[name, kind, location, detail]`, the header skipped."""
    index = root / SYMBOL_INDEX
    if not index.is_file():
        raise ToolError(f"no symbol index at {SYMBOL_INDEX}; generate it (Tools/gen_code_index.gd)")
    rows: list[list[str]] = []
    for line in index.read_text(encoding="utf-8", errors="replace").splitlines():
        if not line or line.startswith("#"):
            continue
        fields = line.split("\t")
        if len(fields) >= 3 and fields[0] and fields[2]:
            rows.append(fields)
    return rows


def symbol_span(location: str) -> tuple[str, int, int]:
    """A `path:start-end` location as `(path, start, end)`, 1-based and inclusive."""
    path, _, span = location.rpartition(":")
    start_text, _, end_text = span.partition("-")
    try:
        start = int(start_text)
        end = int(end_text) if end_text else start
    except ValueError as refusal:
        raise ToolError(f"unreadable symbol range `{location}` in {SYMBOL_INDEX}") from refusal
    if not path or start < 1 or end < start:
        raise ToolError(f"unreadable symbol range `{location}` in {SYMBOL_INDEX}")
    return path, start, end


def handle_read_symbol(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """One symbol's source lines, sliced by `Docs/symbols.tsv` so a whole file is not read for it."""
    name = required_text(arguments, "name")
    wanted = arguments.get("path")
    if wanted is not None and (not isinstance(wanted, str) or not wanted.strip()):
        raise ToolError("`path` must be a non-empty string when given")
    needle = wanted.strip().replace("\\", "/") if isinstance(wanted, str) else ""
    for prefix in ("res://", "./"):
        if needle.startswith(prefix):
            needle = needle[len(prefix):]
    needle = needle.strip("/")
    matches = [row for row in symbol_rows(root) if row[0] == name]
    if needle:
        # A bare filename has to match on a `/` boundary, or `Card.gd` would also select
        # `Scenes/Cards/BattleCard.gd` and answer with the wrong declaration.
        narrowed: list[list[str]] = []
        for row in matches:
            declared = row[2].rpartition(":")[0]
            if declared == needle or declared.endswith("/" + needle):
                narrowed.append(row)
        matches = narrowed
    if not matches:
        where = f" under `{wanted}`" if needle else ""
        raise ToolError(f"no symbol `{name}`{where} in {SYMBOL_INDEX}")
    if len(matches) > 1:
        # A duplicate name is common (600+ rows share one), and returning the first would be a
        # wrong answer that reads like a right one: the candidates are the answer until `path`
        # says which declaration the caller meant.
        lines = [f"{len(matches)} declarations of `{name}`; pass `path` to pick one:"]
        lines += [f"  {row[1]:<8} {row[2]}" for row in matches[:40]]
        if len(matches) > 40:
            lines.append(f"  ... {len(matches) - 40} more")
        return "\n".join(lines), False
    row = matches[0]
    kind, location = row[1], row[2]
    detail = row[3].strip() if len(row) > 3 else ""
    path_text, start, end = symbol_span(location)
    resolved_root = root.resolve()
    source = (root / path_text).resolve()
    if not source.is_relative_to(resolved_root):
        raise ToolError(f"{location} points outside this checkout")
    if not source.is_file():
        raise ToolError(f"{location} names {path_text}, which is not in this checkout")
    source_lines = source.read_text(encoding="utf-8", errors="replace").splitlines()
    if not source_lines:
        raise ToolError(f"{path_text} is empty")
    end = min(len(source_lines), end)
    if end < start:
        raise ToolError(f"{location} is past the end of {path_text} ({len(source_lines)} lines)")
    width = len(str(end))
    body = [f"{number:>{width}}| {source_lines[number - 1]}" for number in range(start, end + 1)]
    header = f"{name} ({kind}) {location}{(' ' + detail) if detail else ''}"
    record_read(root, f"repo_read_symbol: {name} ({location})")
    return "\n".join([header, *body]), False


def handle_affected_tests(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`affected_tests.py`: the suites a diff (or a named set of paths) can break."""
    if arguments.get("staged") is True:
        text, failed = run(python_tool("affected_tests", "--staged"), root)
    else:
        paths = optional_paths(arguments)
        text, failed = run(python_tool("affected_tests", *(["--paths", *paths] if paths else [])), root)
    # An empty list is a real answer - a `.md` edit or an editor tool maps to no suite - but a
    # caller reading an empty result cannot tell it from a tool that printed nothing at all.
    if not failed and text.startswith("(no output"):
        return "no suite reaches this diff: nothing to run (pwsh -File Tools/quick_check.ps1 is that loop)", False
    return text, failed


def handle_review_bundle(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`review_bundle.py`: the diff, its suites, the open checklist and the red gates in one block."""
    argv = python_tool("review_bundle", "--root", str(root))
    paths = optional_paths(arguments)
    if paths:
        # One comma-free list is safe here: argparse's `nargs="*"` consumes every value up to the
        # next `--flag`, so the paths do not have to be comma-joined the way `pwsh -File` needs.
        argv += ["--paths", *paths]
    if arguments.get("staged") is True:
        argv.append("--staged")
    argv += ["--limit", optional_limit(arguments, 20)]
    return run(argv, root)


def handle_quick_check(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`quick_check.ps1`: the one-edit check, scoped to the files just edited."""
    shell = shell_tool()
    if not shell:
        return "quick_check needs PowerShell (pwsh or powershell) on PATH", True
    argv = [shell, "-NoProfile", "-File", str(TOOLS_DIR / "quick_check.ps1")]
    paths = optional_paths(arguments)
    if paths:
        # One comma-joined argument, not one per path: `pwsh -File` binds a `string[]`
        # parameter from a comma-separated value, while a second bare argument becomes an
        # unbound positional and is dropped - a scoped check over one file that said nothing
        # about the three it silently ignored.
        argv += ["-Files", ",".join(paths)]
    if arguments.get("compile") is True:
        argv.append("-Compile")
    if arguments.get("diff") is True:
        argv.append("-Diff")
    return run(argv, root)


def handle_verify_edits(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """The one call that closes the loop after an edit: the scoped lint, the suites, and their run.

    This is the deterministic half of the `PostToolUse` hook a big-company harness runs on every
    edit, rebuilt as a tool because a hook is unproven on this Windows checkout
    (`.agents/adr/0007-session-state-is-a-tool-not-a-hook.md`): the checked paths come from the
    working-tree diff instead of a list the model retypes, so a script it edited is a script this
    saw. `quick_check.ps1 -Changed` is the anti-slop and architecture lint over exactly those
    files; `affected_tests.py` names the gdUnit4 suites the same diff reaches; `run_tests` then
    runs them through `run_test.ps1 -Changed -Digest`, which folds a green multi-suite run into
    one line. The verdict is the whole of `isError`, so a red edit cannot read as a finished one.

    `run_tests` is off by default: the lint and the suite lookup need no engine, so the common
    turn stays cheap, and the engine-backed run is the deliberate opt-in that spends a few seconds.

    `autofix` is on by default, which is the one place this server writes to the tree: Stripe's
    minions shift feedback left precisely so that a mechanical finding is *applied* rather than
    described back to a model, and a repair costs no turn. What it cannot repair stays red below -
    the fixer never decides the verdict.
    """
    shell = shell_tool()
    if not shell:
        return "verify_edits needs PowerShell (pwsh or powershell) on PATH", True

    failed = False
    blocks: list[str] = []

    quick_argv = [shell, "-NoProfile", "-File", str(TOOLS_DIR / "quick_check.ps1"), "-Changed"]
    if arguments.get("autofix") is not False:
        quick_argv.append("-AutoFix")
    quick_text, quick_failed = run(quick_argv, root)
    failed = failed or quick_failed
    blocks += ["## Quick check (the files the diff touches)", quick_text or "(no output)"]

    suite_text, suite_failed = run(python_tool("affected_tests", "--root", str(root)), root)
    # `affected_tests.py` explains an escalated ALL on stderr, which `run` merges in: those lines
    # are a note, not a suite, so they are lifted out before the suite list is read.
    suite_lines = [line.strip() for line in suite_text.splitlines() if line.strip()]
    notes = [line for line in suite_lines if line.startswith("affected_tests:")]
    names = [line for line in suite_lines if not line.startswith("affected_tests:")]
    # `run` stamps a silent command with this sentinel; it is not a suite name.
    names = [name for name in names if not name.startswith("(no output")]
    run_all = "ALL" in names
    has_suites = bool(names) or run_all
    if run_all:
        suite_line = "ALL - the diff reaches every suite (pwsh -File Tools/run_test.ps1 -All)"
    elif names:
        suite_line = ", ".join(names)
    else:
        suite_line = "none - no suite reaches this diff (Tools/quick_check.ps1 is that loop)"
    failed = failed or suite_failed
    blocks += ["## Suites this diff reaches", suite_line, *notes]

    if arguments.get("run_tests") is not True:
        blocks += ["## Tests", "not run (pass run_tests: true to run the affected suites)"]
    elif not has_suites:
        blocks += ["## Tests", "skipped - no suite reaches this diff"]
    else:
        test_argv = [shell, "-NoProfile", "-File", str(TOOLS_DIR / "run_test.ps1"), "-Changed", "-Digest"]
        test_text, test_failed = run(test_argv, root)
        failed = failed or test_failed
        blocks += ["## Tests", test_text or "(no output)"]

    verdict = "FAIL" if failed else "PASS"
    header = f"verify_edits: {verdict} (quick check + affected suites for the working-tree diff)"
    return "\n".join([header, *blocks]), failed


# A poll of a job that is still running *succeeded*, and the code `Tools/bg_run.ps1` uses to say so (3)
# is exactly the one an agent harness renders as a failed tool call. This handler therefore reads the
# code instead of trusting it: 0 and 3 answer `isError: false`, and only a finished FAIL, a LOST runner
# or a usage error is an error result.
BG_RUNNING_CODE = 3
# How long one `wait` holds the call open, and what each transport may ask for. Three budgets meet
# here: a *shell* call dies at 30 s, an MCP client's default tool timeout is 60 s, and a client that
# raises that timeout can afford a call covering a whole sweep. So the default stays inside 60 s, the
# ceiling is only reached by asking for it, and `--call` - the CLI harness, which runs *inside* a
# shell - is pinned to the launcher's own 20 s cap.
BG_WAIT_DEFAULT = 45
BG_WAIT_CEILING = 240
BG_WAIT_CLI_CEILING = 20
# SYNC: the ceiling Tools/bg_run.ps1 prints a verdict past (RT-08); an unbounded hint is the loop.
BG_POLL_CEILING = 5
# One poll spawns a PowerShell, so the slice is also the start-up overhead per poll: it matches
# `Tools/bg_run.ps1`'s own `$waitCap` of 20, the longest wait that launcher accepts without clamping,
# which keeps a 200 s wait at ten polls instead of fourteen.
BG_POLL_SLICE = 20
# A slice below this cannot fit a PowerShell start-up plus the job report, so spawning one spends the
# client's budget to learn nothing the slice before it had not already answered.
BG_MIN_SLICE = 1


def bg_wait_budget(transport: str, arguments: dict[str, object]) -> int:
    """Seconds one `mode=wait` may hold the call open, clamped to what its transport survives."""
    ceiling = BG_WAIT_CLI_CEILING if transport == "cli" else BG_WAIT_CEILING
    return bounded_int(arguments, "wait", min(BG_WAIT_DEFAULT, ceiling), ceiling)


def bg_poll_suffix(transport: str, seconds: int) -> str:
    """The note a poll earns when its transport's cap, not the job, ended it - and only then.

    Naming the cap after a wait the caller chose is noise that also reads as a failure of the tool:
    `{"wait": 2}` came back in two seconds because two seconds were asked for, not because a ceiling
    shortened it, so only a wait that reached the `--call` ceiling says the ceiling is why.
    """
    if transport == "cli" and seconds >= BG_WAIT_CLI_CEILING:
        return f" (a --call wait is capped at {BG_WAIT_CLI_CEILING}s; a shell call dies at 30s)"
    return ""


def bg_answer(text: str, code: int, hint: str = "") -> tuple[str, bool]:
    """A `bg_run.ps1` answer as `(text, failed)`, with a still-running job counting as success."""
    if code == 0:
        return text, False
    if code == BG_RUNNING_CODE:
        return f"{text}\n{hint or 'still running - call mode=wait again, or mode=tail for the log so far'}", False
    return text, True


def bg_next_hint(transport: str, arguments: dict[str, object], poll: int | None = None) -> str:
    """The exact next poll, numbered so that following it cannot repeat the call that printed it.

    A harness stops a turn on the same call repeated five times, and a sweep leaves an agent with
    nothing to do between polls, so the *spelling* of the recovery has to differ: `poll` counts the
    calls and the hint names the next count. The wait is carried over as well, because the budget a
    caller just proved it can hold is the one the next poll should ask for. A launch passes `poll`
    itself, because a launch is not a poll and the first read of its job is still poll 1.

    Past `BG_POLL_CEILING` polls the hint stops being a poll at all. `Tools/bg_run.ps1` learned this
    for the shell path and this is the same ceiling: a job that has not finished after six reads is a
    decision, and a numbered poll it keeps handing back turns the guard's own instruction into the
    loop it was written to stop.
    """
    seconds = bg_wait_budget(transport, arguments)
    jobs = string_list(arguments, "job")
    counted = poll if poll is not None else bounded_int(arguments, "poll", 1, 100000) + 1
    job_part = f',"job":"{jobs[0]}"' if jobs else ""
    if counted > BG_POLL_CEILING + 1:
        return (
            f"verdict: polled {counted - 1} time(s) - stop polling and decide: read the log with "
            f'{{"mode":"tail"{job_part},"lines":25}}, then either give it more time or stop the job'
        )
    return (
        f'next: repo_bg_run {{"mode":"wait"{job_part},"wait":{seconds},"poll":{counted}}}'
        " - still running; the counter keeps that poll from repeating this one"
    )


def bg_launched_job(text: str) -> str:
    """The job id a `mode=run` answer printed, or `""` when the launcher printed none."""
    for line in text.splitlines():
        if line.startswith("bg_run: started "):
            parts = line.split()
            if len(parts) >= 3:
                return parts[2]
    return ""


def handle_bg_run(
    arguments: dict[str, object], root: pathlib.Path, transport: str = "mcp"
) -> tuple[str, bool]:
    """`bg_run.ps1`: launch the command that outlives the shell budget, or read the job back.

    The turn that stopped at a 277 s sweep polled a launcher whose "still running" answer is a
    non-zero exit code, so every poll read as a failed tool call and the harness cut the turn. Two
    things answer it here: a running job is a success, and one call waits far past the 20 s a shell
    slice is allowed - as long as the *client* timeout covers it, which is what `transport` decides.
    """
    mode = required_text(arguments, "mode").lower().replace("-", "_")
    shell = shell_tool()
    if not shell:
        return "bg_run needs PowerShell (pwsh or powershell) on PATH", True
    base = [shell, "-NoProfile", "-File", str(TOOLS_DIR / "bg_run.ps1"), "-Root", str(root)]
    # A job id is optional: the launcher reads the newest running job when it is left out, which is
    # the shape a launch-then-poll turn wants.
    job = string_list(arguments, "job")
    if len(job) > 1:
        raise ToolError("`job` names one job id")
    job_arguments = ["-Job", job[0]] if job else []
    if mode == "run":
        # WHY: a run call with no command was retried 4x, so the refusal carries the JSON to send.
        command = arguments.get("command")
        if not isinstance(command, str) or not command.strip():
            raise ToolError(
                '`command` is required for mode=run, e.g. {"mode":"run","command":"Tools/preflight.ps1 -Summary"} '
                "- a script path and its arguments, not a `pwsh -File` command line"
            )
        # WHY: -Quiet; those poll/status/tail lines spell a shell call an MCP caller cannot type.
        text, code = run_code([*base, *job_arguments, "-Run", command.strip(), "-Quiet"], root)
        if code != 0:
            return text, True
        job_id = bg_launched_job(text)
        if not job_id:
            return text, False
        return f"{text}\n{bg_next_hint(transport, {'job': job_id}, poll=1)}", False
    if mode == "status":
        text, code = run_code([*base, *job_arguments, "-Status", "-Quiet"], root)
        return bg_answer(text, code, bg_next_hint(transport, arguments))
    if mode == "list":
        return run([*base, "-List"], root)
    if mode == "tail":
        lines = bounded_int(arguments, "lines", 25, 400)
        return run([*base, *job_arguments, "-Tail", str(lines)], root)
    if mode != "wait":
        raise ToolError("`mode` must be run, wait, status, tail or list")
    seconds = bg_wait_budget(transport, arguments)
    deadline = time.monotonic() + seconds
    text, code = "", BG_RUNNING_CODE
    while True:
        # The first poll always runs, because it is the only one that can answer `seconds` worth of
        # job. Every later one is skipped when the leftover cannot fit a start-up: `max(1, ...)` on a
        # fraction of a second is what used to spawn one last process past the client's budget.
        if text and deadline - time.monotonic() < BG_MIN_SLICE:
            break
        slice_seconds = min(BG_POLL_SLICE, max(BG_MIN_SLICE, int(deadline - time.monotonic())))
        # WHY: -Quiet; a shell poll hint in an MCP answer names a call the caller cannot type.
        text, code = run_code([*base, *job_arguments, "-Wait", str(slice_seconds), "-Quiet"], root)
        # Anything but RUNNING is final: PASS, FAIL, LOST or a usage error.
        if code != BG_RUNNING_CODE or time.monotonic() >= deadline:
            break
    if code == BG_RUNNING_CODE:
        # The launcher reports its own last slice, which at the tail of a long wait reads as
        # "waited up to 1s" - so the answer states the span the call actually covered.
        text = f"polled about {seconds}s just now{bg_poll_suffix(transport, seconds)}\n{text}"
    return bg_answer(text, code, bg_next_hint(transport, arguments))


def compress_prep_commands(shell: str) -> list[list[str]]:
    """The two commands `compress_prep` runs, in order: the snapshot first, then the keep-list.

    Split out from the handler so the ordering can be pinned without starting a shell - the order
    *is* the safety property (the anchor has to exist before the prompt that replaces the transcript
    is printed), and an ordering bug here is invisible in the output, because both blocks print.
    """
    base = [shell, "-NoProfile", "-File", str(TOOLS_DIR / "session_context.ps1")]
    return [
        # Not `-Quiet`: the snapshot's own line is what says the anchor was written at all.
        [*base, "-Snapshot"],
        [*base, "-SmolPrompt"],
    ]


def compress_prep(root: pathlib.Path) -> tuple[str, bool]:
    """`-Snapshot` and `-SmolPrompt` in one call: the anchor written, then the keep-list to paste.

    The two are one question ("compress now"), so they cost one schema and one round trip. The
    snapshot runs first, because the derived block landing in `HANDOFF.md` before the prompt exists
    is what makes an auto-compaction arriving mid-turn find a note describing the tree it
    interrupted. Either failure ends the call, and neither names `/smol`: a keep-list over an anchor
    that never landed invites a compaction with nothing on disk, and a failed prompt is answered as
    `mode=smol_prompt` alone, because the anchor is already current.
    """
    shell = shell_tool()
    if not shell:
        return "compress_prep needs PowerShell (pwsh or powershell) on PATH", True
    snapshot_command, prompt_command = compress_prep_commands(shell)
    snapshot, snapshot_failed = run(snapshot_command, root)
    if snapshot_failed:
        return (
            "## The anchor did not land, so the keep-list is withheld\n"
            f"{snapshot}\n\n"
            "next: fix the snapshot above, then re-run compress_prep - a compaction is not safe while "
            "the note describes nothing"
        ), True
    prompt, prompt_failed = run(prompt_command, root)
    if prompt_failed:
        return (
            "## The anchor landed, so the note is current - the keep-list did not\n"
            f"{snapshot}\n\n"
            f"{prompt}\n\n"
            "next: fix the keep-list above, then `repo_session` mode=smol_prompt - the anchor is "
            "already on disk, so only the prompt is missing"
        ), True
    blocks = [
        "## The anchor, written before the summary replaces the transcript",
        snapshot,
        "",
        "## The keep-list, to paste when /smol asks what to keep",
        prompt,
        "",
        (
            "next: /smol with that keep-list, then repo_session mode=after_compact to judge the "
            "answer and print the card that resumes"
        ),
    ]
    return "\n".join(blocks), False


def after_compact_commands(shell: str, root: pathlib.Path) -> list[list[str]]:
    """The two commands `after_compact` runs, in order: the five probes, then the card that resumes.

    Split out so the ordering can be pinned without starting a shell. The probe runs first because
    it is the only step that can tell the turn the summary lost evidence, and the card is printed
    either way - a session that has just compacted has to continue even when the check says its
    summary is thin.
    """
    return [
        python_tool("verify_summary", "--root", str(root), "--latest-transcript", "--patch"),
        [shell, "-NoProfile", "-File", str(TOOLS_DIR / "session_context.ps1"), "-Reanchor"],
    ]


def after_compact(root: pathlib.Path) -> tuple[str, bool]:
    """`verify_summary.py` and the post-`/smol` re-anchor card in one call: judge, then resume.

    `/smol` is the step reached closest to the window limit, which is exactly the turn with no
    attention left for the two rituals that follow it - probe the summary, then paste the card. So
    they are one question ("what now"), asked once. The order is the safe one: a REDO has to reach
    the caller *with* the addendum that repairs it, which means the probe cannot be the thing a
    forgotten second call drops.

    A failed probe still prints the card, and returns an error result so the caller cannot read a
    REDO as a green run. The recovery line names the repair rather than a re-run: the addendum is
    already in the answer, and `/smol` writes nowhere but the conversation, so pasting it is the
    cheaper fix than asking for a second summary over a transcript that is already gone.
    """
    shell = shell_tool()
    if not shell:
        return "after_compact needs PowerShell (pwsh or powershell) on PATH", True
    probe_command, card_command = after_compact_commands(shell, root)
    probe, probe_failed = run(probe_command, root)
    card, card_failed = run(card_command, root)
    blocks = [
        "## The five probes, against the summary that just replaced the transcript",
        probe,
        "",
        "## The card, to paste as the first message after /smol",
        card,
    ]
    if not card_failed:
        # The card is `-Reanchor`'s, so it carries this session's reading for the same reason that
        # mode does: `call_tool` withholds the crossing footer from `repo_session` because the card
        # states the number itself, and right after `/smol` is where a session that never marked the
        # compaction needs to see it is still spending.
        reading = pressure_line(root)
        if reading:
            blocks.append(reading)
    if card_failed:
        blocks += [
            "",
            (
                "next: the probe above stands; the card did not - fix it with `repo_session` "
                "mode=reanchor, and the anchor it reads is already on disk"
            ),
        ]
    elif "## Missing evidence addendum" in probe:
        # The addendum is already printed above, and `/smol` writes only into the conversation, so
        # one paste is the repair - re-summarising a transcript that is gone is not.
        blocks += [
            "",
            (
                "next: paste the `## Missing evidence addendum` block above into the summary - that "
                "paste is the repair, and a second /smol over a transcript that is gone is not"
            ),
        ]
    elif probe_failed:
        # A structural miss - the `## Session intent` section dropped, a Next step naming no file -
        # has no line a paste could restore, so the honest repair is the keep-list that produced it.
        blocks += [
            "",
            (
                "next: re-run /smol with the keep-list from `repo_session` mode=compress_prep - the "
                "probe above names no line a paste could restore"
            ),
        ]
    return "\n".join(blocks), probe_failed or card_failed


def handle_transcript_search(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`transcript_search.py`: the conversation the summary replaced, searched instead of re-derived.

    Cursor's *Dynamic context discovery* answers the lossy summary with an index the agent may
    grep: degrade the summary, keep the evidence recoverable. `Tools/transcript_search.py` is that
    reader, and it is the one script a post-`/smol` turn reaches for in a hurry - which is why it
    belongs here rather than behind a shell call with a quoting rule.

    `list` is the mode that answers "is there anything to search at all", because a search over a
    transcript this checkout does not own reads as "no matches" and that is a different fact. A
    `no transcript` answer is a success: nothing was deleted, so there is nothing to recover.
    """
    if arguments.get("list") is True:
        return run(python_tool("transcript_search", "--root", str(root), "--list"), root)
    argv = python_tool("transcript_search", "--root", str(root), required_text(arguments, "pattern"))
    if arguments.get("fixed") is True:
        argv.append("--fixed")
    if arguments.get("ignore_case") is True:
        argv.append("--ignore-case")
    argv += ["--limit", optional_limit(arguments, TRANSCRIPT_HITS)]
    return run(argv, root)


def handle_session(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`session_context.ps1`: the boot card, the compaction keep-list, or one recorded fact.

    `compress_prep` and `after_compact` are the two modes that run more than the script, because
    each answers a single question asked at a single moment - "compress now" before `/smol`, and
    "what now" after it.
    """
    mode = required_text(arguments, "mode").lower().replace("-", "_")
    shell = shell_tool()
    if not shell:
        return "session_context needs PowerShell (pwsh or powershell) on PATH", True
    if mode == "compress_prep":
        return compress_prep(root)
    if mode == "after_compact":
        return after_compact(root)
    argv = [shell, "-NoProfile", "-File", str(TOOLS_DIR / "session_context.ps1")]
    if mode == "resume":
        argv.append("-Resume")
    elif mode == "reanchor":
        # The card pasted *after* `/smol`: the goal, the one next action and the files the turn
        # already read, which a summary keeps for changes and drops for reads.
        argv.append("-Reanchor")
    elif mode == "for_compaction":
        argv.append("-ForCompaction")
    elif mode == "smol_prompt":
        # The instruction `/smol` is handed, not the anchor it reads: a client that asks for the
        # prompt should not have to reconstruct the section skeleton from the read mode.
        argv.append("-SmolPrompt")
    elif mode == "snapshot":
        argv.append("-Snapshot")
    elif mode in ("verify", "decision", "dead_end", "finding"):
        # The four append modes exist for a fact the turn already knows, so an empty entry
        # is a refused call rather than a silently empty bullet. `finding` writes beside the read
        # trail rather than into the note: it is what a read already answered, and the trail is
        # the list a compaction drops.
        flag = {"verify": "-Verify", "decision": "-Decision", "dead_end": "-DeadEnd", "finding": "-Finding"}[mode]
        # Bound as `-Flag:value`, not `-Flag value`: `pwsh -File` re-parses a separate argument as a
        # parameter when it opens with `-`, so an entry reading `-Resume is the boot card` was refused
        # as a missing argument for the flag itself. The colon form is one token and cannot be one.
        argv.append(f"{flag}:{required_text(arguments, 'entry')}")
    elif mode == "intent":
        # The session's one-line goal, recorded once so every later keep-list states it: a
        # compaction that keeps every path but forgets the goal resumes in the wrong direction.
        argv.append(f"-Intent:{required_text(arguments, 'entry')}")
    else:
        raise ToolError(
            "`mode` must be resume, reanchor, after_compact, for_compaction, smol_prompt, snapshot, "
            "compress_prep, verify, decision, dead_end, finding or intent"
        )
    text, failed = run(argv, root)
    # The three card modes also say how much output the session has already taken in: the window
    # cannot be seen from inside, but the sizes of the answers it asked for can, and that is the
    # difference between compressing early and summarising late. `reanchor` is the post-`/smol` card,
    # which is exactly where a session that has just compacted needs to know it is still spending.
    if mode in ("resume", "reanchor", "for_compaction") and not failed:
        hint = pressure_line(root)
        if hint:
            text = f"{text}\n{hint}"
    return text, failed


def required_id(arguments: dict[str, object], key: str) -> int:
    """A positive integer task id, refused rather than coerced: `1.5` must not silently become `1`.

    A bool is an `int` subclass in Python and `0` is falsy in the tool it feeds, so both are refused
    here where the message can say what was wrong instead of a downstream usage error.
    """
    value = arguments.get(key)
    if isinstance(value, bool) or not isinstance(value, int) or value < 1:
        raise ToolError(f"`{key}` is required and must be a positive integer")
    return value


def handle_task_progress(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`task_progress.py`: the verification-gated task list - read it, or add/run/remove one task.

    A `run` whose check fails is an error result, because the whole point of the list is that a task
    reaches done by a passing command and a caller must not read a red check as a green one.
    """
    mode = required_text(arguments, "mode").lower().replace("-", "_")
    argv = python_tool("task_progress", "--root", str(root))
    if mode == "open":
        argv.append("--open")
    elif mode == "list":
        argv.append("--list")
    elif mode == "json":
        argv.append("--json")
    elif mode == "add":
        argv += ["--add", required_text(arguments, "description")]
        check_command = arguments.get("check")
        if check_command is not None:
            if not isinstance(check_command, str):
                raise ToolError("`check` must be a string when given")
            if check_command.strip():
                argv += ["--check", check_command.strip()]
    elif mode == "run":
        argv += ["--run", str(required_id(arguments, "id"))]
    elif mode == "remove":
        argv += ["--remove", str(required_id(arguments, "id"))]
    else:
        raise ToolError("`mode` must be open, list, json, add, run or remove")
    return run(argv, root)


def handle_verify_summary(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`verify_summary.py`: the five compaction probes, against a summary handed in or on disk.

    Two sources, chosen by who is holding the summary. A caller that already has it as a string - a
    subagent, a script, a client that kept its own copy - passes it on stdin (`--summary -`); a
    single session does not, because `/smol` writes its answer into the conversation and nowhere
    else. That is what the clipboard round trip existed for, and the check it feeds is the one most
    often skipped: it is run closest to the window limit, which is exactly the turn with no attention
    left for a copy-paste. So the default reads the answer back out of the client's own task
    transcript instead, and `task_dir` names one when the newest is not the session's.

    A KEPT verdict ends with the next call as well as a REDO does: the summary passing means the
    session resumes, and the card that resumes it is one tool name away - so the success path names
    it instead of leaving the turn to reconstruct the re-anchor out of the workflow prose.
    """
    summary = arguments.get("summary")
    task_dir = arguments.get("task_dir")
    argv = python_tool("verify_summary", "--root", str(root))
    # An empty stdin, not an inherited one: the child must never be left reading the server's own
    # JSON-RPC pipe, which is what `input=None` would do when it did decide to read a line.
    stdin_text = ""
    if isinstance(summary, str) and summary.strip():
        argv += ["--summary", "-"]
        stdin_text = summary
    else:
        argv.append("--latest-transcript")
        if isinstance(task_dir, str) and task_dir.strip():
            argv += ["--task-dir", task_dir]
    if arguments.get("patch") is True:
        argv.append("--patch")
    text, failed = run(argv, root, stdin_text=stdin_text)
    if not failed:
        text = f"{text}\n{REANCHOR_HINT}"
    return text, failed


def handle_gate_ledger(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """The last sweep's ledger, read in-process: the verdicts and only the failing lines."""
    ledger = root / GATE_LEDGER
    if not ledger.is_file():
        return f"no gate sweep recorded yet ({GATE_LEDGER} is written by Tools/preflight.ps1)", True
    header: list[str] = []
    verdicts: list[str] = []
    failed: list[str] = []
    skipped: list[str] = []
    for line in ledger.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith("#"):
            header.append(line.lstrip("# ").strip())
            continue
        fields = line.split("\t")
        if len(fields) < 2:
            continue
        verdicts.append(f"{fields[0]:4}  {fields[1]}")
        detail = fields[2].strip() if len(fields) > 2 else ""
        if not detail:
            continue
        # A SKIP is this machine missing a tool, not a red gate: printing both under one
        # `failing lines:` heading teaches a reader to distrust the heading.
        if fields[0] == "FAIL":
            failed.append(f"  {fields[1]}: {detail}")
        elif fields[0] != "PASS":
            skipped.append(f"  {fields[1]}: {detail}")
    if not verdicts:
        return f"{GATE_LEDGER} holds no verdict lines", True
    limit = int(optional_limit(arguments, 30))
    lines = header[:1] + verdicts[:limit]
    if len(verdicts) > limit:
        lines.append(f"  ... {len(verdicts) - limit} more verdict line(s)")
    if failed:
        lines += ["", "failing lines:"] + failed[:limit]
    if skipped:
        lines += ["", "skipped (tool absent here; CI runs it):"] + skipped[:limit]
    # A SKIP is "this machine has no shellcheck", which is reported but is not a red gate:
    # turning it into `isError` would teach a caller to ignore this tool's error flag.
    return "\n".join(lines), bool(failed)


def handle_diff_summary(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`diff_summary.py`: the change as files, counts and the declarations each one touched.

    The question a diff answers - which files, how much, which symbols moved - fits a screen, so
    this is the call that keeps a 400-line dump out of the window before a commit or a review.
    """
    argv = python_tool("diff_summary", "--root", str(root))
    if arguments.get("staged") is True:
        argv.append("--staged")
    if arguments.get("json") is True:
        argv.append("--json")
    argv += ["--limit", optional_limit(arguments, 30)]
    return run(argv, root)


def handle_session_lessons(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`session_lessons.py`: what recurs in the handoff's dead ends and decisions, ranked.

    Read-only on purpose: `--archive` copies the live note into the store, and a write that happens
    unasked is the one thing a session should have to mean - the handoff skill runs it deliberately.
    """
    mode = required_text(arguments, "mode").lower().replace("-", "_")
    if mode not in ("report", "json"):
        raise ToolError("`mode` must be report or json (`--archive` is a deliberate step, not a call)")
    argv = python_tool("session_lessons", "--root", str(root), "--report", "--limit", optional_limit(arguments, 12))
    if mode == "json":
        argv.append("--json")
    return run(argv, root)


def handle_retro_stats(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`gate_stats.py` and `verify_summary.py --stats` in one block - the numbers a retro acts on.

    Which gate fails most often, and which compaction probe keeps losing evidence: a probe that
    fails more than half the runs means the `-SmolPrompt` keep-list needs fixing, not the summary.
    Two independent readings share one call, so one having no history yet is not a red gate: the
    result is an error only when both answers failed.
    """
    limit = optional_limit(arguments, 12)
    gates, gates_failed = run(python_tool("gate_stats", "--root", str(root), "--limit", limit), root)
    probes, probes_failed = run(python_tool("verify_summary", "--stats", "--root", str(root)), root)
    blocks = [
        "## Gates (which one fails, which one the inner loop waits on)",
        gates,
        "",
        "## Compaction probes (which one keeps losing evidence)",
        probes,
    ]
    return "\n".join(blocks), gates_failed and probes_failed


def handle_eval_workflow(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`eval_workflow.py` in one block: is the *workflow* healthy, scored against its own evidence.

    Four checks - the suite picker's silent-empty direction, the compaction probes, the steering
    budget, and gate flakiness over the recent window - so a regression in the harness is a
    verdict instead of a hunch. Read-only, and it never judges a stale record against HEAD.
    """
    commits = optional_limit(arguments, 15, key="commits", maximum=500)
    argv = python_tool("eval_workflow", "--root", str(root), "--commits", commits)
    if arguments.get("json"):
        argv.append("--json")
    return run(argv, root)


DIAGNOSTIC_MODES = ("lessons", "retro", "workflow")
# The keys each mode actually reads. One tool's schema declares all four, so a client validating it
# can send any of them with any `mode` - and forwarding them all would answer
# `{"mode": "lessons", "commits": 3}` with the *default* depth, which a caller reads as an argument
# the call honoured. So a key the chosen mode does not read is refused by name instead. `workflow`
# has no `limit` (its depth is `commits`) and `retro` has no `json` (its block is prose a human reads
# beside the numbers).
DIAGNOSTIC_ARGUMENTS: dict[str, frozenset[str]] = {
    "lessons": frozenset({"limit", "json"}),
    "retro": frozenset({"limit"}),
    "workflow": frozenset({"commits", "json"}),
}


def handle_diagnostics(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """One call for the three questions a session asks about itself, chosen by `mode`.

    What recurs in the handoff, what fails often enough to fix, and whether the workflow itself
    regressed are one subject - this harness judging its own evidence - yet three tools would each
    pay their schema on every request for a question asked once a session, and two of them take no
    argument beyond a limit. So they are one tool with a `mode`, the shape `repo_session` already
    uses. Each mode delegates to the handler that owns its rule, so a fix to `Tools/gate_stats.py`
    is still a fix to the answer, and `--archive` stays a deliberate CLI step rather than a call.
    """
    mode = required_text(arguments, "mode").lower().replace("-", "_")
    if mode not in DIAGNOSTIC_MODES:
        raise ToolError(
            f"`mode` must be one of {', '.join(DIAGNOSTIC_MODES)} "
            "(archiving a note is a deliberate CLI step - `python Tools/session_lessons.py --archive` - never a call)"
        )
    # Only the keys the chosen mode reads are forwarded, and a key it does not read is refused by
    # name: see `DIAGNOSTIC_ARGUMENTS` for why an ignored argument is worse than a rejected one.
    understood = DIAGNOSTIC_ARGUMENTS[mode]
    stray = sorted(key for key in arguments if key != "mode" and key not in understood)
    if stray:
        named = ", ".join(f"`{key}`" for key in stray)
        takes = ", ".join(f"`{key}`" for key in sorted(understood))
        raise ToolError(
            f"`mode` {mode} does not read {named}; it takes {takes} - an argument a mode ignores "
            "would read as one it honoured"
        )
    forwarded: dict[str, object] = {key: arguments[key] for key in sorted(understood) if key in arguments}
    if mode == "lessons":
        return handle_session_lessons({**forwarded, "mode": "json" if forwarded.get("json") is True else "report"}, root)
    if mode == "retro":
        return handle_retro_stats(forwarded, root)
    return handle_eval_workflow(forwarded, root)


def capture_logs(root: pathlib.Path) -> list[pathlib.Path]:
    """Every capture log under `CAPTURE_LOG_DIRS`, newest first by modification time."""
    resolved_root = root.resolve()
    found: list[pathlib.Path] = []
    for directory in CAPTURE_LOG_DIRS:
        base = resolved_root.joinpath(*directory.split("/"))
        if not base.is_dir():
            continue
        for entry in base.rglob("*"):
            if entry.is_file() and entry.suffix.lower() in CAPTURE_LOG_SUFFIXES:
                found.append(entry)
    return sorted(found, key=lambda path: path.stat().st_mtime, reverse=True)


def resolve_capture_log(root: pathlib.Path, needle: str) -> pathlib.Path:
    """A capture log the caller named: a file under `reports/`, or a bare filename in the log dirs."""
    cleaned = needle.replace("\\", "/")
    for prefix in ("res://", "./"):
        if cleaned.startswith(prefix):
            cleaned = cleaned[len(prefix):]
    resolved_root = root.resolve()
    reports = (resolved_root / "reports").resolve()
    # Judge the name as given: an absolute path, or one that steps out with `..`, already escapes,
    # so stripping a leading slash first would turn `/tmp/x.log` into a relative miss on POSIX.
    direct = pathlib.Path(cleaned)
    if not direct.is_absolute():
        direct = resolved_root / cleaned
    direct = direct.resolve()
    if direct.is_file():
        if not direct.is_relative_to(resolved_root):
            raise ToolError(f"`{needle}` is outside this checkout")
        if not direct.is_relative_to(reports):
            raise ToolError(f"`{needle}` is not a capture log under reports/")
        return direct
    bare = cleaned.strip("/")
    matches = [
        path for path in capture_logs(root)
        if path.name == bare or path.relative_to(resolved_root).as_posix().endswith("/" + bare)
    ]
    if not matches:
        raise ToolError(f"no log matches `{needle}`; omit `log` to list the logs available")
    if len(matches) > 1:
        listing = "\n".join(f"  {path.relative_to(resolved_root).as_posix()}" for path in matches[:MAX_LOG_LISTING])
        raise ToolError(f"{len(matches)} logs match `{needle}`; name one fully:\n{listing}")
    return matches[0]


def bounded_int(arguments: dict[str, object], key: str, default: int, ceiling: int) -> int:
    """A numeric argument clamped to `[1, ceiling]`, so one call cannot ask for a whole dump."""
    value = arguments.get(key, default)
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ToolError(f"`{key}` must be a number")
    return min(max(int(value), 1), ceiling)


def log_listing(root: pathlib.Path) -> str:
    """The capture logs `reports/` holds, newest first: the answer to `repo_log_tail` with no log."""
    files = capture_logs(root)
    resolved_root = root.resolve()
    if not files:
        return (
            "no capture logs yet: reports/cmd-logs (Tools/digest.ps1), reports/test-logs "
            "(Tools/run_test.ps1) and reports/mcp (this server's cap) are empty. Run a gate or a "
            "command through digest.ps1 to produce one."
        )
    lines = [f"log_tail: {len(files)} capture log(s), newest first (pass `log` to read one)"]
    for path in files[:MAX_LOG_LISTING]:
        stat = path.stat()
        when = datetime.datetime.fromtimestamp(stat.st_mtime).isoformat(timespec="minutes")
        lines.append(f"  {when}  {stat.st_size:>8} B  {path.relative_to(resolved_root).as_posix()}")
    if len(files) > MAX_LOG_LISTING:
        lines.append(f"  ... {len(files) - MAX_LOG_LISTING} older log(s)")
    return "\n".join(lines)


def handle_log_tail(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`reports/` capture logs: the failure-shaped lines and the tail, never the whole file.

    `digest.ps1`, `run_test.ps1` and this server's own cap each write the whole of a verbose run
    under `reports/`, so the evidence is already on disk. Reading it straight back into the
    conversation is the context rot the cap exists to prevent: this returns the lines that carry a
    verdict and leaves the rest one named read away. With no `log`, it lists what is there.
    """
    needle = arguments.get("log")
    if needle is None or (isinstance(needle, str) and not needle.strip()):
        return log_listing(root), False
    if not isinstance(needle, str):
        raise ToolError("`log` must be a string when given")
    path = resolve_capture_log(root, needle.strip())
    keep = arguments.get("keep")
    if keep is not None and (not isinstance(keep, str) or not keep.strip()):
        raise ToolError("`keep` must be a non-empty regex string when given")
    try:
        pattern = re.compile(keep) if isinstance(keep, str) else FAILURE_LINE
    except re.error as refusal:
        raise ToolError(f"`keep` is not a valid regex: {refusal}") from refusal
    max_lines = bounded_int(arguments, "max", 40, 500)
    tail_lines = bounded_int(arguments, "tail", 12, 200)
    resolved_root = root.resolve()
    try:
        raw = path.read_text(encoding="utf-8", errors="replace")
    except OSError as failure:
        raise ToolError(f"could not read {path.relative_to(resolved_root).as_posix()}: {failure}") from failure
    lines = [ANSI_ESCAPE.sub("", line) for line in raw.splitlines()]
    while lines and lines[-1] == "":
        lines.pop()
    relative = path.relative_to(resolved_root).as_posix()
    if not lines:
        return f"log_tail: {relative} is empty", False
    matched = [line for line in lines if pattern.search(line)]
    blocks = [f"log_tail: {relative} ({len(lines)} line(s))"]
    if matched:
        blocks += matched[:max_lines]
        if len(matched) > max_lines:
            blocks.append(f"... {len(matched) - max_lines} more matching line(s) in the full log")
    else:
        # A log with no verdict-shaped line is still evidence, and its tail is the only clue there is.
        shown = lines[-tail_lines:]
        blocks.append(f"(no line matches the keep pattern; last {len(shown)} line(s))")
        blocks += shown
    blocks.append(f"{len(matched)} matching | {len(lines)} line(s) | {relative}")
    return "\n".join(blocks), False


def optional_label(arguments: dict[str, object], key: str) -> str:
    """A capture subdirectory name: one path segment, never a route out of `reports/`."""
    value = arguments.get(key)
    if value is None:
        return ""
    if not isinstance(value, str) or not value.strip():
        raise ToolError(f"`{key}` must be a non-empty string when given")
    cleaned = value.strip()
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]{0,39}", cleaned):
        raise ToolError(
            f"`{key}` must be one path segment (letters, digits, dot, dash, underscore), got `{cleaned}`"
        )
    return cleaned


def handle_ui_snapshot(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`Tools/snapshot_runner.tscn`: render the canonical screens and name the PNGs to look at.

    Every headless gate runs the dummy renderer, which rasterises nothing, so a margin, a clipped
    label or a shader regression passes all of them and reaches a player. This runs the real
    OpenGL renderer on a fixed clock and a fixed seed - two captures of the same code are
    comparable - then lists the shots so the caller opens one instead of inferring the layout
    from the control tree. `compare_to` hands the pair to `compare_snapshots.py` and returns its
    per-screen table, which is the proof a refactor moved nothing. A run writes its own manifest,
    so the one an earlier run left behind is cleared first - a run that dies before its first shot
    must not be answered with another run's shots. It starts the engine, so it is the one
    expensive call among the cheap ones.
    """
    runner = root / "Tools" / "run_godot.ps1"
    if not runner.is_file():
        raise ToolError(f"no Tools/run_godot.ps1 under {root}; the capture needs this checkout's runner")
    label = optional_label(arguments, "label")
    compare_to = optional_label(arguments, "compare_to")
    if compare_to and not label:
        raise ToolError("`compare_to` needs a `label`, so the two captures are not the same directory")
    if label and compare_to.casefold() == label.casefold():
        raise ToolError(
            f"`compare_to` must name an earlier capture, not `label` itself: `{label}` diffed "
            "against itself always reads 0 changed pixels"
        )
    target = f"{SNAPSHOT_DIR}/{label}" if label else SNAPSHOT_DIR
    manifest = root.joinpath(*target.split("/")) / SNAPSHOT_MANIFEST
    try:
        manifest.unlink()
    except FileNotFoundError:
        pass
    except OSError as failure:
        raise ToolError(
            f"could not clear the earlier capture at {target}/{SNAPSHOT_MANIFEST}: {failure}"
        ) from failure
    engine = [
        shell_tool(),
        "-NoProfile",
        "-File",
        str(runner),
        "--audio-driver",
        "Dummy",
        "--position",
        "-4000,-4000",
        "--fixed-fps",
        "60",
        "--path",
        ".",
        SNAPSHOT_SCENE,
    ]
    if label:
        engine += ["--", SNAPSHOT_ARG, f"res://{target}"]
    text, failed = run(engine, root)
    try:
        # `utf-8-sig` so a manifest written by a tool that prefixes a byte-order mark still reads
        # as a capture rather than as a run that never finished.
        parsed = json.loads(manifest.read_text(encoding="utf-8-sig"))
    except (OSError, json.JSONDecodeError):
        parsed = None
    if not isinstance(parsed, dict):
        # No manifest means the runner died before its first shot; the engine's own lines are the
        # only clue, and a green answer here would be the exact blindness the tool exists to end.
        return "\n".join([
            f"ui_snapshot: {target} has no readable {SNAPSHOT_MANIFEST}; the capture did not finish",
            text[-1200:],
        ]), True
    raw_shots = parsed.get("shots")
    shots = [shot for shot in (raw_shots if isinstance(raw_shots, list) else []) if isinstance(shot, dict)]
    raw_failures = parsed.get("failures")
    failures = raw_failures if isinstance(raw_failures, list) else []
    window = parsed.get("window")
    size = f" at {window.get('width')}x{window.get('height')}" if isinstance(window, dict) else ""
    limit = bounded_int(arguments, "limit", 20, 40)
    pairs: list[tuple[str, dict[str, object]]] = []
    for shot in shots[:limit]:
        name = shot.get("file")
        if isinstance(name, str) and name:
            pairs.append((f"{target}/{name}", shot))
    blocks = [f"ui_snapshot: {len(shots)} shot(s) in {target}{size} (seed {parsed.get('seed')})"]
    blocks += [f"  {path} ({shot.get('bytes')} B)" for path, shot in pairs]
    if len(shots) > limit:
        blocks.append(f"  ... {len(shots) - limit} more shot(s) in {target}/{SNAPSHOT_MANIFEST}")
    blocks += [f"  FAILED: {failure}" for failure in failures]
    blocks.append(f"manifest: {target}/{SNAPSHOT_MANIFEST}")
    if pairs:
        blocks.append(f"look: open one with read_files - start at {pairs[0][0]}")
    if compare_to:
        before = f"{SNAPSHOT_DIR}/{compare_to}"
        table, differed = run(python_tool("compare_snapshots", "--before", before, "--after", target), root)
        blocks.append(f"## Pixel diff vs {before}")
        blocks.append(table)
        if failed or failures:
            blocks.append(text[-1200:])
        # A diff is not a verdict on the capture: two runs can agree pixel for pixel and still be
        # blank, so a shot the manifest refused stays red even when nothing moved.
        return "\n".join(blocks), failed or bool(failures) or differed
    if failed or failures:
        blocks.append(text[-1200:])
        return "\n".join(blocks), True
    return "\n".join(blocks), False


# The animation capture a `record` step writes: one trace row per frame plus a downscaled PNG
# per stride, under `reports/anim/records/<name>`. `Tools/analyze_anim.py` reads both back.
RECORD_DIR = "reports/anim"
RECORD_SCENE = "res://Tools/playtest_runner.tscn"
RECORD_MANIFEST = "manifest.json"
# Ten seconds is longer than any shipped gesture, and a stride of 30 is the coarsest a filmstrip
# can be sampled at before the frames a pop happens between are simply not in it.
RECORD_MAX_FRAMES = 600
RECORD_MAX_STRIDE = 30


def record_scenario(arguments: dict[str, object], name: str, frames: int, stride: int) -> list[str]:
    """The scenario lines: the caller's setup, then a `record` step unless it wrote its own."""
    actions = arguments.get("actions")
    if actions is not None and not isinstance(actions, str):
        raise ToolError("`actions` must be a string of playtest steps, one per line")
    lines = [line for line in (actions or "").splitlines() if line.strip()]
    if any(line.split()[0] == "record" for line in lines if line.split()):
        return lines
    step = f"record {name} {frames} stride={stride}"
    watch = string_list(arguments, "watch")
    if watch:
        step += " watch=" + ",".join(watch)
    return [*lines, step]


def record_flags(arguments: dict[str, object]) -> list[str]:
    """The `--flag` values this capture was asked for, refused here when one is not an assignment.

    The runner validates them again - it is what actually applies them - but a capture starts an
    engine, so the typo that would spend a boot to name itself is caught before the boot.
    """
    flags = string_list(arguments, "flags")
    broken = [flag for flag in flags if "=" not in flag]
    if broken:
        raise ToolError(
            f"`flags` entries are name=true|false, got {', '.join(broken)} - e.g. "
            "`battle_parallax_stage=false`"
        )
    return flags


def record_directory(root: pathlib.Path, location: str) -> pathlib.Path | None:
    """A manifest `dir` (`res://reports/anim/records/x`) as a path inside this checkout."""
    relative = location[len("res://"):] if location.startswith("res://") else location
    candidate = root.joinpath(*[part for part in relative.split("/") if part])
    return candidate if candidate.is_dir() else None


def handle_record_anim(arguments: dict[str, object], root: pathlib.Path) -> tuple[str, bool]:
    """`playtest_runner.tscn` + `analyze_anim.py`: record an animation and say what broke in it.

    Watching a clip answers *that* something popped; it cannot say which frame, how far, or
    whether a Spine clip was even advancing. So the record is a trace - one row per frame per
    watched target - and the answer is `analyze_anim.py`'s findings table, which names the frame
    and the measured delta. The PNGs it also writes are tiled into one labelled `filmstrip.png`,
    so the visual proof costs one image instead of thirty and a text-only caller can act on the
    table alone.

    `actions` is the setup the animation needs (`click #EndTurnButton`); the record step is
    appended unless the caller wrote one, so the common call is one argument. The earlier run's
    manifest is cleared first: a run that dies before its first frame must not be answered with
    the previous run's records. It starts the engine, and `--fixed-fps 60` is what makes its
    frame numbers repeatable.
    """
    runner = root / "Tools" / "run_godot.ps1"
    if not runner.is_file():
        raise ToolError(f"no Tools/run_godot.ps1 under {root}; the capture needs this checkout's runner")
    name = optional_label(arguments, "name") or "anim"
    frames = bounded_int(arguments, "frames", 90, RECORD_MAX_FRAMES)
    stride = bounded_int(arguments, "stride", 3, RECORD_MAX_STRIDE)
    lines = record_scenario(arguments, name, frames, stride)
    scenario = root / RECORD_DIR / "scenarios" / f"{name}.txt"
    scenario.parent.mkdir(parents=True, exist_ok=True)
    scenario.write_text("\n".join(lines) + "\n", encoding="utf-8")
    manifest = root / RECORD_DIR / RECORD_MANIFEST
    try:
        manifest.unlink()
    except FileNotFoundError:
        pass
    except OSError as failure:
        raise ToolError(
            f"could not clear the earlier run at {RECORD_DIR}/{RECORD_MANIFEST}: {failure}"
        ) from failure
    engine = [
        shell_tool(),
        "-NoProfile",
        "-File",
        str(runner),
        "--audio-driver",
        "Dummy",
        "--position",
        "-4000,-4000",
        "--fixed-fps",
        "60",
        "--path",
        ".",
        RECORD_SCENE,
        "--",
        "--scenario",
        str(scenario),
        "--output-dir",
        f"res://{RECORD_DIR}",
    ]
    engine += [item for flag in record_flags(arguments) for item in ("--flag", flag)]
    text, engine_failed = run(engine, root)
    try:
        parsed = json.loads(manifest.read_text(encoding="utf-8-sig"))
    except (OSError, json.JSONDecodeError):
        parsed = None
    if not isinstance(parsed, dict):
        # No manifest: the runner died before its last step, and the engine's own lines are the
        # only clue. A green answer here would be the exact blindness this tool exists to end.
        return "\n".join([
            f"record_anim: {RECORD_DIR} has no readable {RECORD_MANIFEST}; the run did not finish",
            text[-1200:],
        ]), True
    raw_records = parsed.get("records")
    records = [entry for entry in (raw_records if isinstance(raw_records, list) else [])
               if isinstance(entry, dict)]
    if not records:
        failures = [str(failure) for failure in (parsed.get("failures") or [])]
        return "\n".join([
            "record_anim: the scenario ran but recorded nothing - no `record` step reached the board",
            *[f"  FAILED: {failure}" for failure in failures],
            text[-1200:],
        ]), True
    chosen = records[-1]
    for entry in records:
        if str(entry.get("name")) == name:
            chosen = entry
    location = chosen.get("dir")
    directory = record_directory(root, location) if isinstance(location, str) else None
    if directory is None:
        return "\n".join([
            f"record_anim: the manifest names {location}, which is not a directory - nothing was written",
            text[-1200:],
        ]), True
    analyzer = ["--record", str(directory)]
    if arguments.get("mp4") is True:
        analyzer.append("--mp4")
    report, analyze_failed = run(python_tool("analyze_anim", *analyzer), root)
    steps = [row for row in (parsed.get("steps") or []) if isinstance(row, dict)]
    failures = [str(failure) for failure in (parsed.get("failures") or [])]
    step_failed = any(row.get("ok") is False for row in steps)
    shown = str(location).replace("res://", "")
    blocks = [
        (
            f"record_anim: {chosen.get('name')} - {chosen.get('frames')} frame(s), stride "
            f"{chosen.get('stride')}, {chosen.get('captured')} image(s) in {shown}"
        ),
        "## Playtest",
    ]
    blocks += [
        f"  {'ok  ' if row.get('ok') else 'FAIL'} {row.get('step')} {row.get('detail') or ''}".rstrip()
        for row in steps[:12]
    ]
    if not steps:
        blocks.append("  no steps - the scenario held only the record step")
    blocks += [f"  FAILED: {failure}" for failure in failures]
    blocks += ["", "## Analysis", report, ""]
    blocks.append(f"look: read_files {shown}/filmstrip.png  (one labelled frame per tile)")
    blocks.append(f"trace: {shown}/trace.json  (every frame of every watched target)")
    if engine_failed or failures or step_failed:
        blocks += ["", text[-1200:]]
    return "\n".join(blocks), engine_failed or analyze_failed or bool(failures) or step_failed




TOOLS: dict[str, dict[str, object]] = {
    "repo_context": {
        "description": (
            "One block for a symbol or a script: declaration range, doc, callers and the suites a "
            "change reaches; `concise` trims the lists."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "argument": {"type": "string", "description": "A symbol (get_effective_value) or a path (Core/Card.gd)."},
                "limit": {"type": "integer", "description": "Callers and members printed, then a count (default 12)."},
                "concise": {"type": "boolean", "description": "Cut the lists short; an explicit `limit` wins."},
            },
            "required": ["argument"],
            "additionalProperties": False,
        },
        "annotations": annotations("Context pack", read_only=True),
        "recovery": (
            "pass a bare symbol name (`rg -n '^name\t' Docs/symbols.tsv`) or a script path like "
            "Core/GameUI.gd; a stale Docs/ is regenerated by `pwsh -File Tools/preflight.ps1 -FixIndex`"
        ),
        "handler": handle_context,
    },
    "repo_hydrate": {
        "description": (
            "The whole pre-edit packet in one call: feature-map rows, the `.cline/rules/` a path "
            "triggers, the ADRs and the suites. Pass `feature`, `targets` or `changed`."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "feature": {"type": "string", "description": "Keyword against .agents/feature-map.md, e.g. \"options window\"."},
                "targets": {
                    "oneOf": [{"type": "string"}, {"type": "array", "items": {"type": "string"}}],
                    "description": "Symbols (get_effective_value) or paths (Core/Card.gd).",
                },
                "changed": {"type": "boolean", "description": "Include the working-tree paths."},
                "limit": {"type": "integer", "description": "Callers and members per target (default 8)."},
                "json": {"type": "boolean", "description": "One JSON object."},
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Hydrate a task", read_only=True),
        "recovery": (
            "pass `feature` with the player's words, `targets` with a symbol or path, or "
            "`changed: true` - a packet needs one of them; nothing matching means the feature map "
            "has no row for that wording, so try a noun from `.agents/feature-map.md`"
        ),
        "handler": handle_hydrate,
    },
    "repo_refs": {
        "description": (
            "Who calls a symbol: one line per reference, labelled with the declaration enclosing it."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "symbol": {"type": "string", "description": "A bare identifier, e.g. apply_damage."},
                "limit": {"type": "integer", "description": "Lines printed (default 40)."},
            },
            "required": ["symbol"],
            "additionalProperties": False,
        },
        "annotations": annotations("Find references", read_only=True),
        "recovery": "pass a bare identifier (apply_damage), not a qualified one (Card.apply_damage)",
        "handler": handle_refs,
    },
    "repo_search": {
        "description": "Regex search capped at 60 hits, for text the index cannot name; `no matches` is a success.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "pattern": {"type": "string", "description": "The regex to find."},
                "paths": {
                    "oneOf": [{"type": "string"}, {"type": "array", "items": {"type": "string"}}],
                    "description": "Files or dirs to search instead of the checkout.",
                },
                "limit": {"type": "integer", "description": "Hits printed (default 60, max 200)."},
                "fixed": {"type": "boolean", "description": "Treat `pattern` as literal text."},
                "ignore_case": {"type": "boolean", "description": "Match without regard to case."},
            },
            "required": ["pattern"],
            "additionalProperties": False,
        },
        "annotations": annotations("Bounded search", read_only=True),
        "recovery": (
            "a pattern that will not compile is refused: add `fixed` to search literal text, and "
            "narrow with `paths` or raise `limit` when the summary says hits were hidden; a path that "
            "resolves outside the checkout is refused"
        ),
        "handler": handle_search,
    },
    "repo_data_lookup": {
        "description": (
            "One `Data/json/` entry, or the ids matching a field "
            "(`where effects.action=apply_status`), instead of the whole file."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "file": {"type": "string", "description": "A data file name, e.g. skills.json."},
                "entry": {"type": "string", "description": "An entry id; omit it to list every id."},
                "where": {"type": "string", "description": "`field=value`, dotted for nested fields."},
                "files": {"type": "boolean", "description": "List the data files and their entry counts."},
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Data lookup", read_only=True),
        "recovery": (
            "pass a plain file name from `repo_data_lookup` with `files: true` - a path is refused - "
            "and an unknown id answers with the ids that exist; `where` needs `field=value`; "
            "`entry` and `where` are two questions, so pass one of them"
        ),
        "handler": handle_data_lookup,
    },
    "repo_read_symbol": {
        "description": (
            "One symbol's source lines from its `Docs/symbols.tsv` range, so a long file is not "
            "read for one function; an ambiguous name answers with candidates."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "name": {"type": "string", "description": "A bare symbol name, e.g. get_effective_value."},
                "path": {"type": "string", "description": "The declaring file, when the name is ambiguous."},
            },
            "required": ["name"],
            "additionalProperties": False,
        },
        "annotations": annotations("Read one symbol", read_only=True),
        "recovery": (
            "when the name is declared more than once, pass `path` from the candidate rows; "
            "`repo_context` names the file for a symbol you cannot place"
        ),
        "handler": handle_read_symbol,
    },
    "repo_affected_tests": {
        "description": (
            "The gdUnit4 suites the working-tree diff (or `paths`) can break; `ALL` means the full "
            "sweep."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "paths": {
                    "oneOf": [{"type": "string"}, {"type": "array", "items": {"type": "string"}}],
                    "description": "Paths to judge instead of the diff.",
                },
                "staged": {"type": "boolean", "description": "Judge the index instead of the working tree."},
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Affected suites", read_only=True),
        "recovery": "pass `paths` to judge a specific change instead of the working-tree diff",
        "handler": handle_affected_tests,
    },
    "repo_review_bundle": {
        "description": (
            "Review the uncommitted change in one block: per-file diff with its declarations, the "
            "suites it reaches, the open checklist and the red gates. No engine."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "paths": {
                    "oneOf": [{"type": "string"}, {"type": "array", "items": {"type": "string"}}],
                    "description": "Answer the suite lookup for these paths (the Diff stays the tree).",
                },
                "staged": {"type": "boolean", "description": "Review the index instead of the working tree."},
                "limit": {"type": "integer", "description": "Files printed with their counts (default 20)."},
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Review bundle", read_only=True),
        "recovery": (
            "the bundle reads git, so it needs a commit to diff against; pass `staged: true` to "
            "review the index, or commit the current work first"
        ),
        "handler": handle_review_bundle,
    },
    "repo_quick_check": {
        "description": (
            "The one-edit check: anti-slop, architecture lint and doc links for the files just "
            "edited, plus `compile`."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "paths": {
                    "oneOf": [{"type": "string"}, {"type": "array", "items": {"type": "string"}}],
                    "description": "The files just edited, e.g. [\"Core/Card.gd\"].",
                },
                "compile": {"type": "boolean", "description": "Also compile every script (needs the engine)."},
                "diff": {
                    "type": "boolean",
                    "description": (
                        "Also judge the comments this edit ADDS against HEAD "
                        "(`line_godot_slop.py --diff`). Default off."
                    ),
                },
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Quick check", read_only=False),
        "recovery": (
            "name the files you just edited with `paths`, and add `compile: true` to catch a type "
            "error; the whole-tree sweep is `pwsh -File Tools/preflight.ps1`"
        ),
        "handler": handle_quick_check,
    },
    "repo_verify_edits": {
        "description": (
            "One verdict after an edit: autofix, then the scoped lint and the suites for the diff; "
            "`run_tests` runs them."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "run_tests": {
                    "type": "boolean",
                    "description": "Also run the affected suites (a few seconds). Default off.",
                },
                "autofix": {
                    "type": "boolean",
                    "description": "Apply the deterministic fixes first (ruff --fix, exec bit). Default on.",
                },
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Verify the edit", read_only=False),
        "recovery": (
            "read the failing block above and fix that file - a red verdict is the edit, not the "
            "tool; re-run this after the fix, and add `run_tests: true` to include the suites"
        ),
        "handler": handle_verify_edits,
    },
    "repo_session": {
        "description": (
            "Session state: resume/re-anchor cards, the compaction keep-list, the `/smol` prompt, "
            "`compress_prep` (snapshot + prompt), `after_compact`, a snapshot, the intent, or one "
            "appended fact."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "mode": {
                    "type": "string",
                    "enum": [
                        "resume",
                        "reanchor",
                        "after_compact",
                        "for_compaction",
                        "smol_prompt",
                        "compress_prep",
                        "snapshot",
                        "verify",
                        "decision",
                        "dead_end",
                        "finding",
                        "intent",
                    ],
                    "description": "Which mode to run.",
                },
                "entry": {"type": "string", "description": "The fact to record, for verify/decision/dead_end/finding/intent."},
            },
            "required": ["mode"],
            "additionalProperties": False,
        },
        "annotations": annotations("Session state", read_only=False),
        "recovery": (
            "start with mode=resume; when the window fills, mode=compress_prep is the snapshot and "
            "the keep-list in one call, and mode=after_compact is the probe and the card once /smol "
            "has run; reanchor and smol_prompt are those halves alone; intent once per task, "
            "finding once per read"
        ),
        "handler": handle_session,
    },
    "repo_bg_run": {
        "description": (
            "Launch a command that outlives the shell's 30 s, or read it back: run/wait/status/tail/"
            "list. A running job is a success, and the answer names the next poll."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "mode": {
                    "type": "string",
                    "enum": ["run", "wait", "status", "tail", "list"],
                    "description": "run launches, wait polls, status reads once, tail the log, list the history.",
                },
                "command": {
                    "type": "string",
                    "description": "Required for mode=run: a script path and arguments (e.g. \"Tools/preflight.ps1 -Summary\").",
                },
                "job": {"type": "string", "description": "A job id; the newest running job when omitted."},
                "wait": {
                    "type": "integer",
                    "description": "Seconds a wait holds the call open (default 45, max 240; 180 covers a 300 s sweep).",
                },
                "lines": {"type": "integer", "description": "Tail lines for mode=tail (default 25)."},
                "poll": {"type": "integer", "description": "The poll number from the previous `next:` line."},
            },
            "required": ["mode"],
            "additionalProperties": False,
        },
        "annotations": annotations("Background job runner", read_only=False, idempotent=False),
        "recovery": (
            "mode=run needs `command`, e.g. {\"mode\":\"run\",\"command\":\"Tools/preflight.ps1 -Summary\"}; "
            "a FAIL or LOST job names its reason in mode=tail, and the whole log is one `repo_log_tail` away"
        ),
        "handler": handle_bg_run,
    },
    "repo_task_progress": {
        "description": (
            "Verification-gated tasks: a task is done only when its own `check` exits 0, so a summary "
            "cannot restate an unverified one as done."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "mode": {
                    "type": "string",
                    "enum": ["open", "list", "json", "add", "run", "remove"],
                    "description": "Which task_progress mode to run.",
                },
                "description": {"type": "string", "description": "The task text (mode=add)."},
                "check": {"type": "string", "description": "The command that proves it done (mode=add)."},
                "id": {"type": "integer", "description": "The task id (mode=run/remove)."},
            },
            "required": ["mode"],
            "additionalProperties": False,
        },
        "annotations": annotations("Task progress", read_only=False, destructive=True, idempotent=False),
        "recovery": (
            "add a task with the `check` command that proves it first (mode=add), then `run` the "
            "`id` that mode=list gave you; `remove` deletes a task and is not a retry"
        ),
        "handler": handle_task_progress,
    },
    "repo_verify_summary": {
        "description": (
            "Judge a compaction summary against the ledger, the tree and HANDOFF.md: five probes "
            "answered KEPT or REDO, naming each missing path, gate or bullet."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "summary": {
                    "type": "string",
                    "description": "The summary text /smol produced; omit to read it from the transcript.",
                },
                "task_dir": {
                    "type": "string",
                    "description": "One task directory, when the newest is not this session.",
                },
                "patch": {
                    "type": "boolean",
                    "description": "Print the missing lines as one addendum block to paste in.",
                },
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Verify a compaction summary", read_only=False, idempotent=False),
        "recovery": (
            "a REDO means the summary lost evidence: re-run /smol with the keep-list from "
            "`repo_session` mode=compress_prep (the anchor is rewritten first), then check the new "
            "text with `patch: true`"
        ),
        "handler": handle_verify_summary,
    },
    "repo_transcript_search": {
        "description": (
            "The conversation `/smol` replaced, searched instead of re-derived: a bounded regex over "
            "the client's task history."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "pattern": {"type": "string", "description": "The regex, or literal text with `fixed`."},
                "limit": {"type": "integer", "description": "Hits printed (default 20, max 200)."},
                "fixed": {"type": "boolean", "description": "Treat `pattern` as literal text."},
                "ignore_case": {"type": "boolean", "description": "Match without regard to case."},
                "list": {"type": "boolean", "description": "List task dirs and the session index."},
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Search the replaced transcript", read_only=True),
        "recovery": (
            "a pattern that will not compile is refused: add `fixed` for literal text; a transcript "
            "belongs to one checkout, so when none names this one, `list: true` names the task dirs "
            "and `python Tools/transcript_search.py <pattern> --task-dir <dir>` searches one anyway"
        ),
        "handler": handle_transcript_search,
    },
    "repo_gate_ledger": {
        "description": (
            "The last sweep's verdicts and only its failing lines, from "
            "`reports/last_gate_summary.txt` - no process start."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "limit": {"type": "integer", "description": "Verdict and failing lines printed (default 30)."},
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Gate ledger", read_only=True),
        "recovery": "run `pwsh -File Tools/preflight.ps1 -Summary` - the ledger is written by the sweep, not by a read",
        "handler": handle_gate_ledger,
    },
    "repo_diff_summary": {
        "description": (
            "The working change as files, counts and the declarations each touched line sits inside, "
            "not a whole `git diff`."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "staged": {"type": "boolean", "description": "Only the changes staged for commit."},
                "json": {"type": "boolean", "description": "JSON instead of the screen."},
                "limit": {"type": "integer", "description": "Files printed, then a count (default 30)."},
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Diff summary", read_only=True),
        "recovery": "run it inside the checkout; `staged: true` answers for the index, which is empty until `git add`",
        "handler": handle_diff_summary,
    },
    "repo_diagnostics": {
        "description": (
            "The harness judging its own evidence: `lessons` ranks recurring dead ends, `retro` "
            "names the gate that fails most, `workflow` scores the harness."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "mode": {
                    "type": "string",
                    "enum": ["lessons", "retro", "workflow"],
                    "description": (
                        "lessons: recurrence table; retro: gate failures and probes; workflow: "
                        "suite picker, budget."
                    ),
                },
                "limit": {
                    "type": "integer",
                    "description": "`lessons`/`retro` only: rows per ranking (default 12).",
                },
                "commits": {
                    "type": "integer",
                    "description": "`workflow` only: commits replayed (default 15, max 500).",
                },
                "json": {
                    "type": "boolean",
                    "description": "`lessons`/`workflow` only: JSON instead of the screen.",
                },
            },
            "required": ["mode"],
            "additionalProperties": False,
        },
        "annotations": annotations("Diagnostics", read_only=True),
        "recovery": (
            "archive a note first (`python Tools/session_lessons.py --archive`) so `lessons` has rows, "
            "run a sweep and one `repo_verify_summary` so `retro` and `workflow` have history, and read "
            "a SKIP as no evidence yet rather than a failure; a key the chosen `mode` does not read "
            "(a `commits` depth on `lessons`, a `json` switch on `retro`) is refused by name, because "
            "an argument a mode ignored would read as one it honoured"
        ),
        "handler": handle_diagnostics,
    },
    "repo_log_tail": {
        "description": (
            "The failure-shaped lines and tail of a `reports/` capture log, not the whole file."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "log": {
                    "type": "string",
                    "description": "A path under reports/ (reports/test-logs/x.log), or a bare name; omit to list.",
                },
                "keep": {
                    "type": "string",
                    "description": "A regex selecting the lines to print (default: failure-shaped).",
                },
                "max": {"type": "integer", "description": "Matching lines printed before the rest is a count (default 40)."},
                "tail": {"type": "integer", "description": "Trailing lines shown when nothing matched (default 12)."},
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Capture log tail", read_only=True),
        "recovery": "omit `log` to list the capture logs; a path must be a file under reports/, and a bare name that matches two of them must be named in full",
        "handler": handle_log_tail,
    },
    "repo_ui_snapshot": {
        "description": (
            "Render the canonical screens and name the PNGs, or pixel-diff two captures (`label`, "
            "`compare_to`). Starts the engine."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "label": {
                    "type": "string",
                    "description": "Subdirectory under reports/ui-snapshots (e.g. before, after).",
                },
                "compare_to": {
                    "type": "string",
                    "description": "An earlier `label` to pixel-diff against; needs `label` too.",
                },
                "limit": {"type": "integer", "description": "Shots listed, then a count (default 20, max 40)."},
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("UI snapshots", read_only=False, idempotent=True),
        "recovery": (
            "the real renderer is needed: run it where a display exists (or under xvfb); a shot "
            "that failed names why in the manifest's `failures`, `compare_to` needs a `label`, and "
            "the two must name different captures - one directory diffed against itself is 0 "
            "changed pixels that prove nothing"
        ),
        "handler": handle_ui_snapshot,
    },
    "repo_record_anim": {
        "description": (
            "Record an animation and name what broke: one trace row per frame per watched target, "
            "a labelled `filmstrip.png`, and the frame of every pop, snap, flicker, stall or "
            "off-window rest. Starts the engine."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "actions": {
                    "type": "string",
                    "description": (
                        "Setup steps, one per line, in the playtest grammar (e.g. "
                        "`click #EndTurnButton`); the `record` step is appended."
                    ),
                },
                "name": {
                    "type": "string",
                    "description": "Folder under reports/anim/records (default anim).",
                },
                "frames": {
                    "type": "integer",
                    "description": "Frames to record at 60fps (default 90 = 1.5s, max 600).",
                },
                "stride": {
                    "type": "integer",
                    "description": "Frames between captured PNGs; the trace still samples every frame (default 3).",
                },
                "watch": {
                    "oneOf": [{"type": "string"}, {"type": "array", "items": {"type": "string"}}],
                    "description": (
                        "Targets to follow: `card:0`, `ally:0`, `enemy:1`, `orb:ally:0`, "
                        "`#NodeName`, or `$NodePath`."
                    ),
                },
                "mp4": {
                    "type": "boolean",
                    "description": "Also encode clip.mp4 with ffmpeg, if installed.",
                },
                "flags": {
                    "oneOf": [{"type": "string"}, {"type": "array", "items": {"type": "string"}}],
                    "description": (
                        "Feature flags to force, as name=true|false (e.g. "
                        "`battle_parallax_stage=false`); the runner's own defaults still apply."
                    ),
                },
            },
            "required": [],
            "additionalProperties": False,
        },
        "annotations": annotations("Record an animation", read_only=False, idempotent=True),
        "recovery": (
            "the real renderer is needed (run it where a display exists, or under xvfb); a run "
            "that recorded nothing names the failing step, and a `record` step needs the board "
            "past its consent gate - the gesture written just before the record starts the trace "
            "on its own frame, so a `wait` only belongs there when the animation starts elsewhere"
        ),
        "handler": handle_record_anim,
    },
}


def tool_list() -> list[dict[str, object]]:
    """The registry in the shape `tools/list` returns, annotations included."""
    return [
        {
            "name": name,
            "description": entry["description"],
            "inputSchema": entry["inputSchema"],
            "annotations": entry["annotations"],
        }
        for name, entry in TOOLS.items()
    ]


# WHY: an edit loop hits this every call: re-read once a minute, printed only when it changed.
LIVE_GUARD_INTERVAL = 60.0
# WHY: per checkout - one server can serve several roots, and one root must not mute another.
_GUARD_STATE: dict[str, dict[str, object]] = {}


def wants_json(arguments: dict[str, object]) -> bool:
    """Whether a call asked for machine-readable output, which no prose footer may be appended to."""
    return arguments.get("json") is True or arguments.get("mode") == "json"


def _guard_key(root: pathlib.Path) -> str:
    """One key per checkout: a resolved, case-folded path, so two spellings of one root share state."""
    try:
        return os.path.normcase(str(root.resolve()))
    except OSError:
        return os.path.normcase(str(root))


def live_guard(root: pathlib.Path) -> str:
    """The session's `--live` verdicts, printed only when the verdicts themselves changed."""
    state = _GUARD_STATE.setdefault(_guard_key(root), {"at": 0.0, "signature": ()})
    now = time.monotonic()
    last = float(state["at"])  # type: ignore[arg-type]
    if last and now - last < LIVE_GUARD_INTERVAL:
        return ""
    try:
        import session_health  # local: a store reader, imported only when a call needs the card
        lines, document = session_health.report(root, 8, live=True)
    except (ImportError, OSError):
        return ""
    # WHY: a rewriting store returns, not raises, so the marker is caught before `at` moves.
    if session_health.UNREADABLE in document:
        return ""
    state["at"] = now
    if not lines:
        state["signature"] = ()
        return ""
    signature = session_health.live_signature(document)
    if signature == state["signature"]:
        return ""
    state["signature"] = signature
    return "## Session health (live)\n" + "\n".join(lines)


def call_tool(
    name: str, arguments: dict[str, object], root: pathlib.Path, transport: str = "mcp"
) -> dict[str, object]:
    """One `tools/call`: the handler's text, capped, plus `isError` when the command failed.

    A failed call also carries the tool's own `next:` line, because an error the caller has to
    interpret is a turn spent re-deriving what the tool already knows
    ("Writing effective tools for agents", Anthropic).

    `transport` is `"mcp"` for the stdio client and `"cli"` for `--call`, because one handler owns a
    budget that belongs to the transport rather than the tool: `repo_bg_run` may hold a call open for
    as long as the *client* allows, and a `--call` runs inside the shell's 30 s instead.
    """
    entry = TOOLS.get(name)
    if entry is None:
        return {
            "content": [{"type": "text", "text": f"unknown tool `{name}`; known: {', '.join(TOOLS)}"}],
            "isError": True,
        }
    handler = entry["handler"]
    try:
        if handler is handle_bg_run:
            text, failed = handle_bg_run(arguments, root, transport)
        else:
            text, failed = handler(arguments, root)  # type: ignore[operator]
    except ToolError as refusal:
        text, failed = str(refusal), True
    # The recovery line is reserved out of the cap and appended after it, not before: a failed
    # sweep's output routinely runs past 6000 characters, and appending first would let the
    # truncation slice off the one line that names the fix.
    recovery = ""
    # A handler that printed its own `next:` line has named the repair more precisely than the
    # registry can - `compress_prep` and `after_compact` each do - and a second line would read as a
    # second, different repair.
    if failed and "\nnext: " not in f"\n{text}":
        hint = entry.get("recovery")
        if isinstance(hint, str) and hint.strip():
            recovery = f"\nnext: {hint.strip()}"
    content = bounded(name, text, root, reserve=len(recovery), cap=RESULT_CAPS.get(name, 0)) + recovery
    record_pressure(root, name, len(content))
    # The crossing is announced on the call that crossed it, not only on the next resume card a long
    # turn may never ask for - except from `repo_session`, whose own card already carries the number
    # and where a second footer stating it would read as two different measurements.
    if name != "repo_session" and not wants_json(arguments):
        notice = pressure_notice(root)
        if notice:
            content = f"{content}\n{notice}"
    # Guard last, and only on a passing call: a failure already ends in its own `next:` repair.
    if not failed and name not in ("repo_session", "repo_diagnostics") and not wants_json(arguments):
        guard = live_guard(root)
        if guard:
            content = f"{content}\n{guard}"
    return {"content": [{"type": "text", "text": content}], "isError": failed}


def error_response(identifier: object, code: int, message: str) -> dict[str, object]:
    """A JSON-RPC error envelope, so a client can tell a refusal from a hang."""
    return {"jsonrpc": "2.0", "id": identifier, "error": {"code": code, "message": message}}


def handle_message(message: dict[str, object], root: pathlib.Path) -> dict[str, object] | None:
    """One request or notification, or `None` when nothing is owed back (a notification)."""
    method = message.get("method")
    identifier = message.get("id")
    params = message.get("params")
    parameters: dict[str, object] = params if isinstance(params, dict) else {}

    # JSON-RPC 2.0: a message with no `id` is a notification and must never be answered.
    # `notifications/initialized` and `notifications/cancelled` both arrive this way - the
    # second whenever a client gives up on a slow call - and a reply to either desynchronises
    # the stream, because the client is not counting on one.
    if "id" not in message:
        return None

    if method == "initialize":
        requested = parameters.get("protocolVersion")
        version = requested if requested in SUPPORTED_PROTOCOLS else DEFAULT_PROTOCOL
        return {
            "jsonrpc": "2.0",
            "id": identifier,
            "result": {
                "protocolVersion": version,
                "capabilities": {"tools": {"listChanged": False}},
                "serverInfo": {"name": SERVER_NAME, "version": SERVER_VERSION},
            },
        }
    # A notification carries no `id`, so answering one is a protocol error rather than a nicety;
    # that rule is above every branch, not a special case for `notifications/initialized`.
    if method == "ping":
        return {"jsonrpc": "2.0", "id": identifier, "result": {}}
    if method == "tools/list":
        return {"jsonrpc": "2.0", "id": identifier, "result": {"tools": tool_list()}}
    if method == "tools/call":
        name = parameters.get("name")
        arguments = parameters.get("arguments")
        if not isinstance(name, str):
            return error_response(identifier, JSONRPC_INVALID_PARAMS, "`name` is required")
        if arguments is not None and not isinstance(arguments, dict):
            return error_response(identifier, JSONRPC_INVALID_PARAMS, "`arguments` must be an object")
        return {"jsonrpc": "2.0", "id": identifier, "result": call_tool(name, arguments or {}, root)}
    # A client may probe the other capability lists; empty is the honest answer because this
    # server registers no resources and no prompts. Each method answers with its own key only:
    # a `resources/list` carrying `prompts` is a shape no client validated for.
    if method == "resources/list":
        return {"jsonrpc": "2.0", "id": identifier, "result": {"resources": []}}
    if method == "prompts/list":
        return {"jsonrpc": "2.0", "id": identifier, "result": {"prompts": []}}
    if method == "resources/templates/list":
        return {"jsonrpc": "2.0", "id": identifier, "result": {"resourceTemplates": []}}
    return error_response(identifier, JSONRPC_METHOD_NOT_FOUND, f"unsupported method `{method}`")


def serve(stream_in: object, stream_out: object, root: pathlib.Path) -> int:
    """Newline-delimited JSON-RPC until stdin closes; nothing but responses reaches stdout."""
    for raw in stream_in:  # type: ignore[attr-defined]
        line = raw.strip()
        if not line:
            continue
        try:
            message = json.loads(line)
        except json.JSONDecodeError as failure:
            response = error_response(None, JSONRPC_PARSE_ERROR, f"malformed JSON: {failure.msg}")
        else:
            if not isinstance(message, dict):
                response = error_response(None, JSONRPC_INVALID_PARAMS, "a message must be an object")
            else:
                answer = handle_message(message, root)
                # Diagnostics go to stderr: stdout is the transport, and one stray print
                # desynchronises every message after it.
                if answer is None:
                    continue
                response = answer
        stream_out.write(json.dumps(response, ensure_ascii=False) + "\n")  # type: ignore[attr-defined]
        stream_out.flush()  # type: ignore[attr-defined]
    return 0


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="Serve this repository's tools to an MCP client over stdio.",
    )
    parser.add_argument("--root", default="", help="repository root (default: this file's parent)")
    parser.add_argument("--list-tools", action="store_true", help="print the tool registry and exit")
    parser.add_argument(
        "--mark-compaction",
        action="store_true",
        help="record a session boundary in the pressure log and exit (the /smol prompt calls this)",
    )
    parser.add_argument(
        "--call",
        nargs=2,
        metavar=("TOOL", "ARGUMENTS_JSON"),
        help="run one tool against the CLI instead of serving, to debug a schema by hand",
    )
    arguments = parser.parse_args(argv)
    root = pathlib.Path(arguments.root).resolve() if arguments.root else ROOT

    if arguments.list_tools:
        print(json.dumps({"server": SERVER_NAME, "version": SERVER_VERSION, "tools": tool_list()}, indent=2))
        return 0
    if arguments.mark_compaction:
        # The boundary the boot card restarts from: the reading before this row is the transcript
        # `/smol` just replaced, so counting it would warn about a window nobody can look at.
        record_pressure(root, COMPACT_MARKER, 0)
        print(f"{PRESSURE_LOG}: compaction boundary recorded - the card restarts here")
        return 0
    if arguments.call:
        name, payload = arguments.call
        try:
            decoded = json.loads(payload)
        except json.JSONDecodeError as failure:
            print(f"repo_mcp.py: the arguments are not JSON ({failure.msg}).", file=sys.stderr)
            return 1
        if not isinstance(decoded, dict):
            print("repo_mcp.py: the arguments must be a JSON object.", file=sys.stderr)
            return 1
        result = call_tool(name, decoded, root, transport="cli")
        content = result.get("content")
        text = content[0].get("text", "") if isinstance(content, list) and content else ""
        print(text)
        return 1 if result.get("isError") else 0

    # The transport is UTF-8 whatever the console code page is: a Windows default of cp1252
    # would corrupt every answer carrying the `—` or `%` these tools print.
    if hasattr(sys.stdin, "reconfigure"):
        sys.stdin.reconfigure(encoding="utf-8", errors="replace")  # type: ignore[union-attr]
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", newline="\n")  # type: ignore[union-attr]
    print(
        f"{SERVER_NAME} {SERVER_VERSION} serving {len(TOOLS)} tool(s) over stdio "
        f"(started {datetime.datetime.now().isoformat(timespec='seconds')})",
        file=sys.stderr,
    )
    return serve(sys.stdin, sys.stdout, root)


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
