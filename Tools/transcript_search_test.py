#!/usr/bin/env python3
"""Regression suite for Tools/transcript_search.py - the pre-compaction evidence a summary deletes.

    python Tools/transcript_search_test.py

Why this exists: this tool answers *after* the transcript is gone, so its failure modes are the ones
nobody can notice from the output alone. A search that claims another checkout's task reads as
evidence and is not; a client with no persisted history must say so instead of answering "no
matches", because one of those facts is repairable and the other is not; and a capped list that does
not count itself is indistinguishable from a complete answer. Each is pinned here, along with the
two payload shapes a client writes and the exit codes a caller branches on.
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

MODULE = Path(__file__).with_name("transcript_search.py")
WORK = Path(tempfile.mkdtemp(prefix="transcript-search-test-"))

spec = importlib.util.spec_from_file_location("transcript_search", MODULE)
transcript_search = importlib.util.module_from_spec(spec)
spec.loader.exec_module(transcript_search)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def task_dir(name: str, files: dict[str, object]) -> Path:
    """A scratch task directory with the given files, rebuilt fresh per case."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    for relative, payload in files.items():
        target = root / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        text = payload if isinstance(payload, str) else json.dumps(payload)
        target.write_text(text, encoding="utf-8")
    return root


def run_cli(*arguments: str) -> tuple[int, str, str]:
    """The tool's real `main`, with its streams captured instead of printed."""
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        code = transcript_search.main(list(arguments))
    return code, out.getvalue(), err.getvalue()


def history(name: str, tasks: dict[str, dict[str, object]]) -> Path:
    """A scratch *history* directory: one parent holding one directory per task."""
    parent = WORK / name
    if parent.exists():
        shutil.rmtree(parent)
    parent.mkdir(parents=True)
    for task, files in tasks.items():
        (parent / task).mkdir(parents=True, exist_ok=True)
        for relative, payload in files.items():
            (parent / task / relative).write_text(
                payload if isinstance(payload, str) else json.dumps(payload), encoding="utf-8"
            )
    return parent


# The checkout this transcript belongs to: an absolute path is what makes a task answer *this*
# session's question instead of another workspace's.
CHECKOUT = WORK / "checkout"
CHECKOUT.mkdir(parents=True, exist_ok=True)

api_history = task_dir("api-task", {
    "api_conversation_history.json": [
        {"role": "user", "content": [{"type": "text", "text": f"work in {CHECKOUT.as_posix()}"}]},
        {"role": "assistant", "content": [
            {"type": "text", "text": "the insert failed"},
            {"type": "tool_use", "text": "ERROR: duplicate key violates unique constraint \"cards_pkey\""},
        ]},
    ],
})

code, out, _err = run_cli("unique constraint", "--task-dir", str(api_history))
check("a hit answers as message, role and line",
      "m2 assistant: ERROR: duplicate key violates unique constraint" in out, out)
check("...with the count and the message total on the last line",
      "1 match(es) in 2 message(s)" in out, out)
check("...and exits 0, because the search itself succeeded", code == 0, str(code))

code, out, _err = run_cli("nomatch_anywhere", "--task-dir", str(api_history))
check("finding nothing is an answer, not a failure", code == 0 and "no matches" in out, out)

code, out, err = run_cli("a.b(", "--task-dir", str(api_history))
check("an unparsable pattern is a refused call, not an empty answer", code == 2 and out == "", out)
check("...naming the pattern on stderr", "not a usable regular expression" in err, err)

literal = task_dir("literal-task", {
    "api_conversation_history.json": [
        {"role": "user", "content": "reproduce with Card.play( and nothing else in the log"},
    ],
})
code, out, _err = run_cli("Card.play(", "--fixed", "--task-dir", str(literal))
check("--fixed finds the literal text a regex would refuse",
      code == 0 and "Card.play( and nothing else" in out, out)

# The rendered chat keys a message by `type` rather than `role`, and the tool must read it: a client
# that prunes the API history leaves only this file, which is exactly when the evidence is needed.
rendered = task_dir("ui-task", {
    "ui_messages.json": [
        {"type": "say", "text": "I will run the sweep"},
        {"type": "ask", "text": "the sweep FAILED: Data (canary reason missing)"},
    ],
})
code, out, _err = run_cli("canary reason", "--task-dir", str(rendered))
check("the rendered-chat shape is read too, keyed by message type",
      code == 0 and "m2 ask: the sweep FAILED" in out, out)

# A tool call's arguments are the evidence a compaction costs most often: the command that failed, the
# path it failed on, the pattern that found nothing. The reader walks a block's keys generically for
# exactly that reason - a fixed key list (`text`/`content`/`input` only) answered "no matches" over a
# transcript that held the answer, because the value sat one key deeper under `commands` or `files`.
tool_payload = task_dir("tool-task", {
    "api_conversation_history.json": [
        {"role": "assistant", "content": [
            {"type": "tool_use", "name": "run_commands",
             "input": {"commands": ["python Tools/preflight.ps1 -Summary"], "timeout": 180}},
            {"type": "tool_use", "name": "read_files",
             "input": {"files": [{"path": "Core/Card.gd", "start_line": 40}], "limit": 12}},
        ]},
    ],
})
code, out, _err = run_cli("preflight.ps1 -Summary", "--fixed", "--task-dir", str(tool_payload))
check("a tool_use argument is searchable, not just the tool's name",
      code == 0 and "python Tools/preflight.ps1 -Summary" in out, out)
code, out, _err = run_cli("Core/Card.gd", "--fixed", "--task-dir", str(tool_payload))
check("...including a path one level down in a list of dicts",
      code == 0 and "Core/Card.gd" in out, out)
code, out, _err = run_cli("tool_use", "--fixed", "--task-dir", str(tool_payload))
check("...while the block's own bookkeeping keys stay out of the search",
      "no matches" in out, out)

code, out, _err = run_cli("--locate", "--task-dir", str(api_history))
check("--locate names the transcript and how much of it there is",
      out.startswith("transcript: ") and "2 message(s)" in out, out)

# ------------------------------------------------------------------- nothing to recover, said plainly
empty = task_dir("empty-task", {"settings.json": {"autoApprovalSettings": {"enabled": True}}})
code, out, _err = run_cli("anything", "--task-dir", str(empty))
check("a task with no conversation answers `no transcript`, not `no matches`",
      code == 0 and "no transcript" in out and "no matches" not in out, out)
check("...saying nothing was deleted, so nothing is recoverable",
      "nothing was deleted" in out, out)
check("...and naming the recovery that exists", "next:" in out, out)

# ------------------------------------------------------------------------------- the checkout gate
# A transcript belongs to one workspace. Answering a scratch tree with another checkout's task reads
# as evidence, which is worse than an empty answer: the next turn would act on it.
elsewhere = task_dir("other-checkout-task", {
    "api_conversation_history.json": [
        {"role": "user", "content": "work in C:/Somewhere/Else entirely"},
        {"role": "assistant", "content": "the answer that must not leak"},
    ],
})
code, out, _err = run_cli("must not leak", "--root", str(CHECKOUT), "--task-dir", str(elsewhere))
check("a task dir the caller names is searched without the checkout test",
      code == 0 and "must not leak" in out, out)

# The default path (no `--task-dir`) keeps the test: a task whose text names no such checkout is
# skipped even though it is the newest one on disk, and the one that does name it is answered.
parent = history("history", {
    "other": {"api_conversation_history.json": [
        {"role": "user", "content": "work in C:/Somewhere/Else entirely"},
        {"role": "assistant", "content": "the answer that must not leak"},
    ]},
    "mine": {"api_conversation_history.json": [
        {"role": "user", "content": f"work in {CHECKOUT.as_posix()}"},
        {"role": "assistant", "content": "the answer that belongs here"},
    ]},
})
previous = os.environ.get(transcript_search.ENV_TASK_DIR)
os.environ[transcript_search.ENV_TASK_DIR] = str(parent)
try:
    code, out, _err = run_cli("the answer that", "--root", str(CHECKOUT))
    check("a task whose text names another checkout is not claimed", "must not leak" not in out, out)
    check("...while the task that names this checkout is the one searched",
          code == 0 and "belongs here" in out, out)

    code, out, _err = run_cli("--list")
    check("--list shows the task directories that hold a conversation",
          code == 0 and "task dir(s)" in out and "mine" in out and "other" in out, out)

    code, out, _err = run_cli("--locate", "--root", str(CHECKOUT))
    check("--locate resolves through the same checkout gate",
          "mine" in out and "other" not in out, out)

    # The absence that reads worst is the one with a task on disk: "no history" over a directory that
    # visibly holds another workspace's conversation is false, and it hides the repair (`--task-dir`).
    code, out, _err = run_cli("anything", "--root", str(WORK / "some-other-checkout"))
    check("a history that holds no task for this checkout says so, instead of 'no history at all'",
          "no transcript" in out and "none names" in out and "--task-dir" in out, out)
finally:
    if previous is None:
        os.environ.pop(transcript_search.ENV_TASK_DIR, None)
    else:
        os.environ[transcript_search.ENV_TASK_DIR] = previous

# -------------------------------------------------------------------------------------- the cap
wide = task_dir("wide-task", {
    "api_conversation_history.json": [
        {"role": "assistant", "content": "\n".join(f"NEEDLE line {index}" for index in range(5))},
    ],
})
code, out, _err = run_cli("NEEDLE", "--limit", "2", "--task-dir", str(wide))
# Header, the cap's two hits, a blank separator, the summary: five lines, not a transcript dump.
check("a capped search prints the cap's worth of hits", len(out.strip().splitlines()) == 5, out)
check("...and the summary still counts every match", "5 match(es) in 1 message(s)" in out, out)
check("...saying how many were hidden and how to see them",
      "showing the first 2" in out and "raise --limit" in out, out)

code, out, _err = run_cli("needle", "--ignore-case", "--task-dir", str(wide))
check("--ignore-case finds the text a case-sensitive search would miss",
      code == 0 and "5 match(es)" in out, out)
code, out, _err = run_cli("needle", "--task-dir", str(wide))
check("...and without it the same pattern is a miss, not a silent case fold",
      code == 0 and "no matches" in out, out)

# A line longer than a screen is trimmed, or one message spends the window the search exists to save.
long_line = task_dir("long-task", {
    "api_conversation_history.json": [{"role": "assistant", "content": "x" * 400 + " NEEDLE " + "y" * 400}],
})
code, out, _err = run_cli("NEEDLE", "--task-dir", str(long_line))
check("a very long line is trimmed instead of pulling a wall of text into the answer",
      "..." in out and "x" * 400 not in out, out[:200])

# The size cap is a refusal, not a truncation: a 40 MB transcript read down to a confident answer is
# the one failure a bounded tool may not have. The constant is patched so the case costs no disk and
# the assertion stays about the refusal rather than about how fast this machine writes eight megabytes.
oversize = task_dir("oversize-task", {
    "api_conversation_history.json": [{"role": "user", "content": "NEEDLE buried in a huge file"}],
})
original_cap = transcript_search.MAX_TRANSCRIPT_BYTES
transcript_search.MAX_TRANSCRIPT_BYTES = 8
try:
    code, out, _err = run_cli("NEEDLE", "--task-dir", str(oversize))
finally:
    transcript_search.MAX_TRANSCRIPT_BYTES = original_cap
check("a transcript past the size cap is refused, not truncated into a confident answer",
      code == 0 and "no transcript" in out and "NEEDLE buried" not in out, out)

code, out, err = run_cli("NEEDLE", "--task-dir", str(WORK / "not-a-task-dir"))
check("a task dir that does not exist is refused rather than answered as empty",
      code == 2 and out == "" and "is not a directory" in err, err)

code, _out, err = run_cli("--task-dir", str(api_history))
check("no pattern and no mode is a refused call, not a whole-transcript dump",
      code == 2 and "pattern is required" in err, err)

corrupt = task_dir("corrupt-task", {"api_conversation_history.json": "{not json"})
code, out, _err = run_cli("was not readable", "--task-dir", str(corrupt))
check("an unreadable transcript is skipped instead of read as a match",
      code == 0 and "no transcript" in out, out)

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
