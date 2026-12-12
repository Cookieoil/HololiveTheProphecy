#!/usr/bin/env python3
"""Regression suite for Tools/session_health.py - the loop a compaction starts and never names.

    python Tools/session_health_test.py

Why this exists: this tool's output is *silence* on a healthy session, so the failure modes nobody
notices are the loud ones - a line printed for a session that read each file once (the card stops
being read), a loop reported with no path in it (the reader cannot act), and a poisoned compaction
summary ("`read_files` returns nothing") counted as evidence instead of as the claim that started the
re-read. Each is pinned here, along with the three absences the card has to tell apart.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import os
import shutil
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("session_health.py")
WORK = Path(tempfile.mkdtemp(prefix="session-health-test-"))

spec = importlib.util.spec_from_file_location("session_health", MODULE)
session_health = importlib.util.module_from_spec(spec)
spec.loader.exec_module(session_health)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def session_dir(name: str, messages: list, summary: str = "") -> Path:
    """One `<session id>` directory inside its own store root, rebuilt fresh per case.

    Each case gets a root of its own so its answer cannot depend on which fixture was written last:
    the store is read newest-first, and a shared root would make one case's silence a side effect of
    another case's mtime. The session returns; its parent is the root to hand `store()`.
    """
    root = WORK / f"{name}-store" / name
    if root.parent.exists():
        shutil.rmtree(root.parent)
    root.mkdir(parents=True)
    payload = json.dumps({"version": 1, "messages": messages})
    (root / f"{name}.messages.json").write_text(payload, encoding="utf-8")
    if summary:
        claimed = json.dumps({"messages": [{"content": summary}]})
        (root / f"{name}.compaction.json").write_text(claimed, encoding="utf-8")
    return root


def run_cli(*arguments: str) -> tuple[int, str, str]:
    """The tool's real `main`, with its streams captured instead of printed."""
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        code = session_health.main(list(arguments))
    return code, out.getvalue(), err.getvalue()


def read_call(*paths: str) -> dict:
    """One `read_files` call asking for `paths`, in the shape the client stores a tool call in."""
    entries = [{"path": path} for path in paths]
    return {
        "role": "assistant",
        "content": [{"type": "tool_use", "name": "read_files", "input": {"files": entries}}],
    }


def result(size: int) -> dict:
    """One tool result of `size` characters, which is what fills the window."""
    return {"role": "user", "content": [{"type": "tool_result", "content": "x" * size}]}


def compaction() -> dict:
    """One message that is the summary an automatic compaction inserted into the conversation."""
    return {"role": "user", "content": [{"type": "text", "text": "Context summary:\n\n## Goal\nship"}]}


CHECKOUT = WORK / "checkout"
CHECKOUT.mkdir(parents=True, exist_ok=True)
opened = str(CHECKOUT / "Core/Card.gd")
other = str(CHECKOUT / "Core/Deck.gd")
ENV_SESSIONS = session_health.transcript_search.ENV_SESSIONS_DIR
ENV_TASKS = session_health.transcript_search.ENV_TASK_DIR
previous = {key: os.environ.get(key) for key in (ENV_SESSIONS, ENV_TASKS)}


def store(root: Path) -> None:
    """Point the tool at one fixture store, so no real session on this machine is judged."""
    os.environ[ENV_SESSIONS] = str(root)
    os.environ[ENV_TASKS] = str(WORK / "no-tasks")


def restore() -> None:
    """Put the machine's own environment back, so one case cannot leak into the next."""
    for key, value in previous.items():
        if value is None:
            os.environ.pop(key, None)
        else:
            os.environ[key] = value


# The loop this tool exists to catch: one file opened twelve times, a result that alone refills the
# window, three compaction summaries, and a summary claiming the file tool answers nothing.
loop = session_dir(
    "loop",
    [
        {"role": "user", "content": [{"type": "text", "text": f"work in {CHECKOUT.as_posix()}"}]},
        *[read_call(opened, other) for _ in range(12)],
        result(50_000),
        result(120),
        compaction(),
        compaction(),
        compaction(),
    ],
    summary="## Blocked\n- `read_files` and `run_commands` return completely empty output. Do not call them.",
)

store(loop.parent)
try:
    code, out, _err = run_cli("--root", str(CHECKOUT))
    check("a looping session is reported instead of printing nothing", code == 0 and out.strip() != "", out)
    check("...naming the file that was re-opened, with its count", "Card.gd 12x" in out, out)
    check("...naming the batch that refilled the window",
          "1 result(s) past 40k characters" in out and "heaviest 50k" in out, out)
    check("...and naming the summary's own claim as the cause, before the symptoms",
          out.startswith("loop-guard: the compaction summary claims `read_files` answers nothing")
          and out.index("claims `read_files`") < out.index("Card.gd 12x"), out)
    check("...counting the summaries a build inserts as messages",
          "3 compaction summaries in" in out, out)

    code, out, _err = run_cli("--root", str(CHECKOUT), "--json")
    document = json.loads(out) if out.strip() else {}
    check("--json answers with the numbers the lines were read from",
          document.get("read_calls") == 12 and document.get("heavy_results") == 1
          and document.get("summary_claim") == "read_files", out)
    check("...including the paths it counted, so a caller can re-check them",
          document.get("opened", {}).get(opened) == 12, out)

    code, out, _err = run_cli("--root", str(CHECKOUT), "--limit", "1")
    named = [line for line in out.splitlines() if "in this session" in line]
    check("--limit caps the paths one line names",
          code == 0 and "Deck.gd" not in out and len(named) == 1, out)
finally:
    restore()

# A healthy session is silent: the card that prints this is otherwise six lines, and a line that fires
# on ordinary reading trains the reader to skip the one that matters.
quiet = session_dir(
    "quiet",
    [
        {"role": "user", "content": [{"type": "text", "text": f"work in {CHECKOUT.as_posix()}"}]},
        read_call(opened),
        result(900),
    ],
)
store(quiet.parent)
try:
    code, out, _err = run_cli("--root", str(CHECKOUT))
    check("a session that read each file once prints nothing", code == 0 and out == "", out)
    code, out, _err = run_cli("--root", str(CHECKOUT), "--explain")
    check("...and --explain names the healthy verdict the card suppresses",
          code == 0 and "healthy:" in out and "1 read call(s)" in out, out)
finally:
    restore()
check("...and a summary that claims nothing has no claim to read",
      session_health.summary_claim(quiet / "quiet.messages.json") == "", "")

# The absence a card must not print: no conversation names this checkout, so there is nothing to judge.
empty = WORK / "empty-store"
empty.mkdir(parents=True, exist_ok=True)
store(empty)
try:
    code, out, _err = run_cli("--root", str(CHECKOUT))
    check("a client that kept no conversation prints nothing", code == 0 and out == "", out)
    code, out, _err = run_cli("--root", str(CHECKOUT), "--explain")
    check("...and --explain says nothing was deleted, so no recovery is owed",
          code == 0 and "no history:" in out and "nothing was deleted" in out and "next:" in out, out)
    code, out, _err = run_cli("--root", str(CHECKOUT), "--json")
    document = json.loads(out) if out.strip() else {}
    check("...while --json still promises a document a caller can parse",
          code == 0 and document.get("loop_guard") == [] and document.get("history") is None, out)
finally:
    restore()

code, out, err = run_cli("--root", str(WORK / "not-a-directory"))
check("a root that is not a directory is a refused call, not an empty answer",
      code == 2 and out == "" and "is not a directory" in err, err)

# The block shapes a client writes: the `Path` spelling of the key, an entry that is not a dict, and a
# message whose content is a plain string rather than blocks.
check("a `files` entry spelled with a capital P is counted",
      session_health.read_paths({"input": {"files": [{"Path": "C:/X/a.gd"}]}}) == ["C:/X/a.gd"], "")
check("...and a malformed entry is skipped instead of crashing the count",
      session_health.read_paths({"input": {"files": ["nope", {"path": "C:/X/b.gd"}]}}) == ["C:/X/b.gd"], "")
check("a plain-string message counts as a compaction when it carries the marker",
      session_health.is_compaction({"role": "user", "content": "Context summary: hi"}), "")
check("...while a message with no content is not one",
      not session_health.is_compaction({"role": "user"}), "")

failed = [name for name, passed, _detail in results if not passed]
for name, passed, detail in results:
    print(f"{'ok  ' if passed else 'FAIL'} {name}")
    if not passed and detail:
        print(f"     {detail}")
print(f"\n{len(results) - len(failed)}/{len(results)} passed")
raise SystemExit(1 if failed else 0)
