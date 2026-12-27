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
Eight more were added when the red team scored the rules against synthetic malfunctions: the session's
cumulative characters against the round trip it was planned at, its total read calls however the
paths rotate, assistant prose that outweighs its tool output, a run of tool calls with no edit in it,
a file edited repeatedly without a read, a streak of error results, repeated `no matches`, and the
areas a session opened that its recorded goal never names
(`.agents/runbooks/guardrail-redteam-cases.md`). Two more came from the transcripts themselves: a run of
identical `(tool, arguments)` calls, which is the shape the *client's own* stall guard stops a turn on at
five, and a result that outlived the harness's timeout. A message that leaks a model control token or
repeats one short line in a row is a provider that degenerated - not a loop in the window, but the window
being poisoned, so the next turn re-reads the garbage instead of the work. Silent on a healthy
session, because the card that prints it is otherwise six lines, and silent on a client that kept no
conversation for this checkout: a card prints only what it can prove.

A reading comes from the `metrics` the client writes beside each turn, because the store this client
writes overwrites its own summary file: the count of files says one however many times the window was
replaced, while the transcript still proves each replacement. A drop of half the window is one
whatever the cache says; a smaller drop counts only when nothing was served from cache, because a
prefix that still answered from it was trimmed, not thrown away. A provider that loses its cache is
billed like a loop without being one, so the two are counted apart, and the spend is read per model:
the same paragraph costs ~45x more on the preset than on the flash model.

The store is not re-derived here - `Tools/transcript_search.py` owns where history lives, so this tool
asks it for the newest conversation that names the checkout and counts what it finds.

Exits 0 when the session is quiet or the evidence says nothing; `--strict` turns any verdict into exit
1, for a caller that wants to gate on it. No stop gate calls that form today (`Tools/verify_done.ps1`).

Exit codes: 0 a verdict was produced (`no history` is an answer), 1 `--strict` and a verdict fired,
2 an argument it cannot use.
"""

from __future__ import annotations

import argparse
import json
import os
import pathlib
import posixpath
import re
import sys
import time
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
# SHARE: a drop past this with no cache read is a replacement; a cached drop this small is a trim.
COMPACTION_KEEP_SHARE = 0.70
# HALVE: cached or not, a window that halved cannot be growth - a replacement keeps only a tail.
COMPACTION_HALVE_SHARE = 0.50
# FLOOR: below this input, a missing cache read is a cold start rather than a billed window.
CACHE_MISS_FLOOR = 20_000
# DROP: a cache that kept under a quarter of what it served last turn re-bills like a full miss.
CACHE_DROP_SHARE = 0.25
# STALE: a transcript this old is a finished session; a fresh turn must not inherit its alarm.
LIVE_STALE_SECONDS = 6 * 60 * 60
# LIVE: an edit loop prints only what a turn can act on; cost >= 2 fired on 0 of 231 healthy runs.
LIVE_COST_FLOOR = 2.0
LIVE_CACHE_MISSES = 5
LIVE_ERROR_STREAK = 5
LIVE_REPEAT_LIMIT = 24
# PREMIUM: flash ~$0.001-0.012/turn, preset/carbon from ~$0.024; $0.02 splits them.
PREMIUM_COST_PER_TURN = 0.02
# RAW: raw rows split cache from input; cache read near 9x inp clears this, a token or two does not.
RAW_WINDOW_MARGIN = 1.05
# One round trip's worth of context, in characters. A task is scoped at 40k tokens and this
# repository's own conversion is 4 characters per token (`Tools/context_budget.py`), so a session
# past this has spent more than the round trip it was planned at. `verdicts()` prints the multiple,
# because the raw total says nothing about the plan it broke.
PLAN_CHARS = 160_000
# Reads across the whole session, not one path. A rotating set of files that never crosses
# `REPEAT_LIMIT` is still 200 reads: that is the loop wearing a disguise, and 40 calls is where a
# session that is working stops and one that is re-reading starts.
SESSION_READ_CALLS = 40
# Assistant prose that *outweighs* the tool output is the drift signal - the window is being spent
# re-deriving instead of on evidence. Both tests have to hold, because a long answer over a long
# investigation is ordinary work and a floor on its own would fire on it.
PROSE_FLOOR_CHARS = 120_000
# Tool calls with no edit between them: a search or a symbol read that keeps asking the same
# question again. Thirty is generous for exploring before the first edit; a spin of sixty is not.
SPIN_LIMIT = 30
# Edits to one path with no read between them. Past two, the session is undoing its own fix: a
# revert is one edit whose `old_text` is the previous call's `new_text`.
EDIT_REPEAT_LIMIT = 2
# Consecutive error results. Two is where `Tools/devloop.ps1` draws its breaker; three here,
# because a transcript keeps the retries and not the thinking between them.
ERROR_STREAK_LIMIT = 3
# LIMIT: the client stops a turn at five identical calls, so three names the loop in time.
IDENTICAL_CALL_LIMIT = 3
# WHY: only a shell answer times out; an editor echo of this note counted as five timeouts once.
HANG_MARKER = re.compile(
    r"still (?:starting or )?running after \d+ ?seconds[^.\n]{0,120}proceeded while leaving it running"
    r"|\btool call timed out\b|\bcall timed out after \d+",
    re.IGNORECASE,
)
# WHY: two spellings of one shell - `run_commands` in this client, `execute_command` in stock Cline.
SHELL_CALL_TOOLS = frozenset({"run_commands", "execute_command"})
# WHY: the harness prefixes its note, so a command that merely printed the sentence stays out.
HANG_WINDOW = 240
# Searches answered `no matches`. A name the index in `Docs/symbols.tsv` cannot resolve does not
# exist in this tree, and the third miss is where "search harder" stops being plausible.
EMPTY_SEARCH_LIMIT = 3
# Top-level areas a session opened while a goal was recorded that names none of them.
SCOPE_AREAS_LIMIT = 3
# The tools that change a file: the client's own editor, plus the names that still reach a
# transcript in this repository's history. A name not on the list is a call, never an edit.
EDIT_TOOLS = frozenset({
    "editor", "replace_in_file", "write_to_file", "multi_replace_in_file", "apply_patch",
    "insert_content",
})
# The words a search tool answers with when it found nothing at all.
NO_MATCHES = re.compile(r"^\s*no matches\b", re.IGNORECASE)
# LEAK: a `▁` word-boundary marker is never prose; one transcript degenerated into 204k characters.
WORD_BOUNDARY = re.compile(r"\u2581")
# LEAK: `<|...|>` repeats only in a leak; a quotation writes it in backticks, stripped first.
CONTROL_TOKEN = re.compile(r"<[|\uff5c][^<>\n]{0,60}[|\uff5c]>")
CONTROL_TOKEN_LIMIT = 10
INLINE_CODE = re.compile(r"`[^`\n]*`")
# LOOP: the same short line this many times in a row is a generation loop, not a list.
REPEAT_COLLAPSE_LINES = 20
REPEAT_COLLAPSE_WIDTH = 40
REPEAT_COLLAPSE_MIN_WIDTH = 4
# Generated state rather than a working area: a session reading its own reports or the generated
# index is not out of scope.
GENERATED_AREAS = frozenset({"reports", "docs", ".godot", "trash", "__pycache__"})
# The session's one-line goal, written by `Tools/session_context.ps1 -Intent` and read by the boot
# card, `Tools/verify_done.ps1` and `Tools/verify_summary.py` - which calls `session_intent()` below
# rather than reading the file a second way, so one line cannot be read two different ways.
SESSION_INTENT = pathlib.Path("reports") / "session_intent.txt"
# The summary a compaction leaves beside the conversation. It is a separate file with no position in
# the message array, so a count that read only the messages answered zero on the one store this client
# writes - which is why `report` counts these files as well as any inline marker, and reads the claim
# from the newest of them.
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
# The same claim in the summarizer's own words, which is the shape that actually starts the loop: a
# summary that hit one empty answer writes "file inspection tools are unresponsive" or "the file
# reader is not working", naming no tool the pattern above knows, so the claim the next turn obeys went
# unwarned. Read as (subject window, denying verb) rather than as one phrase list, because the verb is
# the part a paraphrase keeps - a summary that denies a tool is a claim whatever noun it reaches for.
OUTAGE_VERB = re.compile(
    r"\b(?:unresponsive|not responding|not working|unavailable|returns? nothing|returns? no "
    r"output|answers? nothing|empty output|completely empty|fails?|failed|timed out|broken|"
    r"do not call|unusable)\b",
    re.IGNORECASE,
)
OUTAGE_SUBJECT = re.compile(
    r"`?(read_files|run_commands|repo_search|repo_read_symbol)`?"
    r"|\b(file (?:inspection )?tools?|file readers?|read(?:ing)? tools?|the reader)\b",
    re.IGNORECASE,
)
# Half a sentence back, so the subject belongs to the clause the verb is in: a word this far away is
# about something else, and a claim attributed to the wrong subject is a line the reader learns to skip.
OUTAGE_SUBJECT_WINDOW = 120
# A claim is only counted when the summary *asserts* it. The summary that follows a poisoned one quotes
# it back to report it ("saying `read_files` return completely empty output"), and a note that fires on
# the report instead of the claim is one the reader learns to skip - the failure this tool exists to
# avoid. So a match introduced by a reporting verb is a description of an old claim, not the state.
QUOTED_BEFORE = re.compile(
    r"\b(?:claim\w*|say(?:s|ing)?|said|quot\w*|report\w*|believ\w*|trust\w*|obey\w*|reads? as)\b",
    re.IGNORECASE,
)
# How far before a match the reporting verb has to be: one clause. Wide enough for "saying
# `read_files` and `run_commands`", narrow enough that a verb in a previous bullet does not silence a
# real claim of its own.
QUOTE_WINDOW = 60
# What ends a quotation. A reporting verb has to hold the claim as its object, so a sentence boundary
# or a clause separator between the two means the verb describes something else: "the user reported a
# bug yesterday; read_files returns nothing" reports a bug and asserts an outage, and the wide window
# above read the semicolon as the verb's object and silenced the live claim.
CLAUSE_BREAK = re.compile(r"[,;:.!?\n]")
# The tool whose arguments name the files a turn pulled in: the one signature counted here, because
# it is the one that refills a window by itself.
READ_TOOL = "read_files"
# The other doors to the same bytes. A client offers several, and a session that has one command in
# hand re-reads a file through the shell forever without calling `read_files` again - measured as a
# fifty-read loop that a `read_files`-only rule answered with `read_calls: 0`. Counted by the file the
# call names, not by the tool, because the file is what a window is filled with.
SHELL_READ_TOOLS = frozenset({"run_commands"})
PATH_READ_TOOLS: dict[str, tuple[str, ...]] = {"repo_read_symbol": ("path",)}
# The shell verbs that pull a file *in*. Keyed on the verb because a path alone says nothing about
# direction: `Set-Content X` writes and `Get-Content X` reads, and counting a write as a read would
# report an edit as a loop. Deliberately short: a verb not on this list is a miss, never a false line.
SHELL_READ_VERBS = frozenset({
    "get-content", "gc", "cat", "type", "more", "head", "tail", "bat", "less",
    "select-string", "findstr", "rg", "grep",
})
COMMAND_SPLIT = re.compile(r"[;|&\n\r]+")
# A token that names a file rather than a flag or a bare directory: a separator and an extension.
PATH_TOKEN = re.compile(r"[A-Za-z0-9_.\-]*[/\\][A-Za-z0-9_.\-]*\.[A-Za-z0-9]{1,8}(?![A-Za-z0-9])")
# The block types a client spells a tool call with, across the protocol revisions seen in this repo.
TOOL_CALL_TYPES = ("tool_use", "tool_call", "function_call")
TOOL_RESULT_TYPE = "tool_result"
# The block a model writes its own reasoning in. It was unmeasured until RT-04: a session can spend
# its whole window re-deriving the same analysis while every tool result stays small.
TEXT_TYPE = "text"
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


class ModelSpend(NamedTuple):
    """One model's share of a session: what it was asked, what it cost, and how much was cached."""

    model: str
    turns: int
    cost: float
    input_tokens: int
    cache_read_tokens: int
    cache_hit_pct: float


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
    # Assistant prose, which no earlier rule weighed: the window can fill with re-derivation while
    # every tool result stays small (RT-04).
    assistant_chars: int = 0
    # Tool calls, edits, and the longest run of calls between two edits - the progress signal the
    # read counters never looked for (RT-07, RT-09).
    tool_calls: int = 0
    edits: int = 0
    spin: int = 0
    # The path edited most often without a read between it, and how many edits that took.
    edit_path: str = ""
    edit_repeat: int = 0
    # Answers that failed and searches that found nothing: cheap in characters, expensive in turns
    # (RT-10, RT-11).
    error_streak: int = 0
    empty_searches: int = 0
    # The top-level areas this session opened, in first-seen order (RT-12).
    areas: tuple[str, ...] = ()
    # RT-23: the longest identical (tool, arguments) run, and the tool it repeated.
    identical_streak: int = 0
    identical_tool: str = ""
    # RT-23: shell answers past the harness timeout - a detached job never run, or an unset git pager.
    hangs: int = 0
    # The window replacements the transcript proves when the store overwrote its summary file.
    inferred_compactions: int = 0
    # Runs where the provider stopped answering from cache while the input still grew.
    provider_cache_misses: int = 0
    # Spend from `metrics.cost`, per model: one preset turn buys ~45 turns of the flash model.
    total_cost: float = 0.0
    models: tuple[ModelSpend, ...] = ()
    # WHY: the spend advice follows the model on the last turn, not whichever spent most over the run.
    active_model: str = ""
    # DEGENERATE: the provider degenerated, so every turn after it re-reads the poisoned ones.
    degenerate: int = 0


def blocks(message: object) -> list[dict]:
    """Every content block of one message, whichever shape the client wrote that message in.

    A message whose content is a plain string carries no tool call, so it answers with no blocks and
    costs no branch at every caller.
    """
    content = message.get("content") if isinstance(message, dict) else None
    if not isinstance(content, list):
        return []
    return [block for block in content if isinstance(block, dict)]


def normalized(path: str, root: pathlib.Path | None = None) -> str:
    """One spelling for a path, so one file opened two ways is one entry rather than two.

    A turn reaches a file through whatever spelling the call before left in its head - a forward-slash
    path, a backslash path, a `./` prefix, a doubled separator, a `..` detour - so a counter keyed on
    the raw string reports five single opens where the truth is one file opened forty times, which is
    exactly the undercount that hides a loop. `normpath` folds the separators and the dot segments,
    `normcase` folds the drive letter and - on Windows only, because elsewhere two files may
    legitimately differ there - the casing. With `root`, an absolute path inside it becomes the same
    root-relative key the short spelling gets, so the two cannot count as different files.
    """
    folded = os.path.normcase(posixpath.normpath(path.replace("\\", "/").strip()))
    if root is not None:
        base = os.path.normcase(root.as_posix())
        if folded == base:
            folded = "."
        elif folded.startswith(base) and folded[len(base) : len(base) + 1] in ("\\", "/"):
            # `normcase` spells the separator the platform's way, so the tail is trimmed rather than
            # compared against a hardcoded one.
            folded = folded[len(base) :].lstrip("\\/") or "."
    return folded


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


def named_paths(block: dict, keys: tuple[str, ...]) -> list[str]:
    """The one file a reader tool names in its arguments, for the tools that take a path directly."""
    arguments = block.get("input")
    if not isinstance(arguments, dict):
        return []
    found: list[str] = []
    for key in keys:
        value = arguments.get(key)
        if isinstance(value, str) and value.strip():
            found.append(value.strip())
    return found


def shell_read_paths(block: dict) -> list[str]:
    """The files one `run_commands` call reads, judged by the verb the command starts with.

    The shell is the second door to the same bytes, and the one a session with a command already in
    hand prefers: fifty `Get-Content Core/Card.gd` calls are one file read fifty times and answered
    `read_calls: 0` by a rule that knew only `read_files`. Split on the operators that begin a new
    command, take the first word of each, and read the path-shaped tokens only when that word is a
    read verb - so a write, a build and a search with no file argument stay invisible, which is the
    direction a false line here would cost most.
    """
    arguments = block.get("input")
    if not isinstance(arguments, dict):
        return []
    commands = arguments.get("commands")
    if not isinstance(commands, list):
        return []
    found: list[str] = []
    for command in commands:
        if not isinstance(command, str):
            continue
        for segment in COMMAND_SPLIT.split(command):
            words = segment.split()
            if not words or words[0].lower().lstrip("&") not in SHELL_READ_VERBS:
                continue
            found.extend(PATH_TOKEN.findall(segment))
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


def call_paths(block: dict) -> list[str]:
    """The files one tool call pulled in, whichever door it came through; empty when it read none."""
    name = block.get("name")
    if name == READ_TOOL:
        return read_paths(block)
    if name in SHELL_READ_TOOLS:
        return shell_read_paths(block)
    if name in PATH_READ_TOOLS:
        return named_paths(block, PATH_READ_TOOLS[name])
    return []


def edit_target(block: dict) -> str:
    """The file one edit call changes, or `""` when its arguments name none.

    Read through `PATH_KEYS`, the same keys a reader names its file with, because the client's editor
    and its readers agree on the argument: a rule that looked for another spelling would count a
    session's edits as none.
    """
    return next(iter(named_paths(block, PATH_KEYS)), "")


def area_of(key: str) -> str:
    """The top-level area of one normalized path, or `""` for a key that names no area.

    `Core/Card.gd` is `Core`; an absolute key outside the checkout (`C:/...` on Windows) has no
    repository area, and generated output (`reports/`, `Docs/`) is where a session's own evidence
    lives rather than where it went out of scope. Both separators split here: `normcase` spells the
    separator the platform's way, so a Windows key is `tools\\card.py` and splitting on `/` alone
    answered the whole path as one "area" - twelve files in one folder read as twelve areas (RT-25).
    """
    head = re.split(r"[/\\]", key, maxsplit=1)[0]
    if not head or ":" in head or head in (".", ".."):
        return ""
    return "" if head.lower() in GENERATED_AREAS else head


def session_intent(root: pathlib.Path) -> str:
    """The goal `-Intent` recorded for this checkout, or `""` when the session never stated one.

    One line, like every other reader of the file, and the reader `Tools/verify_summary.py` calls
    for its intent probe - so the goal a summary is judged against and the goal this card compares
    the opened areas with are the same string.
    """
    path = root / SESSION_INTENT
    if not path.is_file():
        return ""
    try:
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    except OSError:
        return ""
    return next((line.strip() for line in lines if line.strip()), "")


def count_metric(value: object) -> int:
    """One `metrics` count as an int; a missing or malformed one is zero rather than a crash.

    The client writes these numbers, and a build that omits one or spells it as a string must not
    turn the card that reports a loop into a traceback on the boot card.
    """
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return 0
    return int(value)


def cost_metric(value: object) -> float:
    """One `metrics.cost` as a float; a client that reports no price reads as unpriced, not free."""
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return 0.0
    return float(value)


def _departed_recovers(
    series: list[tuple[str, int, int]], start: int, departed: str, departed_window: int
) -> bool:
    """Whether the model a switch left behind comes back at its old size - a Plan excursion, not a drop."""
    if not departed or not departed_window:
        return False
    for model, window, _cached in series[start + 1 :]:
        if model == departed:
            return window >= departed_window * COMPACTION_KEEP_SHARE
    return False


def _compaction_events(series: list[tuple[str, int, int]]) -> tuple[int, int]:
    """Inferred window replacements and partial cache cliffs, from one `(model, window, cached)` per turn.

    A replacement throws the window away once, but a session can see that one throw from two models
    (Act 271k -> Plan 27k -> Act 71k), so a confirmed replacement clears every model's baseline and is
    counted once. A drop on a switch is that throw only when the model it switched away from does not
    come back at its old size: a Plan excursion returning to the full window (355k -> 30k -> 423k) is
    the same conversation, not a replacement. A same-model drop is the sawtooth an overwritten summary
    hides. A cache read falling under a quarter with the input still past the floor re-bills as a miss.
    A live prefix ending inside an excursion has no return turn yet, so it reads the switch as a drop
    until the departed model reappears - the count can step back once rather than over-report.
    """
    inferred = 0
    cache_misses = 0
    last_by_model: dict[str, int] = {}
    previous_model = ""
    previous_window = 0
    previous_cached = 0
    for index, (model, window, cached) in enumerate(series):
        same = model == previous_model
        baseline = previous_window if same else last_by_model.get(model, 0)
        replaced = (baseline and window < baseline * COMPACTION_HALVE_SHARE) or (
            same and cached == 0 and baseline and window < baseline * COMPACTION_KEEP_SHARE
        )
        if replaced and not (not same and _departed_recovers(series, index, previous_model, previous_window)):
            inferred += 1
            last_by_model.clear()
            last_by_model[model] = window
            previous_model, previous_window, previous_cached = model, window, cached
            continue
        if (
            same
            and previous_window > CACHE_MISS_FLOOR
            and previous_cached > 0
            and cached < previous_cached * CACHE_DROP_SHARE
        ):
            cache_misses += 1
        previous_model, previous_window, previous_cached = model, window, cached
        last_by_model[model] = window
    return inferred, cache_misses


def leaks_control_token(text: str) -> bool:
    """Whether a text carries a model control token rather than naming one in prose.

    `▁` is never prose, so it is a leak on sight; `<|...|>` is how a session writes a token down,
    so it only counts when it repeats past what a quotation would. A session that quotes one writes it
    in backticks, so the inline code is removed before either search.
    """
    bare = INLINE_CODE.sub("", text)
    if WORD_BOUNDARY.search(bare):
        return True
    return len(CONTROL_TOKEN.findall(bare)) >= CONTROL_TOKEN_LIMIT


def collapses(text: str) -> bool:
    """Whether a text repeats one short line `REPEAT_COLLAPSE_LINES` times in a row.

    A generation loop is not a long answer: it is one line emitted again and again after the model
    stopped generating, so it is counted by the line, never by the character. The run has to be
    unbroken and the line has to carry words - a code block legitimately holds twenty `}` lines and
    a report legitimately repeats a rule, so neither is a loop.
    """
    run = 0
    previous = ""
    for line in text.splitlines():
        stripped = line.strip()
        if not stripped:
            continue
        short = REPEAT_COLLAPSE_MIN_WIDTH <= len(stripped) <= REPEAT_COLLAPSE_WIDTH
        run = run + 1 if short and stripped == previous else 1
        previous = stripped
        if run >= REPEAT_COLLAPSE_LINES:
            return True
    return False


def measure(messages: list, root: pathlib.Path | None = None) -> Measurement: # noqa: C901 - legacy: complexity 29, do not grow
    """What one conversation asked its window for: repeats, heavy results, compactions and spend.

    Every number is read from the transcript the client already wrote, never inferred from a timing,
    so a report can be argued with instead of trusted. A read is counted by the file it names rather
    than by the tool: `read_files`, a shell verb that prints a file, and a symbol read are three doors
    to one window, and a rule that watched only the first was blind to a fifty-read loop. `root` keys
    the counts root-relative, so an absolute path and a short one are one file. The `metrics` beside
    each turn are what a window replacement and a provider cache loss are told apart by, and they are
    also the only record of what the session cost.
    """
    opened: Counter[str] = Counter()
    spellings: dict[str, str] = {}
    read_calls = 0
    heavy = 0
    heaviest = 0
    total = 0
    compactions = 0
    prose = 0
    calls = 0
    edits = 0
    spin = 0
    spin_worst = 0
    edit_streak = 0
    edit_worst = 0
    edit_key = ""
    edit_worst_key = ""
    failures = 0
    failure_worst = 0
    misses = 0
    hangs = 0
    last_signature: str = ""
    same_run = 0
    same_worst = 0
    same_tool = ""
    call_names: dict[str, str] = {}
    areas: list[str] = []
    inferred = 0
    cache_misses = 0
    active_model = ""
    degenerate = 0
    # WHY: a raw row reports the cache apart from input, so the format is read once per model.
    raw_window_models: set[str] = set()
    series: list[tuple[str, int, int]] = []
    for message in messages:
        metered = message.get("metrics") if isinstance(message, dict) else None
        if not isinstance(metered, dict):
            continue
        model = str((message.get("modelInfo") or {}).get("id") or "")
        tokens = count_metric(metered.get("inputTokens"))
        cached = count_metric(metered.get("cacheReadTokens"))
        cache_write = count_metric(metered.get("cacheWriteTokens"))
        if tokens and cached + cache_write > tokens * RAW_WINDOW_MARGIN:
            raw_window_models.add(model)
    spend: dict[str, list[float]] = {}
    for message in messages:
        if is_compaction(message):
            compactions += 1
        metered = message.get("metrics") if isinstance(message, dict) else None
        if isinstance(metered, dict):
            model = str((message.get("modelInfo") or {}).get("id") or "")
            tokens = count_metric(metered.get("inputTokens"))
            cached = count_metric(metered.get("cacheReadTokens"))
            cache_write = count_metric(metered.get("cacheWriteTokens"))
            window = tokens + cached + cache_write if model in raw_window_models else tokens
            active_model = model or "unknown"
            # WHY: a malformed zero-token turn is not a window, so it never joins the drop series.
            if window:
                series.append((model, window, cached))
            row = spend.setdefault(model or "unknown", [0.0, 0.0, 0.0, 0.0])
            row[0] += 1
            row[1] += cost_metric(metered.get("cost"))
            row[2] += window
            row[3] += cached
        edited_here: set[str] = set()
        for block in blocks(message):
            kind = block.get("type")
            if kind == TOOL_RESULT_TYPE:
                body = str(block.get("content", ""))
                size = len(body)
                total += size
                heaviest = max(heaviest, size)
                heavy += 1 if size > HEAVY_RESULT_CHARS else 0
                # WHY: judged by the call it answers, not by its text - see SHELL_CALL_TOOLS.
                linked = block.get("tool_use_id")
                from_shell = not isinstance(linked, str) or call_names.get(linked) in SHELL_CALL_TOOLS
                if from_shell and HANG_MARKER.search(body[:HANG_WINDOW]):
                    hangs += 1
                # A failure costs no characters and a great many turns, so it is counted rather
                # than weighed: thirty retries are the storm whatever each one printed.
                if block.get("is_error"):
                    failures += 1
                    failure_worst = max(failure_worst, failures)
                else:
                    failures = 0
                if NO_MATCHES.match(body):
                    misses += 1
                continue
            if kind == TEXT_TYPE:
                text = block.get("text")
                if isinstance(text, str):
                    prose += len(text)
                    if leaks_control_token(text) or collapses(text):
                        degenerate += 1
                continue
            if kind not in TOOL_CALL_TYPES:
                continue
            calls += 1
            name = block.get("name")
            signature = f"{name}\x00{json.dumps(block.get('input'), sort_keys=True, default=str)}"
            if signature == last_signature:
                same_run += 1
            else:
                last_signature = signature
                same_run = 1
            if same_run > same_worst:
                same_worst = same_run
                same_tool = str(name)
            call_id = block.get("id")
            if isinstance(call_id, str):
                call_names[call_id] = str(name)
            paths = call_paths(block)
            if name == READ_TOOL or paths:
                read_calls += 1
            # A read answers the question an edit was guessing at, so it ends a repeat streak: the
            # rule is "edited again without looking", never "edited a lot".
            if paths and edit_key and normalized(paths[0], root) == edit_key:
                edit_streak = 0
            for path in paths:
                key = normalized(path, root)
                opened[key] += 1
                spellings.setdefault(key, path)
                area = area_of(key)
                if area and area not in areas:
                    areas.append(area)
            if name in EDIT_TOOLS:
                edits += 1
                spin = 0
                target = edit_target(block)
                key = normalized(target, root) if target else ""
                area = area_of(key) if key else ""
                if area and area not in areas:
                    areas.append(area)
                if not key or key in edited_here:
                    # WHY: parallel hunks in one turn are one edit pass, not three retries of one.
                    continue
                edited_here.add(key)
                spellings.setdefault(key, target)
                if key == edit_key:
                    edit_streak += 1
                else:
                    edit_streak = 1
                    edit_key = key
                # WHY: the worst streak names its own file, not whichever file was edited last.
                if edit_streak > edit_worst:
                    edit_worst = edit_streak
                    edit_worst_key = key
            else:
                spin += 1
                spin_worst = max(spin_worst, spin)
    inferred, cache_misses = _compaction_events(series)
    models = tuple(
        ModelSpend(
            model=name,
            turns=int(row[0]),
            cost=round(row[1], 6),
            input_tokens=int(row[2]),
            cache_read_tokens=int(row[3]),
            cache_hit_pct=round(min(row[3] / row[2], 1.0) * 100, 1) if row[2] else 0.0,
        )
        for name, row in sorted(spend.items(), key=lambda item: (-item[1][1], item[0]))
    )
    return Measurement(
        messages=len(messages),
        read_calls=read_calls,
        characters=total,
        heaviest=heaviest,
        heavy_results=heavy,
        compactions=compactions,
        opened=opened,
        spellings=spellings,
        assistant_chars=prose,
        tool_calls=calls,
        edits=edits,
        spin=spin_worst,
        edit_path=spellings.get(edit_worst_key, edit_worst_key),
        edit_repeat=edit_worst,
        error_streak=failure_worst,
        empty_searches=misses,
        areas=tuple(areas),
        identical_streak=same_worst,
        identical_tool=same_tool,
        hangs=hangs,
        inferred_compactions=inferred,
        provider_cache_misses=cache_misses,
        total_cost=round(sum(row[1] for row in spend.values()), 6),
        models=models,
        active_model=active_model,
        degenerate=degenerate,
    )


def quoted(text: str, start: int) -> bool:
    """Whether the claim at `start` is the object of a reporting verb, i.e. a quotation of an old one.

    The verb has to *hold* the claim: inside `QUOTE_WINDOW` characters and with no clause boundary
    between the two. `saying `read_files` return nothing` describes an old claim; `the user reported a
    bug yesterday; read_files returns nothing` reports a bug and asserts an outage, and reading the
    semicolon as the verb's object silenced exactly the sentence a poisoned summary writes.
    """
    before = text[max(0, start - QUOTE_WINDOW) : start]
    verbs = list(QUOTED_BEFORE.finditer(before))
    if not verbs:
        return False
    return CLAUSE_BREAK.search(before[verbs[-1].end() :]) is None


def paraphrase_claim(text: str) -> tuple[str, str]:
    """The subject and the denying verb a summary states in its own words, or `("", "")` for none.

    The verb is found first and the subject looked up behind it, because that is the order the
    summarizer wrote it in: "file inspection tools are unresponsive" names no tool this repository
    ships, yet it is the claim that makes the next turn avoid the tool and re-read everything a
    compaction dropped. Only the last subject before the verb counts - a noun earlier in the sentence
    belongs to another clause - and a clause boundary between the two disqualifies the pair.
    """
    for verb in OUTAGE_VERB.finditer(text):
        window = text[max(0, verb.start() - OUTAGE_SUBJECT_WINDOW) : verb.start()]
        subjects = list(OUTAGE_SUBJECT.finditer(window))
        if not subjects:
            continue
        subject = subjects[-1]
        if CLAUSE_BREAK.search(window[subject.end() :]):
            # "read_files works, the run failed" names a tool in one clause and a failure in another;
            # attributing one to the other is the false line that teaches a reader to skip the card.
            continue
        if quoted(window, subject.start()):
            continue
        return (subject.group(1) or subject.group(2) or "").lower(), verb.group(0).lower()
    return "", ""


def outage_claim(text: str) -> str:
    """The tool `text` asserts is unusable, or `""` when it asserts none.

    Advisory rather than evidence: a summary is allowed to be wrong about a tool, and naming the claim
    before the next turn acts on it is the whole point of this tool. Two readings, because a phrase
    list is a list of claims rather than of intents: the exact phrases this repository observed, then
    the paraphrase shape - a subject that names the reader, a verb that denies it. A match a reporting
    verb merely quotes is the shape a session writes after it fixed the loop, so it is skipped rather
    than reported as the state to act on. `Tools/verify_summary.py` reuses this function, so the note
    it prints and the line this card prints cannot disagree.
    """
    for found in OUTAGE_CLAIM.finditer(text):
        if not quoted(text, found.start()):
            return found.group(1)
    subject, _verb = paraphrase_claim(text)
    return subject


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


def sidecar_compactions(history: pathlib.Path) -> int:
    """How many `<id>.compaction.json` summaries sit beside `history` - the store this client writes.

    `measure` can only see a compaction written as a message, and this build never writes one there:
    the summary is a separate file, so the count the card acts on read zero however many times the
    window was replaced. Counted by name rather than by parsing, because the question is how often the
    window was thrown away, not what each summary said.
    """
    try:
        return sum(1 for path in history.parent.glob(f"*{COMPACTION_SUFFIX}") if path.is_file())
    except OSError:
        return 0


def _premium(row: ModelSpend | None) -> bool:
    """Whether one model's per-turn rate is high enough that the spend advice names the model itself."""
    return row is not None and row.turns > 0 and row.cost / row.turns >= PREMIUM_COST_PER_TURN


def verdicts( # noqa: C901 - legacy: complexity 23, do not grow
    measured: Measurement,
    limit: int = MAX_PATHS,
    claim: str = "",
    intent: str = "",
    live: bool = False,
) -> list[str]:
    """The `loop-guard:` lines one session earns, most load-bearing first; empty when it is healthy.

    `live` keeps only what an edit loop can act on now: the poisoned summary, the compaction loop, a
    spend or cache-bleed alarm, a severe re-read, an identical-call stall and an error storm. The
    advisory ceilings (plan characters, heavy results, areas) stay on the resume card, because they
    fired on nine of every ten recorded sessions and a hot path that prints them is wallpaper.
    """
    lines: list[str] = []
    if claim:
        # First, because it is the cause of everything below it rather than a symptom of it.
        lines.append(
            f"loop-guard: the compaction summary claims `{claim}` answers nothing - one call settles "
            "that, and obeying the claim is usually what produced the batch below"
        )
    if measured.degenerate:
        # WHY: a degenerated provider poisons the window the way a poisoned summary does.
        lines.append(
            f"loop-guard: {measured.degenerate} message(s) leaked a model control token or collapsed "
            "into a repetition loop - the provider degenerated; start a fresh task, because every "
            "turn after it re-reads the poisoned ones"
        )
    if measured.compactions >= COMPACTION_LIMIT:
        # WHY: second, because a dispatcher that prints only the first lines must never hide this one.
        lines.append(
            f"loop-guard: {measured.compactions} compaction(s) in {measured.messages} "
            "messages - synthesise from what is already recorded instead of gathering more context"
        )
    if measured.total_cost >= LIVE_COST_FLOOR:
        top = next(
            (row for row in measured.models if row.model == measured.active_model),
            measured.models[0] if measured.models else None,
        )
        detail = f" on {top.model.split('/')[-1]} ({top.cache_hit_pct}% cached)" if top else ""
        if _premium(top):
            advice = "an audit read on the premium model belongs on the cheap one once it is done"
        else:
            advice = "checkpoint and compress - this spend is turn count, not the model"
        lines.append(f"loop-guard: ${measured.total_cost:.2f} spent{detail} - {advice}")
    if measured.provider_cache_misses >= LIVE_CACHE_MISSES:
        lines.append(
            f"loop-guard: {measured.provider_cache_misses} provider cache miss(es) - each one re-bills "
            "the whole window uncached; stop re-reading it after a pause"
        )
    if live:
        severe = [
            f"{pathlib.Path(measured.spellings.get(path, path)).name} {count}x"
            for path, count in measured.opened.most_common(limit)
            if count > LIVE_REPEAT_LIMIT
        ]
        if severe:
            lines.append(
                f"loop-guard: {', '.join(severe)} re-opened in this session - record what the file "
                "answered instead of reading it again"
            )
        if measured.identical_streak >= IDENTICAL_CALL_LIMIT:
            lines.append(
                f"loop-guard: {measured.identical_streak} identical `{measured.identical_tool}` calls "
                "in a row - change the argument, or read what it is waiting on"
            )
        if measured.error_streak >= LIVE_ERROR_STREAK:
            lines.append(
                f"loop-guard: {measured.error_streak} tool results in a row carry an error - read the "
                "first failure's line and fix that"
            )
        return lines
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
    elif measured.read_calls > SESSION_READ_CALLS:
        # Only when no single path crossed the line: the rotation across files is the same loop, and
        # printing both lines for one session says the same thing twice.
        lines.append(
            f"loop-guard: {measured.read_calls} read calls across {len(measured.opened)} file(s) - no "
            f"one path repeats past {REPEAT_LIMIT}, but the session total is the loop; record what "
            "each file answered instead of opening the next one"
        )
    if measured.characters > PLAN_CHARS:
        # The one ceiling that judges the *conversation* rather than a single answer: 45 modest reads
        # are 7x the round trip the task was scoped at while no line above ever fires.
        lines.append(
            f"loop-guard: {measured.characters // 1000}k characters of context this session - "
            f"{measured.characters / PLAN_CHARS:.1f}x the one round trip it was planned at; compress "
            "now and work from the summary instead of opening another file"
        )
    if measured.assistant_chars > PROSE_FLOOR_CHARS and measured.assistant_chars > measured.characters:
        lines.append(
            f"loop-guard: {measured.assistant_chars // 1000}k characters of assistant prose against "
            f"{measured.characters // 1000}k of tool output - the window is going on re-deriving "
            "rather than on evidence; record the finding and stop restating the plan"
        )
    if measured.spin >= SPIN_LIMIT:
        lines.append(
            f"loop-guard: {measured.spin} tool calls since the last edit - a spin asks the same "
            "question again; find the name in `Docs/symbols.tsv` or record a finding, then change a file"
        )
    if measured.edit_repeat > EDIT_REPEAT_LIMIT:
        name = pathlib.Path(measured.edit_path).name if measured.edit_path else "one file"
        lines.append(
            f"loop-guard: {name} edited {measured.edit_repeat} times with no read between - a revert "
            "is one edit whose `old_text` is the previous `new_text`; read it and decide which version "
            "is right"
        )
    if measured.error_streak >= ERROR_STREAK_LIMIT:
        lines.append(
            f"loop-guard: {measured.error_streak} tool results in a row carry an error - changing one "
            "argument per retry keeps the calls distinct and the cause unfixed; read the first "
            "failure's line and fix that"
        )
    if measured.identical_streak >= IDENTICAL_CALL_LIMIT:
        # WHY: the client's own guard stops at five, so this line has to arrive at three.
        lines.append(
            f"loop-guard: {measured.identical_streak} identical `{measured.identical_tool}` calls in a "
            "row - a harness stops the turn at five, and the same call cannot answer differently the "
            "second time; change the argument, or read what it is waiting on (`repo_bg_run` mode=tail, "
            "a line range)"
        )
    if measured.hangs:
        lines.append(
            f"loop-guard: {measured.hangs} call(s) outlived the harness's own timeout - anything past "
            "30 s belongs in `Tools/bg_run.ps1`, and a `git` call that hangs is a pager nobody set "
            "(`git config --local core.pager cat`)"
        )
    if measured.empty_searches >= EMPTY_SEARCH_LIMIT:
        lines.append(
            f"loop-guard: {measured.empty_searches} search(es) answered `no matches` - a name the "
            "index in `Docs/symbols.tsv` cannot resolve does not exist in this tree; stop searching "
            "for it and read what does"
        )
    if intent and len(measured.areas) >= SCOPE_AREAS_LIMIT and not any(
        area.lower() in intent.lower() for area in measured.areas
    ):
        listed = ", ".join(measured.areas[:4])
        lines.append(
            f"loop-guard: {len(measured.areas)} areas opened ({listed}) while the recorded intent is "
            f"`{intent[:60]}` - the goal names none of them, so name the one area this task changes"
        )
    if measured.heavy_results:
        lines.append(
            f"loop-guard: {measured.heavy_results} result(s) past {HEAVY_RESULT_CHARS // 1000}k "
            f"characters, heaviest {measured.heaviest // 1000}k - one batch that size refills the "
            "window and the next compaction drops everything it bought"
        )
    return lines


def _premium_top(document: dict[str, object]) -> bool:
    """Whether the spend verdict names the model rather than the turn count, from the session's last."""
    models = document.get("models")
    if not isinstance(models, list) or not models:
        return False
    active = str(document.get("active_model") or "")
    row = next((r for r in models if isinstance(r, dict) and r.get("model") == active), None)
    if row is None:
        row = models[0] if isinstance(models[0], dict) else None
    if not isinstance(row, dict):
        return False
    return _premium(ModelSpend(
        model=str(row.get("model") or ""),
        turns=int(row.get("turns") or 0),
        cost=float(row.get("cost") or 0.0),
        input_tokens=0,
        cache_read_tokens=0,
        cache_hit_pct=0.0,
    ))


def live_signature(document: dict[str, object]) -> tuple[object, ...]:
    """A stable key for one set of live verdicts: only a metric past its own firing threshold counts.

    `Tools/repo_mcp.py` reprints the live card when this changes, so a number that moved without
    reaching a `verdicts()` line - one error, a second compaction, fifteen re-reads under
    `LIVE_REPEAT_LIMIT`, two cache misses - must read the same here or the card repeats every minute.
    Spend is bucketed per whole dollar past `LIVE_COST_FLOOR` and carries the advice branch, so a
    session that crosses into the model-tier advice reprints on that change.
    """
    opened = document.get("opened")
    worst_open = max(opened.values()) if isinstance(opened, dict) and opened else 0
    cost = float(document.get("total_cost") or 0.0)
    compactions = int(document.get("compactions") or 0)
    misses = int(document.get("provider_cache_misses") or 0)
    identical = int(document.get("identical_streak") or 0)
    errors = int(document.get("error_streak") or 0)
    return (
        str(document.get("summary_claim") or ""),
        compactions if compactions >= COMPACTION_LIMIT else 0,
        (int(cost), _premium_top(document)) if cost >= LIVE_COST_FLOOR else (0, False),
        misses if misses >= LIVE_CACHE_MISSES else 0,
        worst_open // 5 if worst_open > LIVE_REPEAT_LIMIT else 0,
        identical if identical >= IDENTICAL_CALL_LIMIT else 0,
        errors if errors >= LIVE_ERROR_STREAK else 0,
        bool(document.get("oversized")),
    )


def summary_line(document: dict[str, object], label: str) -> str:
    """The numbers a card prints when it has to say something: one line, whichever verdict it precedes."""
    return (
        f"{label}: {document['rows']} row(s), {document['read_calls']} read call(s), "
        f"{document['characters']} character(s) of tool output, "
        f"${float(str(document['total_cost'])):.2f} spent, "
        f"{document['provider_cache_misses']} cache miss(es), "
        f"longest identical run {document['identical_streak']}, {document['hangs']} timeout(s)"
    )


def report(
    root: pathlib.Path, limit: int = MAX_PATHS, live: bool = False
) -> tuple[list[str], dict[str, object]]:
    """This checkout's newest session as `(verdict lines, the numbers they were read from)`.

    The document always carries `history` (`None` when no conversation names the checkout),
    `loop_guard`, and - only when the store was refused or rewritten under this run - `oversized` or
    `error`, so a caller parsing it never has to guess which absence it is holding. `history` rather
    than a falsy marker key, because absent and `None` are indistinguishable through `.get`.
    """
    absent: dict[str, object] = {"history": None, "checkout": root.as_posix(), "loop_guard": []}
    chosen = transcript_search.choose_transcript(None, root)
    if chosen is None:
        refused = transcript_search.oversized_transcript(None)
        if refused is None:
            return [], absent
        path, size = refused
        cap = transcript_search.MAX_TRANSCRIPT_BYTES
        if live:
            try:
                stale = time.time() - path.stat().st_mtime > LIVE_STALE_SECONDS
            except OSError:
                stale = False
            if stale:
                # WHY: a huge transcript from a finished session must not alarm a fresh turn either.
                return [], {**absent, "oversized": {"path": path.as_posix(), "bytes": size, "cap": cap}}
        # Silence here is indistinguishable from a client that keeps no history, and it arrives
        # exactly when the loop is worst: the store outgrew the reader's cap, so the file holding the
        # evidence is the one the guard cannot open - the loop's own size turning the alarm off.
        line = (
            f"loop-guard: the newest transcript is {size:,} bytes, past the {cap:,}-byte reader cap "
            "- the counts are unavailable rather than zero, and a store this large is itself the loop "
            '(read it in slices: `Tools/transcript_search.py --task-dir <dir> "<pattern>"`)'
        )
        document = {**absent, "oversized": {"path": path.as_posix(), "bytes": size, "cap": cap}}
        return [line], document
    path, rows = chosen
    if live:
        try:
            age = time.time() - path.stat().st_mtime
        except OSError:
            age = 0.0
        if age > LIVE_STALE_SECONDS:
            # WHY: a new turn must not inherit the alarm of a session that finished hours ago.
            return [], {**absent, "history": path.as_posix()}
    try:
        payload = json.loads(path.read_text(encoding="utf-8", errors="replace"))
    except (OSError, json.JSONDecodeError):
        # It parsed for the checkout gate a moment ago, so a failure here is a file rewritten under
        # this run - a session writing itself. Reporting nothing is honest; a number would be stale.
        return [], {**absent, "history": path.as_posix(), UNREADABLE: "unreadable"}
    messages = payload.get("messages") if isinstance(payload, dict) else payload
    if not isinstance(messages, list):
        messages = []
    measured = measure(messages, root)
    claim = summary_claim(path)
    # The summaries that replaced the window are files beside the conversation, not messages in it,
    # so the count the card acts on has to read both stores or it read zero on this client forever.
    summarised = sidecar_compactions(path)
    if summarised > measured.compactions:
        measured = measured._replace(compactions=summarised)
    # WHY: the store overwrites its summary file, so the transcript's sawtooth is the honest count.
    if measured.inferred_compactions > measured.compactions:
        measured = measured._replace(compactions=measured.inferred_compactions)
    # The goal the session stated, when it stated one: the only fact that turns "four areas opened"
    # from a count into drift (`RT-12`).
    lines = verdicts(measured, limit, claim, session_intent(root), live=live)
    document = {
        "history": path.as_posix(),
        # The row count comes from the reader, so a store that dropped a message still shows the
        # size of the conversation the numbers above were taken from.
        "rows": len(rows),
        "messages": measured.messages,
        "read_calls": measured.read_calls,
        "characters": measured.characters,
        "assistant_chars": measured.assistant_chars,
        "heaviest": measured.heaviest,
        "heavy_results": measured.heavy_results,
        "tool_calls": measured.tool_calls,
        "edits": measured.edits,
        "spin": measured.spin,
        "edit_repeat": measured.edit_repeat,
        "error_streak": measured.error_streak,
        "identical_streak": measured.identical_streak,
        "identical_tool": measured.identical_tool,
        "hangs": measured.hangs,
        "empty_searches": measured.empty_searches,
        "areas": list(measured.areas),
        "compactions": measured.compactions,
        "inferred_compactions": measured.inferred_compactions,
        "provider_cache_misses": measured.provider_cache_misses,
        "total_cost": measured.total_cost,
        "models": [spend._asdict() for spend in measured.models],
        "active_model": measured.active_model,
        "compaction_files": summarised,
        "summary_claim": claim,
        "intent": session_intent(root),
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
    parser.add_argument(
        "--live",
        action="store_true",
        help="print only the verdicts an edit loop can act on (the hot-path form)",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="exit 1 when any loop-guard line fires (the stop gate calls this form)",
    )
    arguments = parser.parse_args(argv)

    root = (
        pathlib.Path(arguments.root).resolve()
        if arguments.root.strip()
        else pathlib.Path(__file__).resolve().parent.parent
    )
    if not root.is_dir():
        print(f"session_health.py: {root} is not a directory", file=sys.stderr)
        return 2
    lines, document = report(root, max(arguments.limit, 1), live=arguments.live)
    if arguments.json:
        print(json.dumps(document, indent=2, default=str))
        return 1 if arguments.strict and lines else 0
    for line in lines:
        print(line)
    if lines and arguments.explain and "total_cost" in document:
        print(summary_line(document, "spend"))
    # The card that calls this prints every line it gets, so the absence of a verdict is silence: only
    # a reader who asked for an explanation is told which absence it was.
    if lines or not arguments.explain:
        return 1 if arguments.strict and lines else 0
    if document.get("history") is None:
        print(f"no history: this client kept no conversation that names {root.as_posix()}")
        print("next: nothing was deleted here - `Tools/transcript_search.py --list` names what exists")
        return 0
    if document.get(UNREADABLE):
        print(f"unreadable: {document['history']} was rewritten while it was being read - re-run")
        return 0
    print(summary_line(document, "healthy"))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
