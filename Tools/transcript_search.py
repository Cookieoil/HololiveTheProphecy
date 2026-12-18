#!/usr/bin/env python3
"""Search the coding client's own task transcript, so a compaction does not delete the evidence.

    python Tools/transcript_search.py --locate
    python Tools/transcript_search.py "unique constraint" --root .
    python Tools/transcript_search.py "at: _ready" --fixed --task-dir <task>
    python Tools/transcript_search.py --list --root .

Why this exists: `/smol` replaces the transcript with a summary, and `Tools/verify_summary.py` can
only judge what the keep-list *handed over* - a fact the keep-list never named is gone, and the
next turn re-derives it by re-exploring the tree. Cursor's *Dynamic context discovery* answers this
by keeping the history as a file the agent may grep: degrade the summary, keep the evidence
recoverable. This is that record's reader, for the three shapes a client keeps it in: JSON history
under `globalStorage/saoudrizwan.claude-dev/tasks/<id>/`, the per-session store this build fills
instead (`~/.cline/data/sessions/<id>/<id>.messages.json`), and the SQLite full-text session index
(`~/.cline/data/db/session-search.db`) a build that writes no JSON at all uses last.

The checkout gate matters more than the search: a transcript belongs to one workspace, so the tool
claims one only when its text names *this* checkout's absolute path - and the index is claimed the
same way, on its `workspace_root` column normalised so the editor's own spelling of the folder
(`c:\\X` and `C:/X`) is one checkout. Without that rule a scratch tree - a test fixture, a second
clone - would be answered with another task's conversation, which reads as evidence and is not. A
client that persists neither store (or has history turned off) answers `no transcript` instead of an
empty result, because "there is nothing to search" and "the search found nothing" are different
facts and only one is repairable.

Output is `m<index> <role>: <line>`, one hit per line, each flattened to one screen-safe length,
then a summary that counts every match and says how many the cap hid - the same shape
`Tools/search_bounded.py` uses, for the same reason: a capped list that does not count itself reads
as a complete one.

Exit codes: 0 the search ran (`no transcript` and `no matches` are answers), 2 an argument the tool
cannot use - a pattern that will not compile, a task dir that is not a directory.
"""

from __future__ import annotations

import argparse
import json
import os
import pathlib
import re
import sqlite3
import sys

# Every path this tool will look in, in the order it prefers them. `CLINE_TASK_DIR` is the escape
# hatch: a client that moved its storage, a CLI/Kanban run, or a test fixture names its own dir. The
# per-session store below has its own, because a build that keeps both should be able to pin one.
ENV_TASK_DIR = "CLINE_TASK_DIR"
ENV_SESSIONS_DIR = "CLINE_SESSIONS_DIR"
# The client whose task storage this reads. One directory per editor flavour, because the editor
# install owns the path - the same extension writes elsewhere in Insiders and VSCodium, and a CI
# runner has none of them.
CLIENT_STORAGE = "saoudrizwan.claude-dev"
EDITOR_STORAGE_NAMES = ("Code", "Code - Insiders", "VSCodium", "Cursor")
# The files a client writes the conversation into, best first. `api_conversation_history.json` is
# the model's own view (roles and tool blocks); `ui_messages.json` is the rendered chat, kept as a
# fallback because it survives a task whose API history was pruned.
TRANSCRIPT_FILES = ("api_conversation_history.json", "ui_messages.json", "conversation_history.json")
TRANSCRIPT_SUFFIX = ".json"
# Never a transcript: the extension's per-task settings, and metadata a client may write beside the
# history. Reading one would answer a search with a file that holds no conversation.
NOT_TRANSCRIPT = frozenset({"settings.json", "task_metadata.json", "task_history.json"})
# The store this build actually fills, and the one the `tasks/<id>/` history above cannot describe:
# one directory per session holding `<id>.messages.json` (the conversation) and `<id>.compaction.json`
# (the summaries that replaced one). Neither name is a `TRANSCRIPT_FILES` entry, so a reader that knew
# only the task history answered "no history" over a checkout whose whole conversation was on disk -
# the session that prompted this held 1,640 messages and 18.8 MB, and parsed in 0.06 s.
CLIENT_SESSIONS_DIR = (".cline", "data", "sessions")
SESSION_MESSAGES_GLOB = "*.messages.json"
SESSION_COMPACTION_SUFFIX = ".compaction.json"
# WHY: `<id>.json` names the workspace in 400 bytes, where the text test costs a multi-MB read.
SESSION_META_SUFFIX = ".json"
SESSION_META_FIELDS = ("workspace_root", "cwd")
# A transcript is the largest thing this tool reads, and a task that ran for a day can be tens of
# megabytes. Past this the file is refused by name rather than truncated into a confident answer.
# 32 MB rather than 8: the per-session store above measured 18.8 MB for one long session, so the old
# cap refused exactly the sessions a compaction recovery is about - and parsing 19 MB costs 0.06 s.
MAX_TRANSCRIPT_BYTES = 32_000_000
# Keys whose value is bookkeeping or a binary blob rather than conversation: a hit on an id, a
# timestamp or a base64 image names nothing a reader can act on, and walking one costs the whole blob.
NOT_CONTENT_KEYS = frozenset({
    "id", "type", "role", "ts", "timestamp", "uuid", "signature", "tool_use_id",
    "conversationHistoryIndex", "partial", "images", "image", "base64",
})
DEFAULT_LIMIT = 40
MAX_HIT_CHARS = 200
# How many task dirs are examined when the caller names none: a session is one of the last few, and
# scanning a year of history to find it is time spent for an answer that is not there.
SCAN_TASKS = 12
# The other store, and the one this client build actually fills: a SQLite full-text index of every
# message it has seen, keyed by `workspace_root`. No `api_conversation_history.json` is written at
# all on an install that keeps its history here, so a search that only reads files answers "no
# history" over a checkout whose whole conversation is on disk. Read-only, because the client holds
# the database open while a session runs.
ENV_SESSION_DB = "CLINE_SESSION_DB"
CLIENT_DATA_DIR = (".cline", "data", "db")
SESSION_DB_NAME = "session-search.db"
SESSION_TABLE = "session_search"
# The row an indexed session carries beside its messages: exactly one, at `ordinal` -1, whose content
# repeats the opening prompt. Counting it as a message double-counts that prompt and labels a hit
# `m-1 session`, so the conversation is read without it.
SESSION_METADATA_ROLE = "session"
# One session's messages, capped: an index entry is one message and a long task has thousands. The cap
# has to keep the *newest* rows - a summary made moments ago, and the error that prompted this
# recovery, are at the end of the conversation - because an oldest-first cap answers a resume with the
# start of the session and silently drops the half it needs.
MAX_DB_ROWS = 4000


def editor_storage_roots(home: pathlib.Path, editor: str) -> list[pathlib.Path]:
    """One editor's task-history directory on every OS, this platform's own first.

    The order matters because `--locate` names the first candidate when none exists, and a macOS or
    Linux session told to look under `AppData` is being sent to a path that cannot hold anything. All
    three stay in the list: an absent directory simply contributes nothing, so the wrong-platform
    guesses cost nothing while a client that stores history elsewhere is still found.
    """
    windows = home / "AppData" / "Roaming" / editor
    macos = home / "Library" / "Application Support" / editor
    linux = home / ".config" / editor
    platform_order = {
        "win32": (windows, macos, linux),
        "darwin": (macos, windows, linux),
    }
    bases = platform_order.get(sys.platform, (linux, macos, windows))
    return [base / "User" / "globalStorage" / CLIENT_STORAGE / "tasks" for base in bases]


def session_roots() -> list[pathlib.Path]:
    """The per-session store this build fills: one `<session id>` directory each, the override first.

    Kept separate from `editor_storage_roots` because it is not per-editor - the same `.cline` home
    holds every client flavour's sessions - and because it is the store a compaction is visible in: the
    conversation is `<id>.messages.json` and the summary that replaced one is `<id>.compaction.json`.
    `candidate_roots` appends it to the task history rather than replacing it, so a search reaches both
    and `Tools/session_health.py` - which asks `choose_transcript` for the newest conversation that
    names the checkout - ends up reading this store whenever the client fills it.
    """
    override = os.environ.get(ENV_SESSIONS_DIR, "").strip()
    if override:
        return [pathlib.Path(override)]
    return [pathlib.Path.home().joinpath(*CLIENT_SESSIONS_DIR)]


def candidate_roots() -> list[pathlib.Path]:
    """Every directory a client may keep its task history in, this platform's first."""
    roots: list[pathlib.Path] = []
    override = os.environ.get(ENV_TASK_DIR, "").strip()
    if override:
        roots.append(pathlib.Path(override))
    home = pathlib.Path.home()
    for editor in EDITOR_STORAGE_NAMES:
        roots.extend(editor_storage_roots(home, editor))
    roots.extend(session_roots())
    return roots


def session_db() -> pathlib.Path:
    """The client's full-text session index, or the path its install would use on this platform.

    `CLINE_SESSION_DB` is the escape hatch a test fixture, or a client that moved its store, names -
    the same way `CLINE_TASK_DIR` is for the JSON history. The path comes back whether or not it
    exists, so a caller reporting "no history" can name the file it looked for.
    """
    override = os.environ.get(ENV_SESSION_DB, "").strip()
    if override:
        return pathlib.Path(override)
    return pathlib.Path.home().joinpath(*CLIENT_DATA_DIR, SESSION_DB_NAME)


def index_key(checkout: pathlib.Path) -> str:
    """How this checkout appears in the index's `workspace_root` column: lower case, forward slashes.

    The column holds the editor's own spelling of the folder, so one repository lands there as both
    `c:\\GodotProjects\\X` and `C:/GodotProjects/X`. Comparing the normalised forms is what keeps a
    session indexed under the other spelling from reading as no history. A trailing separator is
    dropped from both sides of the comparison, because a client that writes one would otherwise read
    as a different folder.
    """
    return workspace_key(checkout.resolve().as_posix())


def workspace_key(spelling: str) -> str:
    """One workspace spelling normalised the way `index_key` compares: stripped, slashes, lower case.

    One function rather than two spellings of the rule: `index_key` normalises a resolved path and
    `session_workspace` normalises the metadata's own text, and the comparison between the two is only
    exact while both run through here. Whitespace is stripped because a field written as `" C:\\Repo "`
    names the same folder, and a trailing separator is dropped for the same reason it already was.
    """
    return spelling.strip().replace("\\", "/").lower().rstrip("/")


def session_workspace(path: pathlib.Path) -> str | None:
    """The workspace a per-session store states for `<id>.messages.json`, normalised like `index_key`.

    The client writes `<id>.json` beside every conversation, naming `workspace_root` and `cwd`. That
    is the exact ownership test: it refuses a sibling checkout sharing a name prefix (`Repo` against
    `Repo2`), it cannot be fooled by a command's output that happens to print another checkout's
    path, and it answers before the multi-megabyte conversation beside it is read. `None` means the
    path is not a session conversation, or its metadata is missing or unusable, so the caller falls
    back to the text test a fixture or an older store needs.
    """
    suffix = SESSION_MESSAGES_GLOB.lstrip("*")
    if not path.name.endswith(suffix):
        return None
    metadata = path.with_name(path.name[: -len(suffix)] + SESSION_META_SUFFIX)
    try:
        decoded = json.loads(metadata.read_text(encoding="utf-8", errors="replace"))
    except (OSError, json.JSONDecodeError):
        return None
    if not isinstance(decoded, dict):
        return None
    for field in SESSION_META_FIELDS:
        value = decoded.get(field)
        if isinstance(value, str) and value.strip():
            return workspace_key(value)
    return None


def session_belongs_to(path: pathlib.Path, checkout: pathlib.Path | None) -> bool | None:
    """Whether one session conversation belongs to `checkout`, tri-state so the caller keeps its fallback.

    `True` is a metadata match on this checkout exactly; `False` is metadata naming another workspace,
    which no text inside the conversation can overrule; `None` means there is no metadata to ask (a
    fixture, an older store) or no checkout to ask about, so the text test still runs. Both
    `choose_transcript` and `sprint_tracker.session_turns` settle ownership here: re-deriving the
    comparison at a second call site is how the two tools came to disagree about one session's turns.
    """
    stated = session_workspace(path)
    if stated is None or checkout is None:
        return None
    return stated == index_key(checkout)


def session_db_uri(path: pathlib.Path) -> str:
    """`path` as a read-only SQLite URI, percent-encoded, so a `#`, `?` or `%` in it still opens.

    `file:{path}?mode=ro` is not a URI when the path is pasted in unescaped: SQLite takes the query
    from the first `?` and a `#` ends the filename, so a checkout under either character - or a
    `CLINE_SESSION_DB` pointed at one - opened a different file and answered "no readable index".
    `Path.as_uri` percent-encodes the path and spells a Windows drive the way SQLite expects.
    """
    return f"{path.resolve().as_uri()}?mode=ro"


def history_rows(checkout: pathlib.Path | None) -> list[tuple[str, str]] | None:
    """The newest conversation this client indexed for `checkout`, as `(label, text)` rows.

    Three answers, and the difference is the point: `None` is an install that keeps no readable
    index, `[]` is an index with no session for this checkout, and a list is the conversation. Only
    the middle one is worth retrying after the client writes its index - which is also how a summary
    made moments ago reads, because the client indexes a session as it goes rather than on demand.

    Read-only, and tolerant of a locked or corrupt file: it reads as an index that could not be
    read (`None`), never as an empty one - a busy file is not evidence that nothing happened.

    Labels are `<session>/m<ordinal> <role>`: the session id is part of the provenance because the
    index is written while a session runs, so an answer here can still be the previous session's.

    The session's own metadata row (`role` = `SESSION_METADATA_ROLE`) is not a message and is left
    out, and the `MAX_DB_ROWS` cap is applied newest-first so a session past the cap keeps its end
    rather than its opening.
    """
    if checkout is None:
        return None
    path = session_db()
    if not path.is_file():
        return None
    try:
        connection = sqlite3.connect(session_db_uri(path), uri=True)
    except sqlite3.Error:
        return None
    try:
        newest = connection.execute(
            f"select session_id from {SESSION_TABLE} "
            "where rtrim(lower(replace(workspace_root, char(92), '/')), '/') = ? "
            "group by session_id order by max(started_at) desc limit 1",
            (index_key(checkout),),
        ).fetchone()
        if newest is None:
            return []
        rows = connection.execute(
            f"select ordinal, role, content from {SESSION_TABLE} "
            "where session_id = ? and role <> ? "
            "order by cast(ordinal as integer) desc limit ?",
            (newest[0], SESSION_METADATA_ROLE, MAX_DB_ROWS),
        ).fetchall()
    except sqlite3.Error:
        # A lock, a truncated file or a schema that is not this table: none of those is an index
        # that holds nothing, so it answers "unreadable" rather than "empty".
        return None
    finally:
        connection.close()
    # The session id rides in the label: the index is written as a session runs, so it can still hold
    # yesterday's conversation when today's summary is asked about - and a verdict that names the
    # session it read makes that visible instead of silently grading the wrong answer.
    session = str(newest[0])
    return [
        (f"{session}/m{str(ordinal).strip()} {str(role).strip()}", str(content or ""))
        for ordinal, role, content in reversed(rows)
    ]


def transcript_in(directory: pathlib.Path) -> list[pathlib.Path]:
    """The conversation files a task directory holds, best first by name, newest first by date."""
    if not directory.is_dir():
        return []
    named: list[pathlib.Path] = []
    for name in TRANSCRIPT_FILES:
        candidate = directory / name
        if candidate.is_file():
            named.append(candidate)
    if named:
        return named
    # The per-session store names its conversation `<id>.messages.json` beside the `<id>.compaction.json`
    # summaries. Both end in `.json`, and the summary is the half a compaction *kept*: answering a
    # search from it reports the paraphrase, so it is excluded by name rather than left to the
    # fallback's ordering - and the conversation is matched first because it is the transcript.
    session = [entry for entry in directory.glob(SESSION_MESSAGES_GLOB) if entry.is_file()]
    if session:
        return sorted(session, key=lambda path: path.stat().st_mtime, reverse=True)
    # A client that renamed its history file still leaves one JSON that is not the settings, so the
    # fallback is the newest such file rather than a hardcoded name a version bump would break.
    extras = [
        entry for entry in directory.glob(f"*{TRANSCRIPT_SUFFIX}")
        if entry.is_file()
        and entry.name not in NOT_TRANSCRIPT
        and not entry.name.endswith(SESSION_COMPACTION_SUFFIX)
    ]
    return sorted(extras, key=lambda path: path.stat().st_mtime, reverse=True)


def task_directories(root: pathlib.Path | None) -> list[pathlib.Path]:
    """The task directories worth looking at, newest first: the explicit dir first, then history."""
    if root is not None:
        return [root]
    found: list[pathlib.Path] = []
    for base in candidate_roots():
        if not base.is_dir():
            continue
        try:
            children = [entry for entry in base.iterdir() if entry.is_dir() and transcript_in(entry)]
        except OSError:
            continue
        found.extend(sorted(children, key=lambda path: path.stat().st_mtime, reverse=True))
    return found


def message_text(value: object) -> str:
    """Every readable string inside one message's content, joined - the text a search can read.

    Three shapes arrive here: a plain string, a list of content blocks (`{"type": "text", "text"}`,
    `{"type": "tool_use", "input": {"commands": [...]}}`) and a dict of fields. Walking the keys
    generically rather than from a fixed list is what keeps the tool working when a client adds a
    block type or a tool adds a parameter: an unknown key still carries its strings, so the command,
    the path or the pattern a tool was called with stays searchable. A fixed key list silently
    dropped exactly those - the tools' own arguments - which is the evidence a compaction costs most
    often. Bookkeeping and binary fields are skipped by name (`NOT_CONTENT_KEYS`).
    """
    parts: list[str] = []
    if isinstance(value, str):
        parts.append(value)
    elif isinstance(value, (int, float)) and not isinstance(value, bool):
        parts.append(str(value))
    elif isinstance(value, list):
        parts.extend(message_text(entry) for entry in value)
    elif isinstance(value, dict):
        for key, nested in value.items():
            if str(key) in NOT_CONTENT_KEYS:
                continue
            parts.append(message_text(nested))
    return "\n".join(part for part in parts if part)


def messages(payload: object) -> list[tuple[str, str]]:
    """A transcript payload as `(role, text)` rows, in transcript order.

    Both known shapes are lists of dicts: the API history keys a row by `role`, the rendered chat
    keys it by the message `type`. A payload that is one object (a wrapper around the list) is
    unwrapped by taking the first list it holds, so a client's envelope change is not an empty
    answer.
    """
    rows = payload
    if isinstance(payload, dict):
        rows = next((value for value in payload.values() if isinstance(value, list)), [])
    if not isinstance(rows, list):
        return []
    found: list[tuple[str, str]] = []
    for index, row in enumerate(rows, start=1):
        if isinstance(row, str):
            found.append((f"m{index}", row))
            continue
        if not isinstance(row, dict):
            continue
        role = row.get("role") or row.get("type") or row.get("say") or "message"
        found.append((f"m{index} {str(role).strip()}", message_text(row)))
    return found


def checkout_tokens(root: pathlib.Path) -> list[str]:
    """The spellings a transcript uses for this checkout: its absolute path, in the slash styles.

    The JSON-escaped backslash spelling is load-bearing: a `.messages.json` written on Windows holds
    `C:\\Projects\\X` as `C:\\\\Projects\\\\X`, so a raw-text reader that knew only the single-backslash
    form answered "another workspace" over this one and dropped every turn it held.
    """
    resolved = root.resolve()
    windows = str(resolved).replace("/", "\\")
    spellings = [
        resolved.as_posix(),
        windows,
        windows.replace("\\", "\\\\"),
        resolved.as_posix().replace(" ", "%20"),
    ]
    return list(dict.fromkeys(spellings))


def names_checkout(text: str, tokens: list[str]) -> bool:
    """Whether a transcript's text names this checkout, case-insensitively.

    The absolute path rather than the folder name: two clones of one repository share the name, and
    a scratch fixture in a temp directory must never be answered with a real task's conversation.
    """
    lowered = text.lower()
    return any(token and token.lower() in lowered for token in tokens)


def read_transcript(path: pathlib.Path) -> list[tuple[str, str]]:
    """The rows of one transcript file; an unreadable or oversized file is a refusal, not a blank."""
    try:
        size = path.stat().st_size
    except OSError as failure:
        raise ValueError(f"could not read {path}: {failure}") from failure
    if size > MAX_TRANSCRIPT_BYTES:
        raise ValueError(
            f"{path} is {size // 1_000_000} MB, past the {MAX_TRANSCRIPT_BYTES // 1_000_000} MB cap"
        )
    try:
        payload = json.loads(path.read_text(encoding="utf-8", errors="replace"))
    except (OSError, json.JSONDecodeError) as failure:
        raise ValueError(f"{path} is not readable JSON: {failure}") from failure
    return messages(payload)


def choose_transcript(
    root: pathlib.Path | None, checkout: pathlib.Path | None
) -> tuple[pathlib.Path, list[tuple[str, str]]] | None:
    """The first transcript that parses and, when a checkout is named, belongs to it.

    Ownership is settled by the session's own `<id>.json` when it has one: a stated workspace is
    compared exactly, and a mismatch is skipped before the conversation beside it is read. A file
    with no metadata (a fixture, an older store) keeps the text test, which needs the parsed rows.
    """
    tokens = checkout_tokens(checkout) if checkout is not None else []
    for task in task_directories(root)[:SCAN_TASKS]:
        for path in transcript_in(task):
            owned = session_belongs_to(path, checkout)
            if owned is False:
                continue
            try:
                rows = read_transcript(path)
            except ValueError:
                continue
            if not tokens or owned or names_checkout(
                "\n".join(text for _role, text in rows), tokens
            ):
                return path, rows
    return None


def oversized_transcript(root: pathlib.Path | None) -> tuple[pathlib.Path, int] | None:
    """The first transcript refused for size alone, as `(path, bytes)`; `None` when none was.

    `choose_transcript` swallows the refusal on purpose - a store with one unreadable task still
    answers from the next one - but the caller that *reports on* a session cannot afford the same
    silence: past the cap the answer is `no history`, the reading a card treats as "nothing to see",
    when the truth is a store so large that the loop which filled it is the reason it was refused.
    The checkout test cannot run here because it needs the text, so the path and size are reported and
    the caller says which half of the question it could not answer.
    """
    for task in task_directories(root)[:SCAN_TASKS]:
        for path in transcript_in(task):
            try:
                size = path.stat().st_size
            except OSError:
                continue
            if size > MAX_TRANSCRIPT_BYTES:
                return path, size
    return None


def locate(root: pathlib.Path | None, checkout: pathlib.Path | None) -> str:
    """One line naming the conversation a session would search, or why there is none.

    Both stores are named in the same order `resolve` reads them, so `--locate`, a search and
    `verify_summary --latest-transcript` cannot disagree about where history lives. The index is
    consulted only for the default path: a named task directory is the caller's own claim about where
    the session is, and the index is keyed by workspace rather than by directory.
    """
    chosen = choose_transcript(root, checkout)
    if chosen is not None:
        path, rows = chosen
        return f"transcript: {path.as_posix()} ({len(rows)} message(s))"
    # Three different absences, and only some of them are repairable. A named task dir with no
    # conversation is a wrong path; a task that exists but belongs to another workspace means the
    # evidence for *this* checkout was never on disk; and a client that persists nothing at all means
    # there is nothing to recover anywhere. Saying "no matches" for any of them denies the difference,
    # and saying "no history" over a directory that visibly holds a task is a false statement.
    if root is not None:
        return f"no transcript: {root} holds no readable conversation file - nothing was deleted here"
    index_path = session_db().as_posix()
    indexed = history_rows(checkout) if checkout is not None else None
    if indexed:
        return f"transcript: {index_path} ({len(indexed)} message(s))"
    # A task directory that holds a conversation for another workspace is the most actionable
    # absence: it is visible on disk and `--task-dir` reaches it, so it is reported before the index's
    # own (true but less useful) "this checkout is not indexed".
    tasks = task_directories(None)[:SCAN_TASKS]
    if tasks and checkout is not None:
        return (
            f"no transcript: {len(tasks)} task dir(s) hold a conversation and none names {checkout}, "
            "so none belongs to this checkout - pass --task-dir <task> to search one anyway, or "
            "--list to see them"
        )
    if indexed == []:
        # The index is readable and this checkout is simply not in it, which is a different fact from
        # an index that could not be read - and the only one of the two that naming a task dir fixes.
        return (
            f"no transcript: the session index {index_path} holds no session for {checkout} - "
            "nothing was deleted here, so there is nothing to recover"
        )
    # Every directory that exists, so a client keeping its history somewhere unusual is named rather
    # than hidden behind the platform default; with none on disk, the default that this platform
    # would use is the one path worth naming.
    existing = [path for path in candidate_roots() if path.is_dir()]
    candidates = ", ".join(str(path) for path in (existing or candidate_roots()[:1]))
    return (
        f"no transcript: this client persists no task history under {candidates} and no readable "
        f"session index at {index_path} - nothing was deleted, so there is nothing to recover"
    )


def resolve(
    task: pathlib.Path | None, checkout: pathlib.Path | None
) -> tuple[str, list[tuple[str, str]]]:
    """The conversation to search as `(where, rows)`, files first; `where` is "" when there is none.

    Two stores, in one order: the JSON history is the model's own view of the conversation, and the
    session index is what a build that writes no JSON keeps instead. `rows` empty means neither one
    holds this checkout, which is the only case where `locate` has an honest absence to report - so
    it is decided here rather than twice.
    """
    chosen = choose_transcript(task, checkout)
    if chosen is not None:
        return (chosen[0].as_posix(), chosen[1])
    if checkout is None:
        return ("", [])
    return (session_db().as_posix(), history_rows(checkout) or [])


def search(rows: list[tuple[str, str]], pattern: re.Pattern[str], limit: int) -> str:
    """The bounded report: every hit up to `limit`, then the count and what the cap left out."""
    hits: list[str] = []
    total = 0
    for label, text in rows:
        for line in text.splitlines():
            if not pattern.search(line):
                continue
            total += 1
            if len(hits) < limit:
                snippet = " ".join(line.split())
                if len(snippet) > MAX_HIT_CHARS:
                    snippet = snippet[:MAX_HIT_CHARS] + "..."
                hits.append(f"{label}: {snippet}")
    if total == 0:
        return "no matches"
    summary = f"{total} match(es) in {len(rows)} message(s)"
    if total > len(hits):
        summary += f"; showing the first {len(hits)} - narrow the pattern or raise --limit"
    return "\n".join([*hits, "", summary])


def build_pattern(text: str, fixed: bool, ignore_case: bool) -> re.Pattern[str]:
    """The caller's text as a compiled pattern, or a `ValueError` naming why it cannot be one."""
    source = re.escape(text) if fixed else text
    flags = re.IGNORECASE if ignore_case else 0
    try:
        return re.compile(source, flags)
    except re.error as refusal:
        raise ValueError(f"`{text}` is not a usable regular expression: {refusal}") from refusal


def list_tasks(task: pathlib.Path | None, checkout: pathlib.Path | None) -> str:
    """What history exists, newest first - the answer when a search would otherwise be a guess.

    Two stores answer, so a build that keeps only the session index must not read as "nothing is
    recoverable": the index is named beside the task dirs, and it is the whole answer when the client
    writes no `api_conversation_history.json` at all. The absence below is therefore reserved for a
    machine where neither store holds anything - the one case where a retry buys nothing.
    """
    tasks = task_directories(task)[:SCAN_TASKS]
    lines: list[str] = []
    if tasks:
        lines.append(f"transcript_search: {len(tasks)} task dir(s), newest first")
        for entry in tasks:
            files = transcript_in(entry)
            size = sum(path.stat().st_size for path in files) if files else 0
            lines.append(f"  {entry.name}  {size:>9,} B  {files[0].name if files else '(no transcript)'}")
    indexed = history_rows(checkout) if checkout is not None else None
    if indexed:
        if not lines:
            lines.append("transcript_search: the session index, and no task directory file")
        lines.append(f"  index: {session_db().as_posix()}  {len(indexed):>9,} message(s)")
    if not lines:
        return "no transcript: no task directory holds a conversation file, so nothing is recoverable"
    return "\n".join(lines)


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="Search the coding client's task transcript, bounded.",
    )
    parser.add_argument("pattern", nargs="?", default="", help="The regex (or literal, with --fixed) to find.")
    parser.add_argument(
        "--root",
        default=".",
        help="The checkout a transcript must name before it is searched (default: cwd).",
    )
    parser.add_argument("--task-dir", default="", help="One task directory, instead of the newest history.")
    parser.add_argument("--locate", action="store_true", help="Print the transcript path and exit.")
    parser.add_argument("--list", action="store_true", help="List the task dirs that hold a transcript.")
    parser.add_argument("--limit", type=int, default=DEFAULT_LIMIT, help="Hits printed (default 40).")
    parser.add_argument("--fixed", action="store_true", help="Treat the pattern as literal text.")
    parser.add_argument("--ignore-case", action="store_true", help="Match without regard to case.")
    arguments = parser.parse_args(argv)

    task = pathlib.Path(arguments.task_dir) if arguments.task_dir.strip() else None
    if task is not None and not task.is_dir():
        print(f"transcript_search: `{arguments.task_dir}` is not a directory", file=sys.stderr)
        return 2
    # A named task dir is the caller's own claim about where the session lives, so it is searched
    # without the checkout test: a fixture, an archived task, or a client that stores history
    # elsewhere all name one explicitly, and refusing them would make the tool useless where it is
    # most needed. The default path keeps the test, because there the wrong task is a real risk.
    checkout = None if task is not None else pathlib.Path(arguments.root)

    if arguments.list:
        print(list_tasks(task, checkout))
        return 0
    where, rows = resolve(task, checkout)
    if arguments.locate:
        if rows:
            print(f"transcript: {where} ({len(rows)} message(s))")
        else:
            print(locate(task, checkout))
        return 0
    if not arguments.pattern.strip():
        print("transcript_search: a pattern is required (or use --list / --locate)", file=sys.stderr)
        return 2
    try:
        pattern = build_pattern(arguments.pattern, arguments.fixed, arguments.ignore_case)
    except ValueError as refusal:
        print(f"transcript_search: {refusal}", file=sys.stderr)
        return 2

    if not rows:
        print(locate(task, checkout))
        print("next: pass --task-dir <task> to search one task, or --list to see what exists")
        return 0
    limit = max(1, min(arguments.limit, 500))
    print(f"transcript_search: {where} ({len(rows)} message(s))")
    print(search(rows, pattern, limit))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
