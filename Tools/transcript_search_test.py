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
import sqlite3
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("transcript_search.py")
WORK = Path(tempfile.mkdtemp(prefix="transcript-search-test-"))

spec = importlib.util.spec_from_file_location("transcript_search", MODULE)
transcript_search = importlib.util.module_from_spec(spec)
spec.loader.exec_module(transcript_search)

# The machine's own history must never reach a case: every assertion here is about which store a reader
# prefers, and a real session on this box is a task dir naming another checkout - which turns "this
# checkout is not indexed" into "a task dir holds somebody else's conversation". Both stores are pinned
# to one empty directory, and a case that needs a store of its own overwrites them for its own block.
NO_HISTORY = WORK / "no-history"
NO_HISTORY.mkdir(parents=True, exist_ok=True)
os.environ[transcript_search.ENV_TASK_DIR] = str(NO_HISTORY)
os.environ[transcript_search.ENV_SESSIONS_DIR] = str(NO_HISTORY)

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

# ------------------------------------------------ the per-session store this build actually fills
# One directory per session holding `<id>.messages.json` beside the `<id>.compaction.json` summaries.
# Neither name is a task-history name, so a reader that knew only `tasks/<id>/` answered "no history"
# over a checkout whose whole conversation was on disk. The summary is the half a compaction *kept*, so
# it is not the transcript: answering a search from it reports the paraphrase.
sessions = history("sessions", {
    "1797_aaa": {
        "1797_aaa.messages.json": {"version": 1, "messages": [
            {"role": "user", "content": f"work in {CHECKOUT.as_posix()}"},
            {"role": "assistant", "content": "the answer from the session store"},
        ]},
        "1797_aaa.compaction.json": {"messages": [{"content": "a summary that must not be searched"}]},
    },
    "1797_bbb": {"1797_bbb.messages.json": {"messages": [
        {"role": "user", "content": "work in C:/Somewhere/Else entirely"},
    ]}},
})
saved_sessions = os.environ.get(transcript_search.ENV_SESSIONS_DIR)
saved_tasks = os.environ.get(transcript_search.ENV_TASK_DIR)
os.environ[transcript_search.ENV_SESSIONS_DIR] = str(sessions)
os.environ[transcript_search.ENV_TASK_DIR] = str(WORK / "no-tasks")
try:
    code, out, _err = run_cli("the answer from the session store", "--root", str(CHECKOUT))
    check("a client that keeps one conversation per session is searched, not read as no history",
          code == 0 and "belongs here" not in out and "session store" in out, out)

    code, out, _err = run_cli("a summary that must not be searched", "--root", str(CHECKOUT))
    check("...and the compaction summary beside the conversation is not read as the transcript",
          code == 0 and "no matches" in out, out)

    code, out, _err = run_cli("--locate", "--root", str(CHECKOUT))
    check("--locate names the conversation file, not the summary that replaced an earlier one",
          out.startswith("transcript: ") and ".messages.json" in out and ".compaction.json" not in out, out)
finally:
    for key, value in ((transcript_search.ENV_SESSIONS_DIR, saved_sessions),
                       (transcript_search.ENV_TASK_DIR, saved_tasks)):
        if value is None:
            os.environ.pop(key, None)
        else:
            os.environ[key] = value

# WHY: `<id>.json` names its workspace, so a sibling whose path only shares the prefix is refused.
meta_parent = history("session-meta", {
    "meta-mine": {
        "meta-mine.messages.json": {"messages": [
            {"role": "assistant", "content": "the answer from the metadata store"},
        ]},
        "meta-mine.json": {"workspace_root": str(CHECKOUT.resolve()).replace("/", "\\")},
    },
    "meta-prefix": {
        "meta-prefix.messages.json": {"messages": [
            {"role": "assistant", "content": "must not leak from the prefixed checkout"},
        ]},
        "meta-prefix.json": {"cwd": str(CHECKOUT.resolve()) + "2"},
    },
})
metadata_workspace = transcript_search.session_workspace(meta_parent / "meta-mine" / "meta-mine.messages.json")
check("a session's own metadata states its workspace in the normalised form",
      metadata_workspace == transcript_search.index_key(CHECKOUT), str(metadata_workspace))
check("...and a file that is not a session conversation states nothing",
      transcript_search.session_workspace(api_history / "api_conversation_history.json") is None)
spellings = transcript_search.checkout_tokens(CHECKOUT)
check("the checkout's spellings include the JSON-escaped Windows path a raw-text reader needs",
      str(CHECKOUT.resolve()).replace("/", "\\\\") in spellings, str(spellings))
check("...once each, so a token list is not padded with duplicates",
      len(spellings) == len(set(spellings)), str(spellings))
padded = "  " + str(CHECKOUT.resolve()).replace("/", "\\") + "\\  "
check("a padded, trailing-separator workspace spelling names the same folder as the checkout",
      transcript_search.workspace_key(padded) == transcript_search.index_key(CHECKOUT), repr(padded))
meta_mine_path = meta_parent / "meta-mine" / "meta-mine.messages.json"
meta_prefix_path = meta_parent / "meta-prefix" / "meta-prefix.messages.json"
check("a session's metadata answers True for its own checkout and False for a prefixed sibling",
      transcript_search.session_belongs_to(meta_mine_path, CHECKOUT) is True
      and transcript_search.session_belongs_to(meta_prefix_path, CHECKOUT) is False,
      f"{transcript_search.session_belongs_to(meta_mine_path, CHECKOUT)} / "
      f"{transcript_search.session_belongs_to(meta_prefix_path, CHECKOUT)}")
check("...and a conversation with no metadata answers None, so the text test still runs",
      transcript_search.session_belongs_to(api_history / "api_conversation_history.json", CHECKOUT) is None)

meta_sessions = os.environ.get(transcript_search.ENV_SESSIONS_DIR)
meta_tasks = os.environ.get(transcript_search.ENV_TASK_DIR)
os.environ[transcript_search.ENV_SESSIONS_DIR] = str(meta_parent)
os.environ[transcript_search.ENV_TASK_DIR] = str(WORK / "no-tasks")
try:
    code, out, _err = run_cli("the answer from the metadata store", "--root", str(CHECKOUT))
    check("a session whose conversation never names the checkout is claimed by its metadata",
          code == 0 and "metadata store" in out, out)

    code, out, _err = run_cli("must not leak from the prefixed checkout", "--root", str(CHECKOUT))
    check("a sibling checkout sharing the name prefix is refused, so a substring cannot claim it",
          code == 0 and "must not leak" not in out, out)
finally:
    for key, value in ((transcript_search.ENV_SESSIONS_DIR, meta_sessions),
                       (transcript_search.ENV_TASK_DIR, meta_tasks)):
        if value is None:
            os.environ.pop(key, None)
        else:
            os.environ[key] = value

# --------------------------------------------- the store a build that writes no JSON uses
# The index is the reason a search is not blind here: this client keeps every message in SQLite and
# writes no `api_conversation_history.json` at all, so a file-only reader answers "no history" over a
# checkout whose whole conversation is on disk. The three answers are pinned apart - no index, an
# index with no session for this checkout, and the conversation - because only the middle one is
# worth retrying.
def index_db(name: str, rows: list[tuple[str, str, str, str, str, str]]) -> Path:
    """A scratch `session-search.db`: `(session_id, ordinal, workspace_root, role, content, started)`.

    Ordinals are explicit rather than a row counter, because the two shapes that matter are what the
    client actually writes: `-1` for the session's own metadata row, then 0 upward for its messages.
    """
    path = WORK / "db" / f"{name}.db"
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists():
        path.unlink()
    connection = sqlite3.connect(path)
    connection.execute(
        "create table session_search (session_id text, document_id text, ordinal text, role text, "
        "started_at text, workspace_root text, title text, content text)"
    )
    for position, (session, ordinal, workspace, role, content, started) in enumerate(rows):
        connection.execute(
            "insert into session_search values (?, ?, ?, ?, ?, ?, ?, ?)",
            (session, f"doc-{position}", ordinal, role, started, workspace, "", content),
        )
    connection.commit()
    connection.close()
    return path


INDEXED_CHECKOUT = WORK / "indexed-checkout"
INDEXED_CHECKOUT.mkdir(parents=True, exist_ok=True)
# The editor's own spelling, not the test's: the point is that both normalise to one checkout.
SPELLING = str(INDEXED_CHECKOUT.resolve()).replace("/", "\\")
db_path = index_db("with-session", [
    # The row an indexed session writes beside its messages, at ordinal -1: its content repeats the
    # opening prompt, so counting it as a message double-counts that prompt in every search.
    ("s1", "-1", SPELLING, transcript_search.SESSION_METADATA_ROLE, "the older question", "2026-12-10T09:00:00Z"),
    ("s1", "0", SPELLING, "user", "the older question", "2026-12-10T09:00:00Z"),
    ("s2", "0", SPELLING, "user", "Summarise this session as a note", "2026-12-10T10:00:00Z"),
    ("s2", "1", SPELLING, "assistant", "the newer answer from the index", "2026-12-10T10:00:00Z"),
    ("s3", "0", SPELLING.replace("\\", "/"), "assistant", "a newer session under the other spelling",
     "2026-12-10T11:00:00Z"),
])
os.environ[transcript_search.ENV_SESSION_DB] = str(db_path)
try:
    rows = transcript_search.history_rows(INDEXED_CHECKOUT)
    check("the session index is read for this checkout, so a build that writes no JSON is not blind",
          rows is not None and len(rows) == 1, str(rows))
    check("...and it is the newest session, whatever spelling the editor wrote the folder in",
          rows is not None and rows[0][1] == "a newer session under the other spelling", str(rows))
    check("...labelled with the client's own ordinal and role, so a hit can say where it came from",
          rows is not None and rows[0][0] == "s3/m0 assistant", str(rows))
    check("...and the label carries the session id, so a verdict names the session it actually read",
          rows is not None and rows[0][0].startswith("s3/"), str(rows))

    metadata = index_db("metadata-only", [
        ("s8", "-1", SPELLING, transcript_search.SESSION_METADATA_ROLE, "the opening prompt", "2026-12-10T15:00:00Z"),
        ("s8", "0", SPELLING, "assistant", "the one real message", "2026-12-10T15:00:00Z"),
    ])
    os.environ[transcript_search.ENV_SESSION_DB] = str(metadata)
    rows = transcript_search.history_rows(INDEXED_CHECKOUT)
    check("the session's own metadata row is not read as a message, so its prompt is counted once",
          rows is not None and [row[0] for row in rows] == ["s8/m0 assistant"], str(rows))

    os.environ[transcript_search.ENV_SESSION_DB] = str(index_db("trailing", [
        ("s5", "0", SPELLING + "\\", "assistant", "indexed with a trailing separator",
         "2026-12-10T13:00:00Z"),
    ]))
    trailing = transcript_search.history_rows(INDEXED_CHECKOUT)
    check("a workspace_root written with a trailing separator is still this checkout",
          trailing is not None and len(trailing) == 1, str(trailing))

    # The cap is a tail cap: a session longer than it keeps the end, where the summary just written
    # and the error being recovered both live. An oldest-first cap resumes on the opening instead.
    os.environ[transcript_search.ENV_SESSION_DB] = str(index_db("long-session", [
        ("s4", str(position), SPELLING, "user" if position % 2 == 0 else "assistant",
         f"message {position}", "2026-12-10T12:00:00Z")
        for position in range(6)
    ]))
    original_row_cap = transcript_search.MAX_DB_ROWS
    transcript_search.MAX_DB_ROWS = 3
    try:
        capped = transcript_search.history_rows(INDEXED_CHECKOUT)
    finally:
        transcript_search.MAX_DB_ROWS = original_row_cap
    check("a session past the row cap keeps its newest messages, in chronological order",
          capped is not None
          and [row[0] for row in capped] == ["s4/m3 assistant", "s4/m4 user", "s4/m5 assistant"],
          str(capped))

    # A `#` in the path is not decoration: pasted into a `file:` URI unescaped it ends the filename, so
    # the reader opened a different file and answered "no readable index" over a full one.
    hashed = WORK / "hash#dir" / "session-search.db"
    hashed.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(index_db("plain", [
        ("s6", "0", SPELLING, "assistant", "reachable through a hash in the path", "2026-12-10T14:00:00Z"),
    ]), hashed)
    os.environ[transcript_search.ENV_SESSION_DB] = str(hashed)
    through_hash = transcript_search.history_rows(INDEXED_CHECKOUT)
    check("an index path holding a `#` is opened, not mis-parsed into a different file",
          through_hash is not None and through_hash[0][1] == "reachable through a hash in the path",
          str(through_hash))

    os.environ[transcript_search.ENV_SESSION_DB] = str(index_db("other-workspace", [
        ("s9", "0", str(WORK / "somewhere-else"), "assistant", "not this checkout", "2026-12-10T11:00:00Z"),
    ]))
    check("an index holding no session for this checkout answers `[]`, not another workspace's text",
          transcript_search.history_rows(INDEXED_CHECKOUT) == [], "expected []")

    os.environ[transcript_search.ENV_SESSION_DB] = str(WORK / "db" / "absent.db")
    check("an index that does not exist answers None, so a caller can tell it from an empty one",
          transcript_search.history_rows(INDEXED_CHECKOUT) is None, "expected None")

    os.environ[transcript_search.ENV_SESSION_DB] = str(index_db("not-a-db", []))
    Path(os.environ[transcript_search.ENV_SESSION_DB]).write_text("this is not sqlite\n", encoding="utf-8")
    check("a database that is not one is None rather than a crash mid-check",
          transcript_search.history_rows(INDEXED_CHECKOUT) is None, "expected None")
finally:
    os.environ.pop(transcript_search.ENV_SESSION_DB, None)

check("a named task directory is never looked up in the index, because the caller said where to look",
      transcript_search.history_rows(None) is None, "expected None")

# ---------------------------------------------------------------- the index as the command's source
# The answers above are the library's; these are the tool's, because a caller types the command and
# reads one line - and `--locate` naming the index is how a session learns where its history is when
# the client writes no JSON transcript at all.
CLI_HISTORY = WORK / "cli-empty-history"
CLI_HISTORY.mkdir(parents=True, exist_ok=True)
previous_task_dir = os.environ.get(transcript_search.ENV_TASK_DIR)
os.environ[transcript_search.ENV_TASK_DIR] = str(CLI_HISTORY)
CLI_INDEX = index_db("cli", [
    ("c1", "0", SPELLING, "user", "the question about the unique constraint", "2026-12-10T12:00:00Z"),
    ("c1", "1", SPELLING, "assistant", "ERROR: duplicate key violates unique constraint",
     "2026-12-10T12:00:00Z"),
])
os.environ[transcript_search.ENV_SESSION_DB] = str(CLI_INDEX)
try:
    code, out, _err = run_cli("--locate", "--root", str(INDEXED_CHECKOUT))
    check("--locate names the session index when the client writes no JSON transcript",
          code == 0 and out.startswith("transcript: ") and CLI_INDEX.as_posix() in out
          and "2 message(s)" in out, out)

    code, out, _err = run_cli("unique constraint", "--root", str(INDEXED_CHECKOUT))
    check("a search reads the client's session index when there is no JSON transcript",
          code == 0 and "c1/m1 assistant" in out and "2 match(es)" in out, out)

    # `--list` answers "is there anything to search at all", so it must not report an empty machine
    # over an index holding a whole conversation: "nothing is recoverable" beside two searchable
    # messages sends a post-compaction turn away from the one command that would have found them.
    code, out, _err = run_cli("--list", "--root", str(INDEXED_CHECKOUT))
    check("--list names the session index instead of reporting nothing recoverable",
          code == 0 and "the session index" in out and "2 message(s)" in out
          and "nothing is recoverable" not in out, out)

    os.environ[transcript_search.ENV_SESSION_DB] = str(index_db("cli-other", [
        ("c9", "0", str(WORK / "someone-else"), "assistant", "another checkout's work",
         "2026-12-10T12:00:00Z"),
    ]))
    code, out, _err = run_cli("anything", "--root", str(INDEXED_CHECKOUT))
    check("an index with no session for this checkout says so, naming the file and the repair",
          code == 0 and "the session index" in out and "holds no session" in out, out)
finally:
    os.environ.pop(transcript_search.ENV_SESSION_DB, None)
    if previous_task_dir is None:
        os.environ.pop(transcript_search.ENV_TASK_DIR, None)
    else:
        os.environ[transcript_search.ENV_TASK_DIR] = previous_task_dir

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
