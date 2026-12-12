#!/usr/bin/env python3
"""Report a session that is re-reading instead of working, before the compaction loop drains it.

    python Tools/session_health.py
    python Tools/session_health.py --root .
    python Tools/session_health.py --explain
    python Tools/session_health.py --json

Why this exists: a compaction replaces the transcript with a summary and drops the file contents the
turn had already opened. The next turn re-opens them, one batch of whole files overflows the window,
and the client compacts again - measured once at 39 minutes, 221 `read_files` calls, 14.7 MB of tool
output and fifteen files opened 45 to 76 times each, while the summary it was resuming from claimed
the file tool was broken. A session cannot see its own window; it can see this report, which counts
what the conversation actually asked for.

Three signatures, three repairs: a path opened past `REPEAT_LIMIT` (stop - take a line range or a
symbol instead), a result past `HEAVY_RESULT_CHARS` (slice the file, never pull it whole), and
`COMPACTION_LIMIT` summaries in one session (the window is being replaced faster than the work lands).
Silent on a healthy session, because the card that prints it is otherwise six lines, and silent on a
client that kept no conversation for this checkout: a card prints only what it can prove.

The store is not re-derived here - `Tools/transcript_search.py` owns where history lives, so this tool
asks it for the newest conversation that names the checkout and counts what it finds.

Exit codes: 0 a verdict was produced (`no history` is an answer), 2 an argument it cannot use.
"""

from __future__ import annotations

import argparse
import json
import os
import pathlib
import re
import sys
from collections import Counter
from typing import NamedTuple

import transcript_search

# A path opened more times than this is a re-read rather than a read: the summary dropped its
# contents and the turn is rebuilding them a batch at a time. Eight is measured, not chosen - the
# session that looped opened its fifteen files 45 to 80 times each, while one that edited the same
# handful of tools in several passes stayed at 7. A line that fires on ordinary editing is a line the
# reader learns to skip, which costs more than the loop it would have caught.
REPEAT_LIMIT = 8
# The same ceiling `Tools/repo_mcp.py` warns at, so one session is never told two different numbers
# for "this result is too big" depending on which tool it asked.
HEAVY_RESULT_CHARS = 40_000
# Compactions in one session past this are the loop itself: each one is a window that filled before
# the work landed, and the summary it wrote is what the next turn has to work from.
COMPACTION_LIMIT = 3
# The summary a compaction leaves beside the conversation. It is a separate file with no position in
# the message array, so the count above only fires on a build that also inserts the summary as a
# message - this one does not, which is why the claim below is read from the file itself.
COMPACTION_SUFFIX = ".compaction.json"
# A poisoned summary: a tool named in the same breath as a claim that it answers nothing. The observed
# one read "`read_files` and `run_commands` return completely empty output. Do not call `read_files`
# or `run_commands` to inspect files" - written because a *directory* listing was empty, and obeyed
# because it was in the summary. Reading it back is what turns a claim into the one call that refutes it.
OUTAGE_CLAIM = re.compile(
    r"`?(read_files|run_commands|repo_search|repo_read_symbol)`?"
    r"[^.\n]{0,80}(?:completely empty|empty output|no output|returns? nothing|is broken|do not call)",
    re.IGNORECASE,
)
# A claim is only counted when the summary *asserts* it. The summary that follows a poisoned one quotes
# it back to report it ("saying `read_files` return completely empty output"), and a note that fires on
# the report instead of the claim is one the reader learns to skip - the failure this tool exists to
# avoid. So a match introduced by a reporting verb is a description of an old claim, not the state.
QUOTED_BEFORE = re.compile(
    r"\b(?:claim\w*|say(?:s|ing)?|said|quot\w*|report\w*|believ\w*|trust\w*|obey\w*|reads? as)\b",
    re.IGNORECASE,
)
# How far before a match the reporting verb has to be: one clause. Wide enough for "saying `read_files`",
# narrow enough that a verb in a previous bullet does not silence a real claim.
QUOTE_WINDOW = 60
# The tool whose arguments name the files a turn pulled in: the one signature counted here, because
# it is the one that refills a window by itself.
READ_TOOL = "read_files"
# The block types a client spells a tool call with, across the protocol revisions seen in this repo.
TOOL_CALL_TYPES = ("tool_use", "tool_call", "function_call")
TOOL_RESULT_TYPE = "tool_result"
# Where a repository path hides inside one `files` entry of a `read_files` call.
PATH_KEYS = ("path", "Path")
# Paths a report names before the rest becomes a count, so the card stays a screen.
MAX_PATHS = 3
# The opening line of the message an automatic compaction inserts in place of the transcript it
# replaced. Counted by text rather than by timing a gap between turns: a thought that took 20 seconds
# and a compaction that took 20 seconds look identical from the outside.
COMPACTION_MARKER = "Context summary:"
# The key `report` uses to say the store could not be re-read under it (a session writing itself).
UNREADABLE = "error"


class Measurement(NamedTuple):
    """What one conversation asked its window for, as numbers a caller can index by name."""

    messages: int
    read_calls: int
    characters: int
    heaviest: int
    heavy_results: int
    compactions: int
    opened: Counter[str]
    # How each counted path was spelled the first time it was opened. The count is keyed on
    # `normalized`, which folds case and separators, so the card would otherwise name a file
    # `card.gd` on a repository that spells it `Card.gd`.
    spellings: dict[str, str]


def blocks(message: object) -> list[dict]:
    """Every content block of one message, whichever shape the client wrote that message in.

    A message whose content is a plain string carries no tool call, so it answers with no blocks and
    costs no branch at every caller.
    """
    content = message.get("content") if isinstance(message, dict) else None
    if not isinstance(content, list):
        return []
    return [block for block in content if isinstance(block, dict)]


def normalized(path: str) -> str:
    """One spelling for a path, so one file opened two ways is one entry rather than two.

    A turn reaches a file through whatever spelling the call before left in its head - a forward-slash
    path, a backslash path, a `./` prefix - so a counter keyed on the raw string reports three single
    opens where the truth is one file opened three times, which is exactly the undercount that hides a
    loop. `normcase` folds the separators and, on Windows, the drive letter and the casing; elsewhere
    it leaves case alone, because two files may legitimately differ only there.
    """
    return os.path.normcase(path.replace("\\", "/"))


def read_paths(block: dict) -> list[str]:
    """The file arguments one `read_files` call asked for, in the order it asked for them."""
    arguments = block.get("input")
    if not isinstance(arguments, dict):
        return []
    entries = arguments.get("files")
    if not isinstance(entries, list):
        return []
    found: list[str] = []
    for entry in entries:
        if not isinstance(entry, dict):
            continue
        for key in PATH_KEYS:
            value = entry.get(key)
            if isinstance(value, str) and value.strip():
                found.append(value.strip())
                break
    return found


def summary_text(message: object) -> str:
    """The prose of one message: its `text` blocks joined, or its content when that is a plain string.

    Tool calls and tool results are excluded on purpose. A summary is prose, and the file it lives in
    also holds every turn that followed it, so a reader that took the whole file's text reported an old
    claim - quoted in a later reply that fixed it - as the claim this summary makes. A `tool_result` is
    what a tool answered rather than what the summarizer kept, and judging it as a summary is the same
    mistake one level down.
    """
    content = message.get("content") if isinstance(message, dict) else None
    if isinstance(content, str):
        return content
    parts: list[str] = []
    for block in blocks(message):
        text = block.get("text")
        if isinstance(text, str) and block.get("type") == "text":
            parts.append(text)
    return "\n".join(parts)


def is_compaction(message: object) -> bool:
    """Whether one message is the summary an automatic compaction inserted in place of a transcript.

    The marker has to *open* the prose, and the role has to be the user's, because that is how the
    client writes the replacement text: a turn that merely mentions "Context summary:" mid-sentence -
    a tool result reading this very file, say - is not a compaction, and counting it as one reported a
    window replaced more often than it was.
    """
    if not isinstance(message, dict) or message.get("role") != "user":
        return False
    return summary_text(message).lstrip().startswith(COMPACTION_MARKER)


def measure(messages: list) -> Measurement:
    """What one conversation asked its window for: repeats, heavy results, and compactions.

    Every number is read from the transcript the client already wrote, never inferred from a timing,
    so a report can be argued with instead of trusted.
    """
    opened: Counter[str] = Counter()
    spellings: dict[str, str] = {}
    read_calls = 0
    heavy = 0
    heaviest = 0
    total = 0
    compactions = 0
    for message in messages:
        if is_compaction(message):
            compactions += 1
        for block in blocks(message):
            kind = block.get("type")
            if kind == TOOL_RESULT_TYPE:
                size = len(str(block.get("content", "")))
                total += size
                heaviest = max(heaviest, size)
                heavy += 1 if size > HEAVY_RESULT_CHARS else 0
                continue
            if kind not in TOOL_CALL_TYPES or block.get("name") != READ_TOOL:
                continue
            read_calls += 1
            for path in read_paths(block):
                key = normalized(path)
                opened[key] += 1
                spellings.setdefault(key, path)
    return Measurement(
        messages=len(messages),
        read_calls=read_calls,
        characters=total,
        heaviest=heaviest,
        heavy_results=heavy,
        compactions=compactions,
        opened=opened,
        spellings=spellings,
    )


def outage_claim(text: str) -> str:
    """The tool `text` asserts is unusable, or `""` when it asserts none.

    Advisory rather than evidence: a summary is allowed to be wrong about a tool, and naming the claim
    before the next turn acts on it is the whole point of this tool. A match introduced by a reporting
    verb is the summary *describing* an earlier claim - the shape a session writes after it fixed the
    loop - so it is skipped rather than reported as the state to act on. `Tools/verify_summary.py`
    reuses this function, so the note it prints and the line this card prints cannot disagree.
    """
    for found in OUTAGE_CLAIM.finditer(text):
        before = text[max(0, found.start() - QUOTE_WINDOW) : found.start()]
        if QUOTED_BEFORE.search(before):
            continue
        return found.group(1)
    return ""


def summary_claim(history: pathlib.Path) -> str:
    """The tool the newest compaction summary beside `history` claims is broken, or `""` for none.

    Only the newest summary is judged: it is the one the session is currently working from, so an old
    summary that once claimed a tool was unusable is history rather than the state to act on. Within it,
    only the summary messages are read - the file keeps the turns that followed the summary too, and
    reading them as text reported the previous session's claim, quoted in a reply that fixed it, as
    this session's live problem.
    """

    def newest_first(path: pathlib.Path) -> float:
        """The mtime a sort needs, or a value that keeps an unreadable file out of the way."""
        try:
            return path.stat().st_mtime
        except OSError:
            return 0.0

    summaries = sorted(
        history.parent.glob(f"*{COMPACTION_SUFFIX}"), key=newest_first, reverse=True
    )
    for path in summaries[:1]:
        try:
            payload = json.loads(path.read_text(encoding="utf-8", errors="replace"))
        except (OSError, json.JSONDecodeError):
            return ""
        messages = payload.get("messages") if isinstance(payload, dict) else payload
        if not isinstance(messages, list):
            return ""
        for message in messages:
            if is_compaction(message):
                claim = outage_claim(summary_text(message))
                if claim:
                    return claim
        return ""
    return ""


def verdicts(measured: Measurement, limit: int = MAX_PATHS, claim: str = "") -> list[str]:
    """The `loop-guard:` lines one session earns, most load-bearing first; empty when it is healthy."""
    lines: list[str] = []
    if claim:
        # First, because it is the cause of everything below it rather than a symptom of it.
        lines.append(
            f"loop-guard: the compaction summary claims `{claim}` answers nothing - one call settles "
            "that, and obeying the claim is usually what produced the batch below"
        )
    repeats = [
        (path, count) for path, count in measured.opened.most_common(limit) if count > REPEAT_LIMIT
    ]
    if repeats:
        named = ", ".join(
            f"{pathlib.Path(measured.spellings.get(path, path)).name} {count}x"
            for path, count in repeats
        )
        lines.append(
            f"loop-guard: {named} in this session - stop re-opening them; take a line range "
            "(`repo_read_symbol`) or record what the file answered (`repo_session` mode: finding)"
        )
    if measured.heavy_results:
        lines.append(
            f"loop-guard: {measured.heavy_results} result(s) past {HEAVY_RESULT_CHARS // 1000}k "
            f"characters, heaviest {measured.heaviest // 1000}k - one batch that size refills the "
            "window and the next compaction drops everything it bought"
        )
    if measured.compactions >= COMPACTION_LIMIT:
        lines.append(
            f"loop-guard: {measured.compactions} compaction summaries in {measured.messages} "
            "messages - synthesise from what is already recorded instead of gathering more context"
        )
    return lines


def report(root: pathlib.Path, limit: int = MAX_PATHS) -> tuple[list[str], dict[str, object]]:
    """This checkout's newest session as `(verdict lines, the numbers they were read from)`.

    The document always carries `history` (`None` when no conversation names the checkout),
    `loop_guard`, and - only when the store was rewritten under this run - `error`, so a caller
    parsing it never has to guess which absence it is holding. `history` rather than a falsy marker
    key, because absent and `None` are indistinguishable through `.get`.
    """
    absent: dict[str, object] = {"history": None, "checkout": root.as_posix(), "loop_guard": []}
    chosen = transcript_search.choose_transcript(None, root)
    if chosen is None:
        return [], absent
    path, rows = chosen
    try:
        payload = json.loads(path.read_text(encoding="utf-8", errors="replace"))
    except (OSError, json.JSONDecodeError):
        # It parsed for the checkout gate a moment ago, so a failure here is a file rewritten under
        # this run - a session writing itself. Reporting nothing is honest; a number would be stale.
        return [], {**absent, "history": path.as_posix(), UNREADABLE: "unreadable"}
    messages = payload.get("messages") if isinstance(payload, dict) else payload
    if not isinstance(messages, list):
        messages = []
    measured = measure(messages)
    claim = summary_claim(path)
    lines = verdicts(measured, limit, claim)
    document = {
        "history": path.as_posix(),
        # The row count comes from the reader, so a store that dropped a message still shows the
        # size of the conversation the numbers above were taken from.
        "rows": len(rows),
        "messages": measured.messages,
        "read_calls": measured.read_calls,
        "characters": measured.characters,
        "heaviest": measured.heaviest,
        "heavy_results": measured.heavy_results,
        "compactions": measured.compactions,
        "summary_claim": claim,
        # Keyed by `normalized`, so a caller re-checking a path sees one entry per file rather than one
        # per spelling - the count is the evidence, and three spellings of one file is not.
        "opened": dict(measured.opened.most_common(limit)),
        "loop_guard": lines,
    }
    return lines, document


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="Report a session that is re-reading instead of working.",
    )
    parser.add_argument("--root", default="", help="repository root (default: this file's parent)")
    parser.add_argument(
        "--limit", type=int, default=MAX_PATHS, help="paths named before the rest is a count"
    )
    parser.add_argument(
        "--explain",
        action="store_true",
        help="say when there is no history or nothing repeated, instead of printing nothing",
    )
    parser.add_argument("--json", action="store_true", help="machine-readable verdict")
    arguments = parser.parse_args(argv)

    root = (
        pathlib.Path(arguments.root).resolve()
        if arguments.root.strip()
        else pathlib.Path(__file__).resolve().parent.parent
    )
    if not root.is_dir():
        print(f"session_health.py: {root} is not a directory", file=sys.stderr)
        return 2
    lines, document = report(root, max(arguments.limit, 1))
    if arguments.json:
        print(json.dumps(document, indent=2, default=str))
        return 0
    for line in lines:
        print(line)
    # The card that calls this prints every line it gets, so the absence of a verdict is silence: only
    # a reader who asked for an explanation is told which absence it was.
    if lines or not arguments.explain:
        return 0
    if document.get("history") is None:
        print(f"no history: this client kept no conversation that names {root.as_posix()}")
        print("next: nothing was deleted here - `Tools/transcript_search.py --list` names what exists")
        return 0
    if document.get(UNREADABLE):
        print(f"unreadable: {document['history']} was rewritten while it was being read - re-run")
        return 0
    print(
        f"healthy: {document['rows']} row(s), {document['read_calls']} read call(s), "
        f"{document['characters']} character(s) of tool output"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
