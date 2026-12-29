#!/usr/bin/env python3
"""Check a compaction summary against the repository, so its five probes are evidence not vibes.

    pwsh -File Tools/session_context.ps1 -SmolPrompt > reports/keep.txt
    # ... paste /smol's summary into reports/last_summary.md ...
    python Tools/verify_summary.py --summary reports/last_summary.md
    python Tools/verify_summary.py --summary reports/last_summary.md --patch
    python Tools/verify_summary.py --clipboard --copy
    python Tools/verify_summary.py --latest-transcript --patch
    Get-Content reports/last_summary.md | python Tools/verify_summary.py --json
    python Tools/verify_summary.py --stats

Why this exists: `.cline/workflows/compress.md` step 5 tells the agent to read five answers back
out of the summary `/smol` wrote - Intent (does it say what the session was for, or only what the
files are), Recall (does the exact failing gate or error survive), Artifact (is every file the
working tree touched named, or did the summary keep only the `.gd` half), Continuation (is the next
action a file plus an edit), and Preservation (does every **Decisions** and **Dead ends** bullet in
`HANDOFF.md` survive). Those probes are done by eye in the turn *after* the transcript is gone, which
is the one moment nothing is left to check against. Five of them compare to facts already on disk -
`reports/last_gate_summary.txt`, `git status`, `HANDOFF.md`, and (once `-Intent` recorded one) the
session's own goal in `reports/session_intent.txt` - so the comparison is mechanical and belongs in a
tool. Without a recorded goal the intent probe stays structural, because the goal then lives only in
the transcript and there is nothing on disk to compare it with.
Two of those probes compare against what the prompt *handed over* rather than against everything
that exists: `-SmolPrompt` writes the paths and bullets it printed to `reports/smol_keep.txt`, and
`artifact`/`preservation` read that record first. Demanding every changed path and every bullet in a
note that outgrew a screen is a REDO over evidence no summarizer ever saw - the failure `--stats`
reported as 100% on both probes. The record is written by the one tool that knows the answer, so
the checker and the keep-list cannot drift; when it is absent (a summary from an older flow, or a
hand-written one) both probes fall back to `git status` and the note.
The artifact probe is the one that matters most: a summary that keeps only the prose half of a
change reads as complete, and the next session re-derives the half it lost. So a changed path
counts as named only when its full repository path appears, or its bare file name appears and no
other changed file shares that name (an ambiguous name is not evidence). Both matches are whole
tokens, so a summary that mentions `MyCard.gd` has not named `Card.gd`.

The preservation probe is Factory's fourth compression concern (a recorded decision and a ruled-out
approach are the two facts a summary paraphrases away first, and the next turn then retries the
dead end). It is deliberately lenient - a bullet counts as kept when any three-word window of its
choice survives, so a summary may compress the wording but not drop the choice.

`--patch` prints the missing lines as one addendum block to paste into the summary, so a REDO is
one edit rather than a second `/smol` run over a transcript that is already gone. The block is
complete by construction - the pasted lines are the evidence the probe then looks for, so a
truncated block would re-report the same miss forever. Past 40 missing lines it says the summary
lost too much to patch instead, because a block that long is the transcript again.

`--clipboard` / `--copy` close the same loop without a file, because `/smol` writes its summary
into the conversation and not onto disk: `--clipboard` reads the summary back out of the OS
clipboard, and `--copy` puts the addendum there so the paste into the summary is one keystroke
rather than a drag over a block that a stray heading can truncate. PowerShell 7 is the Windows
path this checkout runs; `pbpaste`/`pbcopy` cover macOS and wl-clipboard/xclip cover Linux, so the
same command works in CI. The transport is always bytes, never console text: `pwsh`'s stdout and
stdin are decoded and encoded with the machine's ANSI page (`cp1252` on an English Windows), which
turns an em-dash into `-`, CJK into `?`, and raises outright on the write, so the Windows row moves
the clipboard as base64 while the POSIX programs hand over raw UTF-8 bytes. When no program
answers, `--copy` says so and leaves the printed block as the by-hand fallback - the check never
passes because a copy silently did nothing.

`--latest-transcript` removes the clipboard half of that loop. A single session is the one caller
that cannot hand this check its input as an argument: `/smol` writes its summary into the
conversation and nowhere else, so the text exists only as something a person copies. But the client
persists the conversation it wrote that summary into, so the summary is read straight back out of
it - the JSON history beside the task when the build writes one, and otherwise the full-text session
index the build keeps instead (`Tools/transcript_search.py` owns that lookup, so this tool and the
post-compaction grep cannot disagree about where history lives). Two shapes count as a summary: the
keep-list's seven sections, marked by the `## Session intent` heading every answer opens with (a
`HANDOFF.md` dump answers five of the seven and never that one, so it is a tool result rather than
the answer), and the five the client writes itself when an automatic compaction fires -
the second is the note a session actually resumes from after a compaction nobody asked for, so a
checker that only knew `/smol`'s headings refused the one summary in the transcript. The row
judged is the newest one that answers in either skeleton and carries none of the
prompt's own instruction lines, which is what separates the answer from the question it was asked:
the keep-list quotes the same seven headings back at the summarizer, so a heading alone proves
nothing. Two absences are reported differently because only one is repairable - a client that
persists no history lost nothing, while a transcript whose newest reply does not answer in that
shape is repaired by asking `/smol` again.

Exit codes: 0 all five probes passed, 1 a probe failed, 2 no summary or no git answer.
`--json` answers with one document on every one of those paths, including 2 - where it carries
`passed: false` plus an `error`/`next` pair - because a caller parsing stdout must never read an
honest refusal as a tool that printed nothing.

`--stats` answers the next question the check raises: *which* probe is this checkout's summary
losing, and how often. Every verdict run appends one line to `reports/summary_history.jsonl`
(gitignored state, like every other `reports/` capture), and `--stats` reduces that history to a
failure rate per probe plus the recent streak - so the `/smol` keep-list is tightened where the
evidence actually goes missing instead of everywhere at once. A probe failing more than half the
runs is named as the one to tune, because that is a keep-list problem and not a re-run problem.
`--no-record` leaves a re-check of the same summary out of the history, and `--stats` never records:
measuring the checker must not change what it measures.
"""

from __future__ import annotations

import argparse
import base64
import binascii
import json
import pathlib
import re
import subprocess
import sys
from datetime import datetime
from typing import NamedTuple

import session_health
import transcript_search

GATE_SUMMARY = pathlib.Path("reports") / "last_gate_summary.txt"
# Every check appends one line here, so a probe that keeps failing is a count instead of a memory.
# `reports/` is gitignored state: the history is about this checkout's summaries, not about the code.
HISTORY = pathlib.Path("reports") / "summary_history.jsonl"
# How many recent runs `--stats` shows beside the rates: enough to see a streak, not a transcript.
RECENT = 5
HANDOFF = pathlib.Path("HANDOFF.md")
# The session's one-line goal (`reports/session_intent.txt`, owned by `Tools/session_health.py`)
# is what turns the intent probe from structural into comparative: with a goal on disk, a filled
# section that states a *different* one is drift the heading alone can never show (RT-20).
# The record `Tools/session_context.ps1 -SmolPrompt` leaves of what it handed the summarizer: one
# `path` or `bullet` row per line, tab separated. The two probes below read it so they demand the
# evidence the summary was *given*; re-deriving that demand from the note and `git status` asks for
# lines no summarizer ever saw, which is a REDO the reader cannot repair by pasting anything.
KEEP = pathlib.Path("reports") / "smol_keep.txt"
# The anchor the *next* compaction merges into instead of re-deriving the note from the transcript:
# a KEPT summary is the best starting point a session has, and a second `/smol` that re-reads the
# whole history is where the last summary's decisions and dead ends go missing (Factory's anchored
# iterative summarization). Written by a KEPT run, read by `session_context.ps1 -SmolPrompt`, and
# a REDO never touches it - a summary that lost evidence is exactly the wrong base to build on.
LAST_SUMMARY = pathlib.Path("reports") / "last_summary.md"
HEADING = re.compile(r"^(?P<hashes>#{1,6})\s*(?P<text>.+)$")
NEXT_STEP = re.compile(r"^next(?:\s+(?:step|action)s?)?\b", re.IGNORECASE)
# The section that frames every other one: what the session was started to reach. Factory's
# compression research ranks it first among what a summary must preserve, because a note that keeps
# every path but forgets the goal is a note the next turn resumes in the wrong direction.
INTENT = re.compile(r"^session\s+intent\b", re.IGNORECASE)
# The keep-list hands out a labelled blank, and the summary has to replace it. The test is for that
# token shape, never for a bare `<`: a real intent may say `p95 < 16ms` or `Array<int>`, and asking
# the character would reject the answer while accepting the blank.
PLACEHOLDER = re.compile(r"<[^<>\n]{1,120}>")
# A word wide enough to be an answer: "a" and a stray `-` are not, "ship" and "v2" are.
INTENT_WORD = re.compile(r"[a-z0-9]{2,}", re.IGNORECASE)
PATH_TOKEN = re.compile(
    r"[\w.\-]+(?:/[\w.\-]+)+\.\w+"  # a repository path, `Tools/preflight.ps1`
    r"|\b[\w\-]+\.(?:gd|tscn|py|ps1|md|json|gdshader|shader|toml|ya?ml|sql|ts)\b"
)
NOTHING_QUEUED = re.compile(
    r"\bnothing\b|\bnone\b|\bno next\b|\bblocked\b|\bwaiting\b",
    re.IGNORECASE,
)
CLAUSE_BREAK = re.compile(r"(?:\r?\n)+|(?<=[.!?;])\s+")
SUBCLAUSE_BREAK = re.compile(r",|\s+[-–—]+\s+|\s+(?:and|so(?!\s+that))\s+", re.IGNORECASE)
TRAILING_CONDITION = re.compile(
    r"^\s*(?:only\s+)?(?:if|unless|provided|assuming|once|when|until)\b", re.IGNORECASE
)
GOAL_MARKER = re.compile(r"^\s*(?:[-*]\s*)?(?:\[ \]|(?:next|todo|to do|remaining|then)\b)", re.IGNORECASE)
GOAL_IMPERATIVE = re.compile(
    r"^\s*(?:[-*]\s*)?(?:make|get|fix|ensure|run|add|remove|update|check)\s+"
    r"(?!(?:applied|finished|completed?|done|passed|succeeded)\b)\w",
    re.IGNORECASE,
)
GATE_TALLY = re.compile(r"\b(\d+)\s+gates?\b[^.\n]{0,40}?\b(\d+)\s+PASS\b", re.IGNORECASE)
QUALIFIER = re.compile(
    r"\b(?:not|never|except|excluding|but|however|if|unless|until|once|when|only|almost|nearly|"
    r"should|would|could|might|may|will|expect(?:ed|s)?|plan(?:ned|s)?|hope|supposed|assuming|"
    r"provided|need(?:s|ed)?|must|going\s+to)\b|n['’]t\b",
    re.IGNORECASE,
)
NEGATED_CLAIM = re.compile(
    r"\bno\s+longer\b|\bno\s+(?:all|every|ready|pre[- ]?flight|\d)", re.IGNORECASE
)
SUCCESS_CLAIMS = (
    re.compile(r"\bpre[- ]?flight\s+passed\b", re.IGNORECASE),
    re.compile(
        r"\b(?:all|every)\s+(?:\d+\s+)?(?:gates?|checks?)\s+(?:are\s+|is\s+)?"
        r"(?:green|pass(?:ed|es|ing)?|clear)\b",
        re.IGNORECASE,
    ),
    re.compile(r"\beverything\s+(?:is\s+)?(?:green|pass(?:ed|es|ing)?)\b", re.IGNORECASE),
    re.compile(r"\bverified\s+(?:complete|green|pass)\b", re.IGNORECASE),
    re.compile(r"\bready\s+to\s+ship\b", re.IGNORECASE),
)
COUNTED_CLAIM = re.compile(
    r"\b(\d+)\s*/\s*(\d+)\s+(?:gates?|checks?)\s+(?:pass|passed|passing|green|are\s+green)\b",
    re.IGNORECASE,
)
WORD = re.compile(r"[a-z0-9]+")
BULLET = re.compile(r"^\s*-\s+(?P<text>\S.*)$")
# The two handoff sections a summary paraphrases away first: a decision loses "why" and a dead end
# loses the reason it failed, which is exactly what the next turn needs to not retry it.
PRESERVED = ("Decisions", "Dead ends")
# A bullet counts as kept when any window this wide survives: short enough that ordinary
# compression still matches, long enough that "we decided things" does not.
WINDOW = 3
PROBES = ("intent", "recall", "artifact", "continuation", "preservation")
# The `##` sections `-SmolPrompt` asks a summary to answer in, in the order it asks for them. A
# block that uses enough of this skeleton is the answer; the prompt asking for it uses all seven.
SKELETON = (
    "Session intent",
    "State",
    "Next step",
    "Verified",
    "Dead ends",
    "Decisions",
    "Open questions",
)
# How much of the skeleton a block has to use before it reads as a summary rather than a note that
# happens to open with one of those headings. Three is the floor: `/smol` answers all seven.
SKELETON_MINIMUM = 3
# WHY: HANDOFF.md answers 5 of the 7 headings and never Session intent - 48/49 live /smol matches.
SMOL_MARKER = ("Session intent",)
# The summary the client writes itself when an automatic compaction fires: no `/smol`, no keep-list, no
# skeleton this tool asked for. It is judged all the same, because it is the note a session actually
# resumes from - and a checker that knew only `/smol`'s headings answered "the newest reply does not
# answer in that shape" over the only summary in the transcript.
COMPACT_SKELETON = ("Goal", "State", "Next", "Highlights", "Files")
# The floor for the automatic shape, which carries five headings rather than seven: a match on three of
# them is a note that opens with `## Goal` and `## State` for some other reason.
COMPACT_MINIMUM = 3
# A poisoned summary: a tool named in the same breath as a claim that it answers nothing. The observed
# one read "`read_files` and `run_commands` return completely empty output. Do not call them", written
# when a *directory* listing was empty - and the next turn obeyed the summary instead of testing it,
# then re-read fifteen files trying to rebuild what the claim had thrown away. Both this check and the
# loop guard have to read that the same way, so the pattern - and its rule that a quotation is not an
# assertion - lives in `Tools/session_health.py` and this tool asks it.
COMPACTION_MARKER = session_health.COMPACTION_MARKER
# The two headings the client's own summary writes where the keep-list asks for `Session intent` and
# `Next step`. A probe that only knew the keep-list's names failed an automatic summary for a heading it
# was never asked for - the note survives under a different label, so the probe follows the label the
# summary actually wrote.
GOAL = re.compile(r"^goal\b", re.IGNORECASE)
# The instruction lines only the keep-list carries. They are what lets the check tell the prompt
# apart from the reply inside one transcript, where both quote the same headings.
PROMPT_MARKERS = ("Summarise this session as a note", "Fill every section from this session")
# The label a client puts on a model reply, as `Tools/transcript_search.py` renders a row.
ASSISTANT = "assistant"
# A committed change can touch dozens of files; the console report has to stay a verdict, so the
# printed list is capped and the count carries the rest. The cap is display-only: the `--patch`
# addendum is pasted back into the summary, and a truncated addendum leaves a re-check that can
# never converge - the pasted lines are exactly the evidence the probe looks for.
MISSING_SHOWN = 8
# Past this, the summary lost far more than a line or two, and an addendum that long is a transcript
# with a heading on it. The block then says so instead of pretending one paste will fix it.
ADDENDUM_LIMIT = 40
# The clipboard is where `/smol`'s summary actually lives - the conversation, not a file - so the
# round trip is copy-out then check-in. One row per platform, because the program that answers is
# the one difference between the Windows checkout, CI, and a laptop on macOS; the second field is
# how that program's bytes are carried, and `base64` is the Windows row because `pwsh` pipes text
# through the console codepage (an em-dash came back as `-`, CJK as `?`, and the write raised).
# `Get-Clipboard -Raw` prints nothing for an empty clipboard and the writer exits non-zero on empty
# stdin, so neither half can report a copy that holds no text.
WINDOWS_READ = (
    "$t = Get-Clipboard -Raw; if ($null -eq $t) { $t = '' };"
    " [Console]::Out.Write([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($t)))"
)
WINDOWS_WRITE = (
    "$b = [Console]::In.ReadToEnd().Trim(); if (-not $b) { exit 1 };"
    " Set-Clipboard -Value ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($b)))"
)
CLIPBOARD_READERS = {
    "win": ((["pwsh", "-NoProfile", "-NonInteractive", "-Command", WINDOWS_READ], "base64"),),
    "darwin": ((["pbpaste"], "utf-8"),),
    "posix": (
        (["wl-paste", "--no-newline"], "utf-8"),
        (["xclip", "-selection", "clipboard", "-o"], "utf-8"),
    ),
}
CLIPBOARD_WRITERS = {
    "win": ((["pwsh", "-NoProfile", "-NonInteractive", "-Command", WINDOWS_WRITE], "base64"),),
    "darwin": ((["pbcopy"], "utf-8"),),
    "posix": ((["wl-copy"], "utf-8"), (["xclip", "-selection", "clipboard"], "utf-8")),
}


class CompactSummary(NamedTuple):
    """The client's own summary beside a transcript: its row, its text, and the messages it replaced."""

    label: str
    text: str
    source_count: int


def platform_key() -> str:
    """The clipboard row this platform reads: Windows, macOS, or the POSIX pair."""
    if sys.platform.startswith("win"):
        return "win"
    return "darwin" if sys.platform == "darwin" else "posix"


def decode_clipboard(payload: bytes, codec: str) -> str:
    """A reader's stdout as text: base64-unwrapped when the row says so, then UTF-8 either way.

    `errors="replace"` rather than an exception: a clipboard holding bytes that are not UTF-8 is
    an unreadable summary, which the probes then report, and never a crash mid-check.
    """
    if codec == "base64":
        try:
            payload = base64.b64decode(payload, validate=False)
        except (binascii.Error, ValueError):
            return ""
    return payload.decode("utf-8", "replace")


def encode_clipboard(text: str, codec: str) -> bytes:
    """The bytes a writer's stdin takes for `text` - base64 on the console-codepage platform."""
    raw = text.encode("utf-8")
    return base64.b64encode(raw) if codec == "base64" else raw


def read_clipboard() -> str:
    """The clipboard text, or `""` when no program answered - which is the same as an empty one."""
    for command, codec in CLIPBOARD_READERS[platform_key()]:
        try:
            result = subprocess.run(command, capture_output=True, check=False)
        except OSError:
            continue
        if result.returncode == 0:
            return decode_clipboard(result.stdout, codec)
    return ""


def write_clipboard(text: str) -> bool:
    """True when a program took the text; False when none is installed, so the caller can say so."""
    for command, codec in CLIPBOARD_WRITERS[platform_key()]:
        try:
            result = subprocess.run(
                command, input=encode_clipboard(text, codec), capture_output=True, check=False
            )
        except OSError:
            continue
        if result.returncode == 0:
            return True
    return False


def read_summary(source: str) -> str:
    """The summary text, from a file or `-` for stdin; `""` when it cannot be read."""
    if source == "-":
        return sys.stdin.read()
    path = pathlib.Path(source)
    return path.read_text(encoding="utf-8", errors="replace") if path.is_file() else ""


def skeleton_count(text: str, skeleton: tuple[str, ...] = SKELETON) -> int:
    """How many of `skeleton`'s `##` sections a block of text answers in.

    Matched on the heading title rather than the exact line, so `## Dead ends (do not retry)` - the
    title the prompt prints - and a summary's own `## Dead ends` are one section.
    """
    titles = [
        match.group("text").strip()
        for match in (HEADING.match(line.strip()) for line in text.splitlines())
        if match is not None
    ]
    return sum(1 for title in titles if any(title.startswith(name) for name in skeleton))


def skeleton_kind(text: str) -> str:
    """Which summarizer wrote `text`: `smol` for the keep-list's seven, `compact` for the client's own.

    `""` is neither, and the distinction is not cosmetic: the two call for different repairs. A block
    that answers neither shape is not a summary this tool can judge, while the client's own
    auto-compaction summary is one to judge *and* to read back, because it is the note already in the
    transcript that the next turn resumes from. Each shape is recognised by a marker rather than by its
    headings alone, because a tool result that prints a skeleton's headings is not that summarizer's
    answer: the automatic shape needs its opening marker (a command printing `## Goal`, `## State` and
    `## Next` once reported fifteen decisions dropped from a file dump), and the keep-list's shape needs
    `## Session intent` (a `HANDOFF.md` dump answers five of the seven headings and never that one).
    """
    if skeleton_count(text) >= SKELETON_MINIMUM and skeleton_count(text, SMOL_MARKER) >= 1:
        return "smol"
    if text.lstrip().startswith(COMPACTION_MARKER) and (
        skeleton_count(text, COMPACT_SKELETON) >= COMPACT_MINIMUM
    ):
        return "compact"
    return ""


def tool_outage(text: str) -> str:
    """The tool `text` claims is unusable, or `""` when it claims none.

    Advisory rather than a probe: a summary is allowed to be wrong about a tool, and this check exists
    to say so before the next turn acts on it. It never changes the verdict, because the five probes
    judge what the summary kept - not what it got wrong about the harness. The reading is the loop
    guard's own (`Tools/session_health.py`), so the note here and the line on the resume card cannot
    disagree about the same summary.
    """
    return session_health.outage_claim(text)


def is_summary(label: str, text: str, assistant_only: bool) -> bool:
    """Whether one transcript row is the summary `/smol` wrote, rather than the prompt or a turn.

    The prompt is excluded by its own instruction lines in both passes: it quotes the whole skeleton
    back at the summarizer, so a heading count alone would judge the question as the answer.
    """
    if assistant_only and ASSISTANT not in label.lower():
        return False
    if any(marker in text for marker in PROMPT_MARKERS):
        return False
    return skeleton_kind(text) != ""


def summary_in_transcript(
    rows: list[tuple[str, str]], assistant_only: bool | None = None
) -> tuple[str, str] | None:
    """The newest row that answers in the keep-list's skeleton, as `(label, text)`; else None.

    Newest first, because the summary that replaced a transcript is the last one written. Two
    passes over the role: the first looks only at rows whose label names the assistant, which is the
    shape every client writes a model reply in; the second accepts any row, because a compaction
    summary is also inserted into the conversation as a message of its own and a client is free to
    label that whatever it likes. A transcript holding the keep-list but no answer is therefore an
    honest None instead of a check run against the question.

    `assistant_only` runs one pass alone, so a caller can hold the authoritative summary a session
    actually resumed from above a coincidental match: the assistant's answer when it postdates the
    `<id>.compaction.json` that superseded the transcript, the compaction file otherwise, then any
    row as the client-inserted fallback.
    """
    passes = (assistant_only,) if assistant_only is not None else (True, False)
    for only_assistant in passes:
        for label, text in reversed(rows):
            if is_summary(label, text, only_assistant):
                return (label, text)
    return None


def row_position(label: str) -> int | None:
    """The conversation index a transcript label names, or None when it names none.

    Two label shapes reach this: the transcript's own `m90 assistant`, and the session index's
    `<session>/m652 assistant`, whose id rides in front (`Tools/transcript_search.py`).
    """
    match = re.search(r"(?:^|/)m(-?\d+)\b", label)
    return int(match.group(1)) if match else None


def before_compaction(label: str, source_count: int) -> bool:
    """Whether the row `label` names is one the compaction replaced, so it is stale evidence.

    The count is what the client replaced, and it names those rows inclusively: `m<count>` is the
    last message the summary overwrote (`source_last_message_key` pins it), so a row at or under it
    describes a transcript that no longer exists. A file recording no count proves no chronology at
    all, so it never outranks an answer.
    """
    position = row_position(label)
    return source_count > 0 and position is not None and position <= source_count


def compaction_summary(transcript: pathlib.Path) -> CompactSummary | None:
    """The summary a compaction wrote beside `transcript`, with the row count it replaced; else None.

    The store this client fills keeps the conversation in `<id>.messages.json` and the text that
    replaced a transcript in `<id>.compaction.json`, so the summary is not a row of the conversation at
    all: a checker that read only the transcript answered "none answers in that shape" over a directory
    that held the summary. The newest such file beside the transcript wins, and a file that will not
    parse is an absence rather than a crash - a session writes itself while it is being read. The
    `source_message_count` it carries travels with the answer, because which rows the summary replaced
    is what decides between it and an older `/smol` answer in the same directory.
    """

    def newest_first(path: pathlib.Path) -> float:
        """The mtime a sort needs, or a value that keeps an unreadable file out of the way."""
        try:
            return path.stat().st_mtime
        except OSError:
            return 0.0

    siblings = sorted(
        transcript.parent.glob(f"*{session_health.COMPACTION_SUFFIX}"),
        key=newest_first,
        reverse=True,
    )
    for path in siblings:
        try:
            payload = json.loads(path.read_text(encoding="utf-8", errors="replace"))
        except (OSError, json.JSONDecodeError):
            continue
        messages = payload.get("messages") if isinstance(payload, dict) else payload
        if not isinstance(messages, list):
            continue
        recorded = payload.get("source_message_count") if isinstance(payload, dict) else None
        source = int(recorded) if isinstance(recorded, (int, float)) else 0
        for index, message in enumerate(messages):
            if session_health.is_compaction(message):
                label = f"{path.name} message {index}"
                return CompactSummary(label, session_health.summary_text(message), source)
    return None


def read_gates(root: pathlib.Path) -> list[dict[str, str]]:
    """Every verdict line from the last sweep, in the order the sweep wrote them."""
    path = root / GATE_SUMMARY
    if not path.is_file():
        return []
    gates: list[dict[str, str]] = []
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith("#") or not line.strip():
            continue
        fields = line.split("\t")
        if len(fields) < 2:
            continue
        gates.append(
            {
                "status": fields[0].strip(),
                "gate": fields[1].strip(),
                "detail": fields[2].strip() if len(fields) > 2 else "",
            }
        )
    return gates


# `reports/` is generated state - gdUnit4 output, captures, this tool's own history - and it is
# gitignored in a real checkout, so a summary that omits it loses nothing. Requiring it would make
# the check fail on the row it just wrote (self-poisoning), and in a checkout whose `.gitignore`
# predates a capture, on a file nobody is allowed to commit.
GENERATED_PREFIX = "reports/"


def parse_status(output: str) -> list[str]:
    """The paths a `git status --porcelain` listing names, forward-slashed, renames resolved."""
    paths: list[str] = []
    for line in output.splitlines():
        if len(line) < 4:
            continue
        rest = line[3:].strip()
        # A rename reads `old -> new`; the file the next turn must find is the new one.
        if " -> " in rest:
            rest = rest.split(" -> ", 1)[1]
        paths.append(rest.strip().strip('"').replace("\\", "/"))
    return paths


def read_changed(root: pathlib.Path) -> list[str] | None:
    """The paths the working tree created, modified or deleted, or None when git cannot answer.

    `git status` answers for the whole repository, not for the directory it is pointed at, so a
    root that is merely inside some repository would bring back every change under its parent -
    thousands of paths that are not this tree's work - and the probe would report them all as
    artifacts the summary must name. The toplevel is therefore checked first: only a root that
    *is* the repository gets an answer, and anything else is honestly unanswered.

    Generated state (`reports/`) is dropped on the way out, so recording a run can never make the
    next run demand that its own log be named.
    """
    toplevel = subprocess.run(
        ["git", "-C", str(root), "rev-parse", "--show-toplevel"],
        capture_output=True,
        text=True,
        check=False,
    )
    if toplevel.returncode != 0:
        return None
    if pathlib.Path(toplevel.stdout.strip()).resolve() != root.resolve():
        return None
    result = subprocess.run(
        ["git", "-C", str(root), "status", "--porcelain", "--untracked-files=all"],
        capture_output=True,
        text=True,
        check=False,
    )
    if result.returncode != 0:
        return None
    return [
        path
        for path in parse_status(result.stdout)
        if not path.replace("\\", "/").startswith(GENERATED_PREFIX)
    ]


def parse_bullet(section: str, line: str) -> dict[str, str] | None:
    """One `- text` line as a `{"section", "key"}` entry, or None when it is not evidence.

    The note and the keep record hold the same bullet in different wrappers, so the rule for what
    counts is written once here: an unfilled template line (`- <choice> - <why>`) is a question the
    note still owes an answer to, not evidence a summary has to carry, and the key is the part
    before the separator.
    """
    bullet = BULLET.match(line)
    if bullet is None:
        return None
    text = bullet.group("text").strip()
    if "<" in text:
        return None
    return {"section": section, "key": text.split(" - ")[0].strip()}


def read_handoff_sections(root: pathlib.Path) -> list[dict[str, str]]:
    """Every filled bullet under the note's **Decisions** and **Dead ends**, with its section."""
    path = root / HANDOFF
    if not path.is_file():
        return []
    entries: list[dict[str, str]] = []
    section = ""
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        heading = HEADING.match(line.strip())
        if heading is not None:
            title = heading.group("text").strip()
            section = next((name for name in PRESERVED if title.startswith(name)), "")
            continue
        if not section:
            continue
        entry = parse_bullet(section, line)
        if entry is not None:
            entries.append(entry)
    return entries


def read_keep_file(root: pathlib.Path) -> tuple[list[str], list[dict[str, str]]] | None:
    """The paths and bullets `-SmolPrompt` handed out, or None when no record exists.

    Rows are `path<TAB><repo path>` and `bullet<TAB><section><TAB>- <the note's own bullet line>`,
    so the section/key split stays the one `read_handoff_sections` applies - one rule, two sources.

    Three states, and the difference between the last two is the whole point: **no file** (or one
    with nothing in it) is honestly "no record", and both probes fall back to `git status` and the
    note, which is what a summary from an older flow still gets. A file *with* a header is a record
    that handed over nothing - a clean tree with no decisions yet - and it must read as `([], [])`,
    never as absent, or the fallback demands the `Docs/` and `HANDOFF.md` paths the prompt
    deliberately left out.
    """
    path = root / KEEP
    if not path.is_file():
        return None
    try:
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    except OSError:
        return None
    # A blank file is indistinguishable from one that was never written, so it is no record. Any
    # content at all - even the header alone - is this prompt saying what it printed.
    if not any(line.strip() for line in lines):
        return None
    paths: list[str] = []
    bullets: list[dict[str, str]] = []
    for line in lines:
        # One split only: a bullet is free text and may itself contain a tab.
        fields = line.split("\t", 2)
        if len(fields) >= 2 and fields[0] == "path" and fields[1].strip():
            paths.append(fields[1].strip().replace("\\", "/"))
            continue
        if len(fields) < 3 or fields[0] != "bullet":
            continue
        section = fields[1].strip()
        if section not in PRESERVED:
            continue
        entry = parse_bullet(section, fields[2])
        if entry is not None:
            bullets.append(entry)
    return (paths, bullets)


def windows(text: str) -> list[str]:
    """The three-word windows of a bullet, as space-joined token strings."""
    tokens = WORD.findall(text.lower())
    if not tokens:
        return []
    if len(tokens) <= WINDOW:
        return [" ".join(tokens)]
    return [" ".join(tokens[start : start + WINDOW]) for start in range(len(tokens) - WINDOW + 1)]


def flat(text: str) -> str:
    """The summary with runs of whitespace collapsed, so a line wrap is never a mismatch."""
    return " ".join(text.split())


def latest_failure_logs(root: pathlib.Path, limit: int = 3) -> list[str]:
    """Newest saved gate/test/command logs under `reports/`, repo-relative, for restorable compaction."""
    candidates: list[tuple[float, str]] = []
    for folder in ("gates", "test-logs", "cmd-logs"):
        directory = root / "reports" / folder
        if not directory.is_dir():
            continue
        for entry in directory.glob("*.log"):
            if not entry.is_file():
                continue
            try:
                mtime = entry.stat().st_mtime
            except OSError:
                continue
            candidates.append((mtime, entry.relative_to(root).as_posix()))
    candidates.sort(key=lambda item: (item[0], item[1]), reverse=True)
    return [path for _, path in candidates[:limit]]


def probe_recall(
    gates: list[dict[str, str]],
    summary: str,
    logs: list[str] | None = None,
) -> tuple[bool, str, list[str]]:
    """Every failing gate is named; when logs exist, a restorable log path or error line survives."""
    failing = [gate for gate in gates if gate["status"] == "FAIL"]
    skipped = [gate for gate in gates if gate["status"] == "SKIP"]
    if not failing:
        return (True, f"no FAIL gate in the last sweep ({len(skipped)} SKIP, not required)", [])
    missing = [gate["gate"] for gate in failing if gate["gate"] not in summary]
    missing_lines = [f"FAIL gate not named: {name}" for name in missing]

    # Restorable compression: a long log may leave the window only when either the failing line's
    # detail or the saved path survives, so the next turn can recover the exact traceback. Evaluated
    # even when a gate name was dropped, so one `--patch` paste converges in a single round.
    available_logs = [path.replace("\\", "/") for path in (logs or []) if path]
    normalised_summary = summary.replace("\\", "/")
    missing_log = ""
    if available_logs:
        has_log_pointer = any(names_token(normalised_summary, path) for path in available_logs)
        has_error_detail = any(
            gate.get("detail") and gate["detail"] in summary for gate in failing
        )
        if not has_log_pointer and not has_error_detail:
            missing_log = available_logs[0]
            missing_lines.append(f"restorable failure log not named: {missing_log}")

    if missing:
        detail = f"{len(missing)} FAIL gate(s) dropped: " + "; ".join(missing)
    elif missing_log:
        detail = f"FAIL gate named, but neither error line nor restorable log `{missing_log}` survived"
    else:
        detail = f"{len(failing)}/{len(failing)} FAIL gate(s) named"
    return (not missing_lines, detail, missing_lines)


def _subclauses(clause: str) -> list[str]:
    """Clause pieces that keep a leading or trailing `if`/`once` condition attached to its claim."""
    parts = [part.strip() for part in SUBCLAUSE_BREAK.split(clause) if part.strip()]
    pieces: list[str] = []
    index = 0
    while index < len(parts):
        leading_or_trailing = TRAILING_CONDITION.match(parts[index]) or (
            index + 1 < len(parts) and TRAILING_CONDITION.match(parts[index + 1])
        )
        if leading_or_trailing:
            pieces.append(" ".join(parts[index:]))
            break
        pieces.append(parts[index])
        index += 1
    return pieces


def _success_claim(text: str) -> str:
    """The first unqualified success claim in `text`, or '' when none is stated."""
    for clause in CLAUSE_BREAK.split(text):
        if GOAL_MARKER.match(clause) or GOAL_IMPERATIVE.match(clause):
            continue
        if not QUALIFIER.search(clause) and not NEGATED_CLAIM.search(clause):
            tally = GATE_TALLY.search(clause)
            if tally is not None and tally.group(1) == tally.group(2):
                return tally.group(0)
        for piece in _subclauses(clause):
            if QUALIFIER.search(piece) or NEGATED_CLAIM.search(piece):
                continue
            for pattern in SUCCESS_CLAIMS:
                hit = pattern.search(piece)
                if hit is not None:
                    return hit.group(0)
            for hit in COUNTED_CLAIM.finditer(piece):
                if hit.group(1) == hit.group(2):
                    return hit.group(0)
    return ""


def probe_completion_claim(
    gates: list[dict[str, str]], text: str
) -> tuple[bool, str, list[str]]:
    """Refuse a prose success claim while the last gate ledger records a FAIL."""
    failing = [gate["gate"] for gate in gates if gate["status"] == "FAIL"]
    if not failing:
        return (True, f"no FAIL gate in the last sweep ({len(gates)} gate(s) read)", [])
    claim = _success_claim(text)
    if not claim:
        return (True, f"no completion claim over {len(failing)} FAIL gate(s)", [])
    detail = (
        f"completion claim `{claim}` contradicts {len(failing)} FAIL gate(s): "
        + ", ".join(failing)
    )
    return (False, detail, [detail])


def names_token(text: str, token: str) -> bool:
    """True when `token` appears as a whole path, so `MyCard.gd` is not evidence of `Card.gd`."""
    # The lookarounds are the whole point: a plain `in` would let `Scenes/Card.gd` satisfy
    # `Tools/Card.gd`, and a summary that named the wrong one would print KEPT over lost work.
    pattern = r"(?<![\w.\-])" + re.escape(token) + r"(?![\w\-]|\.\w)"
    return re.search(pattern, text) is not None


def probe_artifact(
    changed: list[str], summary: str, handed: list[str] | None = None
) -> tuple[bool, str, list[str]]:
    """Every changed path is named - by full path, or by a file name no other change shares.

    `handed` is the record `-SmolPrompt` left of the paths it actually printed. A change wider than
    one summary can hold is truncated there, and demanding the rest turns a correct summary into a
    permanent REDO over files it was never shown, so the prompt's own list wins when it exists.
    """
    required = changed if handed is None else handed
    if not required:
        # The two reasons for an empty list are different news, so they read differently: a clean
        # tree has nothing to keep, while a record that named no path is the prompt saying the
        # summary was shown no file - which is passed, not excused.
        detail = (
            "the working tree is clean, nothing to keep"
            if handed is None
            else "the prompt handed over no paths, nothing to keep"
        )
        return (True, detail, [])
    names = [pathlib.PurePosixPath(path).name for path in required]
    text = summary.replace("\\", "/")
    missing = [
        path
        for path, name in zip(required, names)
        if not names_token(text, path) and not (names.count(name) == 1 and names_token(text, name))
    ]
    detail = f"{len(required) - len(missing)}/{len(required)} changed path(s) named"
    if missing:
        # A wide change must not bury the verdict under a list: the count carries the size and
        # the first few carry the shape, which is what the redo needs to start from.
        shown = ", ".join(missing[:MISSING_SHOWN])
        rest = f" (+{len(missing) - MISSING_SHOWN} more)" if len(missing) > MISSING_SHOWN else ""
        detail = f"{len(missing)} changed path(s) dropped: {shown}{rest}"
    listed = [f"changed path not named: {path}" for path in missing]
    return (not missing, detail, listed)


def probe_preservation(
    root: pathlib.Path, summary: str, handed: list[dict[str, str]] | None = None
) -> tuple[bool, str, list[str]]:
    """Every recorded decision and dead end survives - by any three-word window of its choice.

    `handed` is the record `-SmolPrompt` left of the bullets it printed, and it wins when it exists:
    a note that outgrew a screen carries a finished task's lessons, the prompt hands over the newest
    ones, and the older ones stay on disk for the next turn to read. Probing the whole note instead
    demands that a summary reproduce lines it was never asked to keep, which no re-run can repair.
    """
    recorded = read_handoff_sections(root) if handed is None else handed
    if not recorded:
        detail = (
            "HANDOFF.md records no decisions or dead ends to carry"
            if handed is None
            else "the prompt handed over no decisions or dead ends to carry"
        )
        return (True, detail, [])
    text = " " + " ".join(WORD.findall(summary.lower())) + " "
    missing = [
        entry
        for entry in recorded
        if not any(f" {window} " in text for window in windows(entry["key"]))
    ]
    if not missing:
        return (True, f"all {len(recorded)} decision/dead-end bullet(s) carried", [])
    listed = [
        f"{'dead end' if entry['section'] == 'Dead ends' else 'decision'} dropped: {entry['key']}"
        for entry in missing
    ]
    shown = "; ".join(entry["key"] for entry in missing[:MISSING_SHOWN])
    rest = f" (+{len(missing) - MISSING_SHOWN} more)" if len(missing) > MISSING_SHOWN else ""
    detail = f"{len(missing)}/{len(recorded)} decision/dead-end bullet(s) dropped: {shown}{rest}"
    return (False, detail, listed)


def body_under(summary: str, matcher: re.Pattern[str]) -> str | None:
    """The text under the first heading whose title matches `matcher`, up to the next heading."""
    lines = summary.splitlines()
    for index, line in enumerate(lines):
        heading = HEADING.match(line.strip())
        if heading is None or matcher.search(heading.group("text").strip()) is None:
            continue
        body: list[str] = []
        for following in lines[index + 1 :]:
            if HEADING.match(following.strip()):
                break
            body.append(following)
        return "\n".join(body).strip()
    return None


def next_step_body(summary: str) -> str | None:
    """The text under a `Next`/`Next step`/`Next action` heading, up to the next heading anywhere."""
    return body_under(summary, NEXT_STEP)


def session_intent_body(summary: str, shape: str = "") -> str | None:
    """The text under the summary's own intent heading, up to the next heading anywhere.

    `## Session intent` from the keep-list, `## Goal` from the client's automatic compaction: the same
    section under the name its summarizer chose, so the probe asks whether the goal survived rather than
    which word it landed under.
    """
    return body_under(summary, GOAL if shape == "compact" else INTENT)


def read_session_intent(root: pathlib.Path) -> str:
    """The goal `-Intent` recorded, or `""` when the session never stated one.

    One line, read by `Tools/session_health.py` so the probe below and the loop guard's scope-creep
    line cannot disagree about where the goal lives or which line it is.
    """
    return session_health.session_intent(root)


def probe_intent(summary: str, shape: str = "", recorded: str = "") -> tuple[bool, str, list[str]]:
    """The summary states what the session was for, in a filled intent section.

    Structural when no goal was recorded: the goal then lives only in the transcript, so nothing
    here can compare it to an on-disk fact, and the failure it catches is the one that matters - the
    section dropped or left as the labelled blank the keep-list handed out, which is a summary the
    next turn cannot orient itself from. The answer is accepted as a bullet or as prose, and a `<`
    in it is content, not a blank. It reports no `missing` line on purpose: a lost heading is not a
    bullet to paste back, so `--patch` correctly leaves the fix to the writer.

    With `recorded` the probe stops being structural. A summary written from where the session
    ended can state a *different* goal in a perfectly filled section, and the next turn resumes it
    with full confidence - the drift a filled heading cannot show. The rule is the preservation
    probe's: any three-word window of the recorded goal has to survive, so a summary may compress
    the wording but not replace the goal. `reports/session_intent.txt` is the fact compared against,
    and `Tools/session_context.ps1 -SmolPrompt` hands the same line to the summarizer, so the demand
    is evidence the summary was given rather than one it has to invent.
    """
    heading = "Goal" if shape == "compact" else "Session intent"
    body = session_intent_body(summary, shape)
    if body is None:
        return (
            False,
            f"no `## {heading}` section, so the next turn cannot tell what the session was for",
            [],
        )
    # Strip the blanks first, then look for a word left over: `- <the goal>` has none, while
    # `- keep p95 < 16ms` and `- fix Array<int> coercion` have several.
    if not INTENT_WORD.search(PLACEHOLDER.sub(" ", body)):
        if PLACEHOLDER.search(body):
            return (False, f"the {heading} section is the labelled blank, not an answer", [])
        if not body.strip():
            return (False, f"the {heading} section is empty, so the goal was not recorded", [])
        return (False, f"the {heading} section carries no text, so the goal was not recorded", [])
    if not recorded:
        return (True, "the session intent is stated", [])
    # The recorded goal is compared on word windows rather than substrings, so a summary that
    # reflows the sentence still passes while one that swapped the goal cannot: the same leniency
    # the preservation probe gives a compressed decision, and the same reason.
    tokens = " " + " ".join(WORD.findall(body.lower())) + " "
    if any(f" {window} " in tokens for window in windows(recorded)):
        return (True, "the session intent is stated, and it is the goal on record", [])
    return (
        False,
        f"the {heading} section states no goal on record (`{recorded[:80]}`) - the summary drifted",
        [],
    )


def probe_continuation(summary: str, shape: str = "") -> tuple[bool, str, list[str]]:
    """The next action is a file plus an edit, or an honest statement that nothing is queued.

    Both summarizers title this section with `Next`, which `NEXT_STEP` already matches (`Next step` for
    the keep-list, `Next` for the client's own), so `shape` changes only the words of a failure: a note
    told it has no `Next step` when it wrote `## Next` reads as a heading it has to rename.
    """
    heading = "Next" if shape == "compact" else "Next step"
    body = next_step_body(summary)
    if body is None:
        return (
            False,
            f"no `{heading}` section, so the summary cannot be resumed from",
            [f"add a {heading} section naming the file and the edit"],
        )
    if PATH_TOKEN.search(body):
        return (True, "the Next step names a file to open", [])
    if NOTHING_QUEUED.search(body):
        return (True, "the Next step says nothing is queued (an honest no-op)", [])
    return (
        False,
        "the Next step names no file: a paragraph of intent is not a resume point",
        ["name the file and the edit under Next step"],
    )


def build_addendum(missing: list[str]) -> list[str]:
    """The missing lines as one block to paste into the summary; empty when nothing went missing.

    Every missing line is included, because the block is pasted back in and re-checked: a truncated
    addendum would report the same miss forever. Past `ADDENDUM_LIMIT` it stops pretending - a
    summary that lost that much is re-run from the keep-list, not patched.
    """
    if not missing:
        return []
    if len(missing) > ADDENDUM_LIMIT:
        excess = len(missing) - ADDENDUM_LIMIT
        return [
            "## Missing evidence addendum",
            "",
            *[f"- {line}" for line in missing[:ADDENDUM_LIMIT]],
            f"- and {excess} more: the summary lost too much to patch - re-run /smol with the keep-list",
            "",
            "Keep every line above verbatim in the summary, then re-run this check.",
        ]
    return [
        "## Missing evidence addendum",
        "",
        *[f"- {line}" for line in missing],
        "",
        "Keep every line above verbatim in the summary, then re-run this check.",
    ]


def record(root: pathlib.Path, source: str, verdicts: list[dict[str, object]], passed: bool) -> None:
    """Append this run to the history, so a probe that keeps failing is a count and not a memory.

    Written best-effort: a check that could not write its own log must still print its verdict, so a
    failure here is swallowed rather than turned into a red check over a summary that was fine.
    """
    try:
        path = root / HISTORY
        path.parent.mkdir(parents=True, exist_ok=True)
        guard = path.parent / ".gdignore"
        if not guard.is_file():
            # `reports/` holds captures and logs, not project resources: unguarded, the editor
            # imports every one of them on the next scan (`Tools/ReportsDir.gd` writes the same).
            guard.write_text(
                "# Written by Tools/verify_summary.py - generated reports, not project resources.\n",
                encoding="utf-8",
            )
        row = {
            "when": datetime.now().isoformat(timespec="seconds"),
            "source": source[:80],
            "passed": passed,
            "probes": {str(verdict["probe"]): verdict["status"] for verdict in verdicts},
            "missing": {
                str(verdict["probe"]): len(verdict["missing"])  # type: ignore[arg-type]
                for verdict in verdicts
                if verdict["missing"]
            },
        }
        with path.open("a", encoding="utf-8") as handle:
            handle.write(json.dumps(row) + "\n")
    except OSError:
        return


def save_anchor(root: pathlib.Path, summary: str) -> bool:
    """Write a KEPT summary to `reports/last_summary.md`, the base the next compaction merges into.

    Best-effort like `record`: an anchor that could not be written must never turn a green check
    red, and the file is generated state that no gate reads. Only a KEPT run calls this, because a
    summary that failed a probe is the one document the next merge must not start from.
    """
    try:
        path = root / LAST_SUMMARY
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(summary if summary.endswith("\n") else summary + "\n", encoding="utf-8")
        return True
    except OSError:
        return False


def read_history(root: pathlib.Path) -> list[dict[str, object]]:
    """Every recorded run, oldest first; a line a killed process truncated costs one row, not all."""
    path = root / HISTORY
    if not path.is_file():
        return []
    rows: list[dict[str, object]] = []
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if not line.strip():
            continue
        try:
            row = json.loads(line)
        except json.JSONDecodeError:
            continue
        if isinstance(row, dict):
            rows.append(row)
    return rows


def probe_status(row: dict[str, object], probe: str) -> str:
    """What one recorded row said about one probe, or `?` when the row predates that probe."""
    probes = row.get("probes")
    if not isinstance(probes, dict):
        return "?"
    return str(probes.get(probe, "?"))


def print_stats(rows: list[dict[str, object]], as_json: bool = False) -> None:
    """The rates, the probe to tune, and the recent streak - the answer `--stats` exists to give.

    The point is not a score: it is which of the five probes is failing *this checkout's* summaries,
    so the `/smol` keep-list is tightened where it actually loses evidence instead of everywhere.
    `as_json` is the same answer for a caller that parses it, because `--json` must mean the same
    thing in every mode: a `--stats --json` that printed prose would be a request silently ignored.
    The rate divides by the runs that *judged* a probe (`PASS` or `FAIL`) - the denominator
    `Tools/eval_workflow.py` applies to the same history - and a probe nothing judged reports `n/a`
    in prose and `null` here, never a passing 0%.
    """
    total = len(rows)
    kept = sum(1 for row in rows if row.get("passed"))
    # JUDGED: a NOTE or ? is not a verdict; per-row rates disagreed with the eval (85.7 vs 100%).
    judged = {
        probe: sum(1 for row in rows if probe_status(row, probe) in ("PASS", "FAIL"))
        for probe in PROBES
    }
    failures = {probe: sum(1 for row in rows if probe_status(row, probe) == "FAIL") for probe in PROBES}
    if as_json:
        print(json.dumps({
            "runs": total,
            "kept": kept,
            "probes": [
                {
                    "probe": probe,
                    "failed": failures[probe],
                    "judged": judged[probe],
                    "rate": round(100 * failures[probe] / judged[probe], 1) if judged[probe] else None,
                    # A probe failing more often than not is a keep-list problem, not a bad summary.
                    "tune_keep_list": judged[probe] > 0 and failures[probe] * 2 > judged[probe],
                }
                for probe in PROBES
            ],
            "recent": [
                {
                    "when": str(row.get("when", "?")),
                    "passed": bool(row.get("passed")),
                    "source": str(row.get("source", "?")),
                    "missing": _missing(row),
                }
                for row in rows[-RECENT:]
            ],
        }, indent=2))
        return
    if not rows:
        print("verify_summary --stats: no run recorded yet - the history starts at the next check.")
        return
    print(f"verify_summary --stats: {total} run(s), {kept} KEPT, {total - kept} REDO")
    for probe in PROBES:
        runs = judged[probe]
        # A probe failing more often than not is the one the keep-list should name first: that is a
        # habit problem, not a bad summary, and the fix belongs in `-SmolPrompt`, not in re-runs.
        note = "  <- tune the keep-list here" if runs and failures[probe] * 2 > runs else ""
        if runs:
            rate = 100 * failures[probe] / runs
            print(f"  {probe:<13} failed {failures[probe]:>3}/{runs}  {rate:>5.1f}% of judged runs{note}")
        else:
            # An unjudged probe is not a 0% pass: the table has no evidence to report either way.
            print(f"  {probe:<13} failed   0/0    n/a (no run judged it)")
    print("  recent (newest last):")
    for row in rows[-RECENT:]:
        verdict = "KEPT" if row.get("passed") else "REDO"
        dropped = ", ".join(
            f"{name} {count}" for name, count in sorted(_missing(row).items())
        )
        print(
            f"    {str(row.get('when', '?')):<20} {verdict:<5} "
            f"{str(row.get('source', '?'))[:32]:<32} {dropped or '-'}"
        )


def _missing(row: dict[str, object]) -> dict[str, int]:
    """The missing-line counts a row recorded, as a fresh dict of ints (JSON gives `object`)."""
    recorded = row.get("missing")
    if not isinstance(recorded, dict):
        return {}
    return {str(name): int(count) for name, count in recorded.items() if isinstance(count, int)}


def refuse(arguments: argparse.Namespace, source: str, message: str, hint: str = "") -> int:
    """A run that never reached a verdict, in the shape its caller asked for, exiting 2.

    `--json` promises a machine-readable verdict, so every early return has to keep that promise:
    a caller parsing stdout otherwise reads an honest refusal as a tool that printed nothing, the
    one answer an agent cannot act on. Prose stays on stderr for a human, and 2 is what tells both
    readers "no verdict" apart from KEPT and REDO.
    """
    if arguments.json:
        print(json.dumps({
            "summary": source,
            "passed": False,
            "probes": [],
            "error": message,
            "next": hint or "the run answered no verdict, so nothing here is a judgement",
        }, indent=2))
    else:
        print(message, file=sys.stderr)
        if hint:
            print(f"next: {hint}", file=sys.stderr)
    return 2


def main(argv: list[str]) -> int: # noqa: C901 - legacy: complexity 33, do not grow
    # A CJK or em-dash bullet is ordinary summary text, and Windows encodes a redirected stdout
    # with the ANSI page: without this the check dies on its own report instead of printing it.
    # `getattr` because the test harness swaps in a StringIO, which has nothing to reconfigure.
    for stream in (sys.stdout, sys.stderr):
        reconfigure = getattr(stream, "reconfigure", None)
        if reconfigure is not None:
            reconfigure(encoding="utf-8", errors="replace")

    parser = argparse.ArgumentParser(
        description="Verify a compaction summary against the gate ledger and the working tree.",
    )
    source_group = parser.add_mutually_exclusive_group()
    # One source per run: a summary passed twice over (a file and a clipboard) would silently judge
    # the clipboard while the reader believes the file was checked, so argparse refuses both.
    source_group.add_argument("--summary", default="-", help="the summary file, or `-` for stdin")
    source_group.add_argument(
        "--clipboard",
        action="store_true",
        help="read the summary from the OS clipboard (where `/smol` and auto-compaction write it)",
    )
    source_group.add_argument(
        "--latest-transcript",
        action="store_true",
        help="read the summary out of the client's own task transcript - no clipboard round trip",
    )
    parser.add_argument(
        "--task-dir",
        default="",
        help="one task directory to read --latest-transcript from (default: this checkout's newest)",
    )
    parser.add_argument("--root", default="", help="repository root (default: this file's parent)")
    parser.add_argument(
        "--completion-file",
        type=pathlib.Path,
        default=None,
        help="check one handoff or snapshot file for a success claim over a FAIL gate ledger",
    )
    parser.add_argument("--json", action="store_true", help="machine-readable verdicts")
    parser.add_argument(
        "--patch",
        action="store_true",
        help="print the missing lines as one addendum block to paste into the summary",
    )
    parser.add_argument(
        "--copy",
        action="store_true",
        help="put the addendum on the clipboard, so the paste into the summary is one keystroke",
    )
    parser.add_argument(
        "--stats",
        action="store_true",
        help="report which of the five probes this checkout's summaries keep failing, and exit",
    )
    parser.add_argument(
        "--no-record",
        action="store_true",
        help="do not append this run to reports/summary_history.jsonl (a re-check of the same summary)",
    )
    arguments = parser.parse_args(argv)

    root = (
        pathlib.Path(arguments.root).resolve()
        if arguments.root
        else pathlib.Path(__file__).resolve().parent.parent
    )
    # `--stats` answers from the history alone, so it needs no summary and judges none: running it
    # should not cost a row either, or measuring the checker would change what it measures.
    if arguments.completion_file is not None:
        passed, detail, missing = probe_completion_claim(
            read_gates(root), read_summary(str(arguments.completion_file))
        )
        if arguments.json:
            print(json.dumps({
                "file": str(arguments.completion_file),
                "passed": passed,
                "detail": detail,
                "missing": missing,
            }, indent=2))
        else:
            print(f"{'PASS' if passed else 'FAIL'} completion claim: {detail}")
        return 0 if passed else 1
    if arguments.stats:
        print_stats(read_history(root), as_json=arguments.json)
        return 0
    task = pathlib.Path(arguments.task_dir) if arguments.task_dir.strip() else None
    if task is not None and not arguments.latest_transcript:
        return refuse(
            arguments,
            "arguments",
            "verify_summary.py: `--task-dir` only means something with `--latest-transcript`.",
            "add `--latest-transcript` so the directory names a transcript to read, or drop `--task-dir`",
        )
    # A named task is the caller's own claim about where the session lives, so it is read without
    # the checkout test: a fixture, an archived task or a client that stores history elsewhere all
    # name one, and the default path keeps the test because there the wrong task is a real risk.
    checkout = None if task is not None else root
    summary = ""
    source = ""
    if arguments.latest_transcript:
        # One store order, shared with the post-compaction grep: JSON history beside the task first,
        # the full-text session index a build that writes no JSON keeps instead. `resolve` owns that
        # order - the files are the model's own view, and the index is the second chance rather than a
        # second tool - and `locate` turns each absence into the one sentence that names its repair.
        where, rows = transcript_search.resolve(task, checkout)
        if not rows:
            return refuse(
                arguments,
                "transcript",
                f"verify_summary.py: no summary to read - {transcript_search.locate(task, checkout)}",
                "nothing was deleted, so nothing is recoverable here - paste the summary text with "
                "--clipboard, or point --task-dir at the task that holds it",
            )
        compact = compaction_summary(pathlib.Path(where))
        found = summary_in_transcript(rows, assistant_only=True)
        # CHRONOLOGY: the compaction replaced every row before its count, so an older answer is stale.
        if compact is not None and (found is None or before_compaction(found[0], compact.source_count)):
            found = (compact.label, compact.text)
        if found is None:
            # FALLBACK: a client may insert the summary as its own message, so any row is last.
            found = summary_in_transcript(rows, assistant_only=False)
        if found is None:
            return refuse(
                arguments,
                "transcript",
                f"verify_summary.py: {where} holds {len(rows)} message(s) and none "
                f"answers in the keep-list's sections ({', '.join(SKELETON)}) or the "
                f"client's own ({', '.join(COMPACT_SKELETON)}).",
                "re-run /smol - it did not answer in that shape - or paste the summary text with --clipboard",
            )
        label, summary = found
        # The provenance is part of the verdict: a KEPT over a row that was not the summary is the
        # one failure this source can produce, so it names the file and the row it judged.
        source = f"transcript:{where} ({label})"
    elif arguments.clipboard:
        summary, source = read_clipboard(), "clipboard"
    else:
        summary, source = read_summary(arguments.summary), arguments.summary
    if not summary.strip():
        # The machine label and the prose are one value here only by accident: `where` carries the
        # backticks a reader needs, and a caller matching `summary` against what it passed in would
        # otherwise get a string it never typed.
        label = "clipboard" if arguments.clipboard else arguments.summary
        where = "the clipboard" if arguments.clipboard else f"`{label}`"
        return refuse(
            arguments,
            label,
            f"verify_summary.py: no summary text from {where}.",
            "pass `--summary <file>`, pipe the text on stdin, or read it back with --latest-transcript",
        )

    # Two facts about the summary that are worth saying beside the verdict and change neither: which
    # summarizer wrote it, and whether it claims a tool is unusable - the claim that starts a re-read
    # loop when the next turn believes it instead of testing it.
    shape = skeleton_kind(summary)
    outage = tool_outage(summary)

    changed = read_changed(root)
    if changed is None:
        return refuse(
            arguments,
            "git",
            "verify_summary.py: git could not list the working tree.",
            "run it inside the checkout - the artifact probe needs `git status` to know what changed",
        )

    text = flat(summary)
    # One record, two probes: the prompt's own list of what it handed the summarizer. Absent means
    # an older flow or a hand-written summary, and both probes then fall back to the tree and the note.
    handed_paths, handed_bullets = read_keep_file(root) or (None, None)
    results = {
        "intent": probe_intent(summary, shape, read_session_intent(root)),
        "recall": probe_recall(read_gates(root), text, logs=latest_failure_logs(root)),
        "artifact": probe_artifact(changed, text, handed_paths),
        "continuation": probe_continuation(summary, shape),
        "preservation": probe_preservation(root, summary, handed_bullets),
    }
    # The client's own summary was never handed `HANDOFF.md`, so the bullets the preservation probe
    # cannot find are evidence no summarizer ever saw - the false REDO `--stats` reported at 100% before
    # the keep record existed. There it is a note and changes no verdict; a `/smol` summary is still
    # held to every bullet the keep-list gave it.
    advisory = {"preservation"} if shape == "compact" else set()

    def status(name: str) -> str:
        """`PASS`, `FAIL`, or `NOTE` for a miss judged against evidence the summary was never given."""
        if results[name][0]:
            return "PASS"
        return "NOTE" if name in advisory else "FAIL"

    verdicts = [
        {
            "probe": name,
            "status": status(name),
            "detail": results[name][1],
            "missing": results[name][2],
        }
        for name in PROBES
    ]
    passed = all(results[name][0] for name in PROBES if name not in advisory)
    addendum = (
        build_addendum(
            [line for name in PROBES if name not in advisory for line in results[name][2]]
        )
        if arguments.patch or arguments.copy
        else []
    )
    # `None` means there was nothing to copy: a KEPT summary needs no paste, and reporting that as
    # a failed copy would train the reader to ignore the one message that matters.
    copied: bool | None = None
    if arguments.copy:
        copied = write_clipboard("\n".join(addendum) + "\n") if addendum else None

    if arguments.json:
        payload: dict[str, object] = {
            "summary": source,
            "passed": passed,
            "probes": verdicts,
            "shape": shape,
            "tool_outage": outage,
        }
        if arguments.patch or arguments.copy:
            payload["addendum"] = addendum
        if arguments.copy:
            payload["copied"] = copied
        print(json.dumps(payload, indent=2))
    else:
        print(f"verify_summary: {source} ({len(summary)} chars)")
        if shape == "compact":
            print(
                "shape:  the client's own auto-compaction summary - judged against the /smol probes "
                "anyway, because it is the note the session resumes from; `preservation` is a note "
                "there, because nobody handed it HANDOFF.md"
            )
        if outage:
            print(
                f"note:   the summary claims `{outage}` answers nothing - one call settles that, and a "
                "session that obeys the claim re-reads the tree it had already opened"
            )
        for verdict in verdicts:
            print(f"{verdict['status']:<4} {verdict['probe']:<13} {verdict['detail']}")
            # The console stays a verdict; `--patch` is what carries the complete list.
            for line in verdict["missing"][:MISSING_SHOWN]:
                print(f"       {line}")
            extra = len(verdict["missing"]) - MISSING_SHOWN
            if extra > 0:
                print(f"       ... {extra} more (the --patch block lists them all)")
        if passed:
            print("KEPT: every probe passed - the summary can replace the transcript.")
        else:
            print("REDO: re-run /smol with the keep-list, or paste the missing lines from HANDOFF.md.")
            if addendum:
                print("")
                # The addendum is the whole point of `--patch`: one paste turns a REDO into a
                # KEPT without a second `/smol` over a transcript that is already gone.
                for line in addendum:
                    print(line)
        if arguments.copy and addendum and copied:
            print("COPY: the addendum is on the clipboard - paste it into the summary, then re-run this check.")
        elif arguments.copy and addendum:
            print("COPY: no clipboard program answered - paste the block above by hand, it is complete.")
        elif arguments.copy and passed:
            print("COPY: nothing to copy - every probe passed, so the summary is already complete.")
        elif arguments.copy:
            print("COPY: nothing to paste - the miss is a missing section, not a lost line; write it in and re-run.")

    # A KEPT summary becomes the anchor the next `/compress` merges into, so a second compaction
    # carries the first one's sections forward instead of re-deriving them from a transcript that is
    # already gone. Written before the record so one run leaves both, and never on a REDO.
    if passed:
        save_anchor(root, summary)

    # Recorded last, so a run that never reached a verdict leaves no row: the history is about the
    # probe rates, and a crash is not a REDO.
    if not arguments.no_record:
        record(root, source, verdicts, passed)
    return 0 if passed else 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
