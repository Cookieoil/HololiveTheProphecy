#!/usr/bin/env python3
"""Supervisor pace guard and sprint ledger: hours, milestones and today's goal, from evidence.

    python Tools/sprint_tracker.py                        # the dashboard
    python Tools/sprint_tracker.py --live                 # only what a turn can act on, silent when healthy
    python Tools/sprint_tracker.py --set-day "<outcome>"  # today's goal, written to reports/sprint_state.json
    python Tools/sprint_tracker.py --set-day --tomorrow "<outcome>"
    python Tools/sprint_tracker.py --day-done             # mark today's goal won
    python Tools/sprint_tracker.py --day-undone           # reopen it (the board's Won toggle)
    python Tools/sprint_tracker.py --retro                # the end-of-sprint summary
    python Tools/sprint_tracker.py --check                # lint ROADMAP.md
    python Tools/sprint_tracker.py --init --quiet 23:00-07:30 --daily-cap 8.5
    python Tools/sprint_tracker.py --json

Why this exists: an agent works through the night, and the human supervising it is the one who pays
for a long session - this repository's own history says so (714 commits in 30 days, 35 to 75 a day,
with sessions running past midnight into the hours the supervisor sleeps). Riot's practice for a
feature team - track what a feature consumes, not what a person sits - is the right lens here, but
only when the number is measured rather than reported: a time sheet is the first thing a busy day
elides, and a self-logged hour is a number nobody can trust.

So the hours come from two stores that already exist. The human side is the client's own session
store (`Tools/transcript_search.py` owns where it lives), counting only a real `<user_input>` turn:
the per-turn store labels almost every `user` row `tool_result` or `<hook_context>`, so a naive
`role == user` count measures the agent's autonomy as the supervisor's crunch. The machine side is
`git log --no-merges` with the *author* date, because a branch rebased and merged a week later would
otherwise report the merge day as a 30-commit crunch and the week it was written as idle - and the
`--since` flag filters the *committer* date, so the author date is re-checked after the parse
instead of trusted. Both streams are pooled, deduplicated and clustered, so a forked session
recorded twice counts once and a ten-minute gap inside a working block does not split it.

What the ledger protects is time, not only output. The day rolls over at 04:00 rather than midnight,
because a 23:30 start and a 01:00 finish are one evening rather than two days, and a block that
spans the boundary is cut there so the hours after it belong to the day that worked them. The quiet
window and the daily and weekly ceilings are tuned by `--init` instead of hardcoded to an office day,
and the wrap-up line never blocks a commit: it asks for `/checkpoint` and rest, which is what a
supervisor with a life needs at 23:00, not one more gate in front of their work.

The plan side lives in the committed `ROADMAP.md`: milestones with a date and a playable exit
criterion, a cooldown between them, and the sprint's feature bets each carrying an *appetite* in
hours (the Shape Up rule - fixed time, variable scope, so a bet past its appetite triggers scope
hammering instead of a longer night). Today's goal is not plan: it is written every morning and
flipped every night, so it lives in gitignored `reports/sprint_state.json` beside the personal
tuning - a committed file rewritten daily would dirty the tree on every editable day, invalidate
`verify_done.ps1` and collide across branches. Goals are keyed by workday, so `--set-day --tomorrow`
writes the note the 22:30 brain-dump prompt asks for without displacing the goal the day just won.
The tuning and the daily goals share the shape `reports/task_progress.json` and
`reports/devloop_state.json` already use.

Honest limits, stated rather than discovered later: the session read claims every file the client
touched since the sprint began and keeps `reports/sprint_cache.json` of the turns each one held, so
a re-run costs a `stat()` per file rather than a multi-megabyte parse and a long sprint cannot
silently truncate its own history; the commit read reaches back to the sprint start or
`HISTORY_DAYS`, whichever is older, so a sprint longer than the streak still counts its own days; a
workday whose only activity was reading, with no commit and no prompt, is invisible to every
evidence source here; and the streak counts days with a landed commit, because a supervision-only
day is not distinguishable from a day off. Each is a measurement choice, and the card prints what it
measured.

Exit codes: 0 the mode answered, 1 a refusal (`--check` found a gap, today's goal is not set, was
already won, or has nothing to reopen), 2 an argument the tool cannot use.
"""

from __future__ import annotations

import argparse
import dataclasses
import datetime
import json
import os
import pathlib
import re
import subprocess
import sys
import typing

import kanban_board
import transcript_search

# A day is measured from 04:00: a 01:00 finish is the evening that began at 21:00, not a second day.
DEFAULT_ROLLOVER_HOUR = 4
DEFAULT_DAILY_CAP = 8.5
DEFAULT_CRUNCH_HOURS = 10.0
DEFAULT_WEEKLY_CAP = 40.0
# The supervisor's own schedule: quiet from 23:00 (wind-down) to 07:30 (wake), tuned by `--init`.
DEFAULT_QUIET = ("23:00", "07:30")
# The 22:30 brain-dump slot from the same schedule: the note that ends the day before lights-out.
BRAIN_DUMP_START = (22, 30)
BRAIN_DUMP_END = (23, 0)
# A longer gap is a break: it keeps an afternoon and its coffee breaks one block, not six fragments.
SESSION_GAP_MINUTES = 30
# A lone commit still cost the approach around it; without this a one-commit day reads as 0.0 h.
BLOCK_LEAD_IN_MINUTES = 15
# The same prompt lands in two files when a client forks a session; within a minute it is one event.
DUPLICATE_SECONDS = 60
# A day under this is not a workday: it opens the card, it does not start a streak.
WORKDAY_FLOOR_HOURS = 1.0
# Six days straight is where a rest day stops being optional; the seventh is where quality drops.
REST_STREAK_LIMIT = 6
# A milestone inside this window is close enough that a slipped bet is a schedule risk, not a mood.
MILESTONE_WARN_DAYS = 7
# Harness drift needs enough commits for a share to mean something: 3 commits at 2 of them is noise.
DRIFT_MIN_COMMITS = 20
DRIFT_HARNESS_SHARE = 0.5
# The streak looks back this far, which is longer than a sprint so two sprints back to back show.
HISTORY_DAYS = 14
# `--since` reads the committer date, so the window starts early and the author date decides.
SINCE_SLACK_DAYS = 30
MAX_LIVE_LINES = 4
# Wide enough for the longest label (`milestone`) plus a gap, so the card stays one table.
LABEL_WIDTH = 11
SECTION = re.compile(r"^##\s+(.+?)\s*$")
ENTRY = re.compile(r"^###\s+(.+?)\s*$")
KEY_VALUE = re.compile(r"^\s*-\s+([A-Za-z][\w -]*?)\s*:\s*(.*?)\s*$")
BET = re.compile(r"^\s*-\s+\[(~)?\s*([0-9]+(?:\.[0-9]+)?)h\]\s*([^:]+):\s*(.+?)\s*$")
DATE_IN_TEXT = re.compile(r"\b(\d{4})-(\d{2})-(\d{2})\b")
FIRST_DIGITS = re.compile(r"(\d+)")
CLOCK = re.compile(r"^([01]?\d|2[0-3]):([0-5]\d)$")
# Machine rows in the `user` role: a real turn opens with `<user_input>` or plain prose instead.
# The client's own resume note is machine too - it reads like an instruction and is not one.
MACHINE_PREFIXES = (
    "<hook_context", "<environment_details", "<tool_result", "<system", "<context_",
    "previous turn ended unexpectedly",
)
# Paths that count as harness work, so a month of self-polishing is a number, not a feeling.
HARNESS_PREFIXES = ("Tools/", ".agents/", ".cline/", ".github/", ".githooks/", "Docs/", "addons/")
HARNESS_ROOT_FILES = frozenset({
    "AGENTS.md", ".clinerules", "GLOSSARY.md", "README.md", "ROADMAP.md", "HANDOFF.md", "PLAN.md",
    "kanban_tasks_data.kanban",
})
# Scopes that name the harness even when the commit also carries a test or a doc for a tool.
HARNESS_SCOPES = frozenset({
    "tools", "tooling", "harness", "session", "planning", "rules", "runbooks", "glossary", "slop",
    "ci", "kanban", "docs", "agents", "agent-tools", "preflight", "review", "gates", "sprint",
    "doctor", "checkpoint", "compress", "roadmap", "anti-slop", "comments", "adr", "addons",
})
STATE_RELATIVE = ("reports", "sprint_state.json")
CACHE_RELATIVE = ("reports", "sprint_cache.json")
SUMMARY_RELATIVE = ("reports", "sprint_summary.json")
CACHE_VERSION = 2
ROADMAP_NAME = "ROADMAP.md"
BOARD_NAME = kanban_board.BOARD_NAME
# A commit names the task it serves as `(#21)`; that handle outranks a scope match.
TASK_CODE = re.compile(r"#(\d+)\b")


@dataclasses.dataclass
class SprintTask:
    """One task the board says is in this sprint: the plan the supervisor can edit without git."""

    code: int
    title: str
    stage: str
    done: bool
    sprint: bool
    appetite: float
    scopes: tuple[str, ...]
    steps_done: int
    steps_total: int
    attachments: int
    created: datetime.datetime | None = None


@dataclasses.dataclass
class Bet:
    """One sprint bet: a fixed hour appetite spent on a scope, must-have unless marked `~`."""

    title: str
    appetite: float
    nice: bool
    scopes: tuple[str, ...]


@dataclasses.dataclass
class Milestone:
    """One playable target weeks or months out, with the exit criterion and its cooldown."""

    title: str
    target: datetime.date | None
    exit_criterion: str
    cooldown: str
    status: str


@dataclasses.dataclass
class Today:
    """Today's expected goal: written every morning, flipped every night, never committed plan."""

    date: datetime.date | None = None
    goal: str = ""
    stretch: str = ""
    done: bool = False


@dataclasses.dataclass
class Roadmap:
    """The committed plan: milestones and the sprint's bets. The daily goal lives in the state file."""

    milestones: list[Milestone] = dataclasses.field(default_factory=list)
    bets: list[Bet] = dataclasses.field(default_factory=list)
    bad_bets: list[str] = dataclasses.field(default_factory=list)
    sprint_name: str = ""
    sprint_start: datetime.date | None = None
    sprint_days: int = 7
    legacy_today: bool = False

    @property
    def span(self) -> int:
        """The window every card and read uses: a `- length: 0` typo reads as one day, not `day 1/0`."""
        return max(1, self.sprint_days)


@dataclasses.dataclass
class Usage:
    """Where the sprint's measured hours went: per bet, harness, product, or no commit at all."""

    bets: dict[str, float] = dataclasses.field(default_factory=dict)
    tasks: dict[int, float] = dataclasses.field(default_factory=dict)
    product: float = 0.0
    harness: float = 0.0
    unattributed: float = 0.0
    commits: int = 0
    harness_commits: int = 0

    @property
    def measured(self) -> float:
        return self.product + self.harness + self.unattributed

    @property
    def committed(self) -> float:
        return self.product + self.harness

    @property
    def product_share(self) -> float:
        return self.product / self.committed if self.committed > 0 else 0.0

    @property
    def harness_share(self) -> float:
        return self.harness_commits / self.commits if self.commits > 0 else 0.0


class Commit(typing.NamedTuple):
    """One landed non-merge commit: when it was authored, what it says, and what it touched."""

    at: datetime.datetime
    subject: str
    scope: str
    harness: bool
    paths: tuple[str, ...]
    code: int | None = None


@dataclasses.dataclass
class Snapshot:
    """Everything the card modes print, collected once so no two modes can disagree."""

    now: datetime.datetime
    workday: datetime.date
    roadmap: Roadmap
    state: dict[str, object]
    today: Today = dataclasses.field(default_factory=Today)
    queued: Today = dataclasses.field(default_factory=Today)
    hours_today: float = 0.0
    sprint_hours: float = 0.0
    hours_by_day: dict[datetime.date, float] = dataclasses.field(default_factory=dict)
    sprint_start: datetime.date | None = None
    sprint_end: datetime.date | None = None
    active_days: int = 0
    streak: int = 0
    usage: Usage = dataclasses.field(default_factory=Usage)
    sprint_commits: int = 0
    harness_commits: int = 0
    milestone: Milestone | None = None
    roadmap_present: bool = True
    board_tasks: list[SprintTask] = dataclasses.field(default_factory=list)
    board_present: bool = False


def state_path(root: pathlib.Path) -> pathlib.Path:
    """The one file this tool owns: personal tuning, never the plan."""
    return root.joinpath(*STATE_RELATIVE)


def default_state() -> dict[str, object]:
    """The schedule this repository is worked on, kept as the default rather than as prose."""
    return {
        "version": 1,
        "daily_cap": DEFAULT_DAILY_CAP,
        "crunch_hours": DEFAULT_CRUNCH_HOURS,
        "weekly_cap": DEFAULT_WEEKLY_CAP,
        "rollover_hour": DEFAULT_ROLLOVER_HOUR,
        "quiet": list(DEFAULT_QUIET),
        "goals": {},
    }


def load_state(root: pathlib.Path) -> dict[str, object]:
    """The tuning file, tolerating a missing or hand-broken one (the defaults are the answer)."""
    merged = default_state()
    path = state_path(root)
    if not path.is_file():
        return merged
    try:
        decoded = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return merged
    if not isinstance(decoded, dict):
        return merged
    merged.update({key: value for key, value in decoded.items() if key in merged})
    legacy = decoded.get("today")
    if isinstance(legacy, dict):
        merged["today"] = legacy
    return merged


def write_atomic(path: pathlib.Path, text: str) -> None:
    """Write beside the target and rename, so a concurrent reader never sees half a file.

    The temp name carries this process's pid: `--live` runs from both `devloop.ps1` and the resume
    card, and two runs sharing one `.tmp` name lose the rename to whichever process gets there first.
    """
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(f"{path.name}.{os.getpid()}.tmp")
    try:
        # ORDER: LF, not the platform default; Godot writes LF and a CRLF state file would differ.
        with temporary.open("w", encoding="utf-8", newline="\n") as handle:
            handle.write(text)
        os.replace(temporary, path)
    except OSError:
        temporary.unlink(missing_ok=True)
        raise


def save_state(root: pathlib.Path, state: dict[str, object]) -> bool:
    """Write the tuning file atomically; an unwritable path answers False rather than a traceback."""
    try:
        write_atomic(state_path(root), json.dumps(state, indent=2, ensure_ascii=False) + "\n")
    except OSError:
        return False
    return True


def today_from(raw: dict[str, object], day: datetime.date | None) -> Today:
    """One stored goal entry as a `Today`, tolerating a hand-edited field."""
    return Today(
        date=day,
        goal=str(raw.get("goal") or "").strip(),
        stretch=str(raw.get("stretch") or "").strip(),
        done=raw.get("done") is True,
    )


def load_goal(state: dict[str, object], day: datetime.date) -> Today:
    """The goal for one workday, from the date-keyed map or the single-slot file it replaced.

    The legacy `today` entry is read only when its own date matches `day`, so an old file keeps
    working and a goal dated tomorrow can never answer for today.
    """
    goals = state.get("goals")
    raw = goals.get(day.isoformat()) if isinstance(goals, dict) else None
    if isinstance(raw, dict):
        return today_from(raw, day)
    legacy = state.get("today")
    if isinstance(legacy, dict) and parse_date(str(legacy.get("date") or "")) == day:
        return today_from(legacy, day)
    return Today()


def set_goal(root: pathlib.Path, state: dict[str, object], goal: Today, workday: datetime.date) -> bool:
    """Persist one workday's goal, mirroring the current one into the legacy slot for old readers.

    Keys older than the streak window are pruned, so the file stays a working ledger rather than an
    archive nobody reads. The legacy `today` entry is only written for the current workday: that is
    what keeps `--set-day --tomorrow` from displacing the goal the day just won.
    """
    if goal.date is None:
        return False
    goals = state.get("goals")
    if not isinstance(goals, dict):
        goals = {}
        state["goals"] = goals
    entry = {"goal": goal.goal, "stretch": goal.stretch, "done": goal.done}
    goals[goal.date.isoformat()] = entry
    horizon = (workday - datetime.timedelta(days=HISTORY_DAYS)).isoformat()
    for key in [key for key in goals if key < horizon]:
        goals.pop(key, None)
    if goal.date == workday:
        state["today"] = {"date": workday.isoformat(), **entry}
    return save_state(root, state)


def cache_path(root: pathlib.Path) -> pathlib.Path:
    """The session read's own cache: human-turn timestamps per file, so `--live` stays cheap."""
    return root.joinpath(*CACHE_RELATIVE)


def load_cache(root: pathlib.Path) -> dict[str, object]:
    """The cache as `{path: {mtime_ns, size, turns}}`; a missing or older one reads as empty."""
    try:
        decoded = json.loads(cache_path(root).read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    if not isinstance(decoded, dict) or decoded.get("version") != CACHE_VERSION:
        return {}
    files = decoded.get("files")
    return files if isinstance(files, dict) else {}


def save_cache(root: pathlib.Path, files: dict[str, object]) -> None:
    """Write the cache atomically and never fail the read that produced it.

    `--live` is an advisory card printed inside another tool's loop, so a cache the reader cannot
    write (a read-only checkout, another run holding the file on Windows) costs a re-parse, not a
    crashed command. A cache holding no turn is not written unless one already exists on disk: a
    scratch checkout that has no `reports/` folder is not made to grow one by a read-only question,
    while a checkout with turns caches its empty answers too, so the files naming another checkout
    cost one read rather than one per run.
    """
    path = cache_path(root)
    if not path.is_file() and not any(
        isinstance(entry, dict) and entry.get("turns") for entry in files.values()
    ):
        return
    payload = {"version": CACHE_VERSION, "files": files}
    try:
        write_atomic(path, json.dumps(payload, indent=0, ensure_ascii=False) + "\n")
    except OSError:
        return


def number(state: dict[str, object], key: str, fallback: float) -> float:
    """One numeric setting, or its default; a hand-typed string is not a number."""
    value = state.get(key)
    if isinstance(value, (int, float)) and not isinstance(value, bool):
        return float(value)
    return fallback


def whole(state: dict[str, object], key: str, fallback: int) -> int:
    """One hour setting, clamped to a real hour of the day, or its default."""
    value = number(state, key, float(fallback))
    return min(23, max(0, int(value)))


def parse_clock(text: str) -> tuple[int, int] | None:
    """`HH:MM` as `(hour, minute)`, or None when the caller typed something else."""
    match = CLOCK.match(text.strip())
    if not match:
        return None
    return int(match.group(1)), int(match.group(2))


def quiet_bounds(state: dict[str, object]) -> tuple[tuple[int, int], tuple[int, int]]:
    """The quiet window as two `(hour, minute)` pairs, defaulting rather than failing on junk."""
    raw = state.get("quiet")
    if isinstance(raw, list) and len(raw) == 2 and all(isinstance(part, str) for part in raw):
        start, end = parse_clock(str(raw[0])), parse_clock(str(raw[1]))
        if start and end:
            return start, end
    return parse_clock(DEFAULT_QUIET[0]) or (23, 0), parse_clock(DEFAULT_QUIET[1]) or (7, 30)


def clock_text(pair: tuple[int, int]) -> str:
    """One `(hour, minute)` pair back as `HH:MM` for the card."""
    return f"{pair[0]:02d}:{pair[1]:02d}"


def minutes_of(moment: datetime.datetime) -> int:
    """Minutes since midnight, the unit both windows compare in."""
    return moment.hour * 60 + moment.minute


def in_window(moment: int, start: int, end: int) -> bool:
    """Whether `moment` (minutes of the day) is inside `start..end`, wrapping past midnight."""
    return start <= moment or moment < end if start > end else start <= moment < end


def now_local() -> datetime.datetime:
    """This machine's wall clock, aware, which is the clock the supervisor reads."""
    return datetime.datetime.now().astimezone()


def workday_of(moment: datetime.datetime, rollover_hour: int) -> datetime.date:
    """The workday a moment belongs to, with the boundary at `rollover_hour` rather than 00:00."""
    return (moment - datetime.timedelta(hours=rollover_hour)).date()


def roadmap_path(root: pathlib.Path) -> pathlib.Path:
    return root / ROADMAP_NAME


def parse_date(text: str) -> datetime.date | None:
    """The first `YYYY-MM-DD` in a line, or None: a flexible wording keeps one date it can read."""
    match = DATE_IN_TEXT.search(text)
    if not match:
        return None
    try:
        return datetime.date(int(match.group(1)), int(match.group(2)), int(match.group(3)))
    except ValueError:
        return None


def parse_roadmap(path: pathlib.Path) -> Roadmap:
    """`ROADMAP.md` as the plan, read by section so a human edit cannot break another section.

    The grammar is deliberately the smallest one that carries the plan: `##` names a section, `###`
    opens a milestone, and a `- key: value` bullet inside a section is a field. A key the tool does
    not know is ignored rather than refused, because a roadmap is prose the human owns - but a bet
    bullet the grammar cannot read is kept so `roadmap_problems` can name it, because a bet silently
    dropped is a budget nobody spends and a milestone dated against it.
    """
    roadmap = Roadmap()
    if not path.is_file():
        return roadmap
    try:
        text = path.read_text(encoding="utf-8")
    except OSError:
        return roadmap
    section = ""
    current: Milestone | None = None
    for raw in text.splitlines():
        heading = SECTION.match(raw)
        if heading:
            section = heading.group(1).strip().lower()
            roadmap.legacy_today = roadmap.legacy_today or section.startswith("today")
            current = None
            continue
        entry = ENTRY.match(raw)
        if entry and section.startswith("milestone"):
            current = Milestone(entry.group(1).strip(), None, "", "", "planned")
            roadmap.milestones.append(current)
            continue
        if section.startswith("bet"):
            bet = BET.match(raw)
            if bet:
                scopes = tuple(part.strip().lower() for part in bet.group(3).split(",") if part.strip())
                roadmap.bets.append(Bet(bet.group(4).strip(), float(bet.group(2)), bool(bet.group(1)), scopes))
            elif raw.lstrip().startswith("-"):
                roadmap.bad_bets.append(raw.strip())
            continue
        pair = KEY_VALUE.match(raw)
        if not pair:
            continue
        key = pair.group(1).strip().lower()
        value = pair.group(2).strip()
        if section.startswith("milestone") and current is not None:
            if key == "target":
                current.target = parse_date(value)
            elif key == "exit":
                current.exit_criterion = value
            elif key == "cooldown":
                current.cooldown = value
            elif key == "status":
                current.status = value.lower()
        elif section.startswith("sprint"):
            if key == "name":
                roadmap.sprint_name = value
            elif key == "start":
                roadmap.sprint_start = parse_date(value)
            elif key == "length":
                digits = FIRST_DIGITS.search(value)
                roadmap.sprint_days = int(digits.group(1)) if digits else 0
    return roadmap




def board_path(root: pathlib.Path) -> pathlib.Path:
    """The Godot board: the supervisor's tasks, separate from the committed milestone plan."""
    return root / BOARD_NAME


def parse_board_tasks(path: pathlib.Path) -> list[SprintTask]:
    """Every board task as a `SprintTask`; a missing or hand-broken board reads as no tasks.

    The `#code` allocation and the closing-column rule come from `Tools/kanban_board.py`, the
    writer the plugin shares the file with. A copy here derived a missing code by position, so
    `list` printed a handle that `update` then refused for the same bytes.

    The board is the one plan a human edits in a GUI, so this reader stays forgiving: an unknown
    field is ignored, an absent `code` gets the stored `next_code` (the writer persists it), and
    only an explicit `is_done` or a column whose title is a closing word marks a task done -
    because this checkout renames columns (`Heavy tasks` became `Backend`), so a hard-coded
    `Done` string would silently stop counting the sprint.
    """
    try:
        decoded = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return []
    if not isinstance(decoded, dict):
        return []
    stages = decoded.get("stages")
    tasks = decoded.get("tasks")
    if not isinstance(stages, list) or not isinstance(tasks, list):
        return []
    board = {"stages": stages, "tasks": tasks, "next_code": decoded.get("next_code")}
    by_stage = kanban_board.stage_of_task(board)
    code_map, _ = kanban_board.allocate_codes(board)
    assigned = {id(task): code for code, task in code_map.items()}

    found: list[SprintTask] = []
    for task in tasks:
        if not isinstance(task, dict):
            continue
        code = assigned.get(id(task))
        if code is None:
            continue
        stage = by_stage.get(str(task.get("uuid", "")))
        step_list = kanban_board.steps_of(task)
        media_list = kanban_board.attachments_of(task)
        scopes = task.get("scopes")
        scope_list = tuple(
            str(scope).strip().lower() for scope in scopes if str(scope).strip()
        ) if isinstance(scopes, list) else ()
        try:
            appetite = float(task.get("appetite_hours", 0.0) or 0.0)
        except (TypeError, ValueError):
            appetite = 0.0
        created_raw = task.get("created_at")
        created: datetime.datetime | None = None
        if isinstance(created_raw, str) and created_raw.strip():
            try:
                created = datetime.datetime.fromisoformat(created_raw.strip()).astimezone()
            except ValueError:
                created = None
        found.append(SprintTask(
            code=code,
            title=str(task.get("title", "")),
            stage=str(stage.get("title", "?")) if isinstance(stage, dict) else "?",
            done=isinstance(stage, dict) and kanban_board.is_done_stage(stage),
            sprint=task.get("in_sprint") is True,
            appetite=max(0.0, appetite),
            scopes=scope_list,
            steps_done=sum(1 for step in step_list if step.get("done") is True),
            steps_total=len(step_list),
            attachments=len(media_list),
            created=created,
        ))
    return found


def commit_task_code(subject: str) -> int | None:
    """The first `#21` a commit subject names, or None when it names no task."""
    codes = task_codes(subject)
    return codes[0] if codes else None


def task_codes(subject: str) -> tuple[int, ...]:
    """Every `#<n>` a subject names, in order: a PR number (`#202`) must not shadow a task."""
    return tuple(int(match.group(1)) for match in TASK_CODE.finditer(subject))

def roadmap_problems(roadmap: Roadmap, board_sprint_tasks: int = 0) -> list[str]:
    """What `--check` refuses: a plan with no milestone, a bet with no appetite, no sprint start.

    Each is a gap that would otherwise be discovered on the day it costs something - a sprint with
    no start reads as the last seven days, which is a silently different number, a bet without an
    appetite has no ceiling to hammer scope against, and a bet bullet the parser could not read is a
    budget missing from the ledger (the one silent drop the plan may not make). Two bets sharing a
    scope are a problem too, because attribution awards the whole hour to the first match.
    """
    problems: list[str] = []
    if not roadmap.milestones:
        problems.append("no milestone: `## Milestones` needs at least one `### <title>` entry")
    seen: set[str] = set()
    for index, milestone in enumerate(roadmap.milestones, start=1):
        name = milestone.title.strip().lower()
        if name in seen:
            problems.append(f"milestone {index} `{milestone.title}`: named twice")
        seen.add(name)
        if milestone.target is None:
            problems.append(f"milestone {index} `{milestone.title}`: no `- target: YYYY-MM-DD` line")
        if not milestone.exit_criterion:
            problems.append(f"milestone {index} `{milestone.title}`: no `- exit:` criterion a player sees")
    if roadmap.sprint_name and roadmap.sprint_start is None:
        problems.append("`## Sprint` names a sprint with no `- start: YYYY-MM-DD` line")
    if roadmap.sprint_name and not roadmap.bets and board_sprint_tasks == 0:
        problems.append(
            "`## Sprint` names a sprint with no plan: mark tasks `in_sprint` on the board "
            "(kanban_tasks_data.kanban), or keep a `## Bets` entry in this file"
        )
    if roadmap.sprint_name and roadmap.sprint_days < 1:
        problems.append("`## Sprint` `- length:` wants a positive number of days")
    billed: dict[str, str] = {}
    for bet in roadmap.bets:
        if not bet.scopes:
            problems.append(f"bet `{bet.title}`: no scope before the colon (e.g. `hud, cards`)")
        if bet.appetite <= 0:
            problems.append(f"bet `{bet.title}`: appetite must be more than 0h")
        for scope in bet.scopes:
            if scope in billed and billed[scope] != bet.title:
                problems.append(
                    f"bet `{bet.title}`: scope `{scope}` is already billed to `{billed[scope]}`"
                )
            billed.setdefault(scope, bet.title)
    for raw in roadmap.bad_bets:
        problems.append(
            f"bet bullet `{raw}`: wants `- [<hours>h] <scope, ...>: <title>` - the appetite is what "
            "the sprint spends against"
        )
    if roadmap.legacy_today:
        problems.append(
            "`## Today` is not plan: it belongs in reports/sprint_state.json now - run `--set-day` "
            "and delete the section"
        )
    return problems


def human_message(content: object) -> bool:
    """Whether one `user` row carries a supervisor turn rather than tool output or the preamble.

    Three shapes arrive: plain text, a list of content blocks, and a dict. A block list holding any
    `tool_result` is machine output however the role is labelled - that is the 97% a naive
    `role == user` count mistakes for the supervisor. A text block opening with a harness tag is the
    same mistake, including the client's own "turn ended unexpectedly" resume note, but the blocks
    are judged one at a time: a turn the harness prefixed with `<hook_context>` (an answered question
    is written that way) is still a turn, and joining the blocks first read it as the tag that led.
    """
    if isinstance(content, str):
        stripped = content.strip()
        return stripped != "" and not stripped.lower().startswith(MACHINE_PREFIXES)
    if isinstance(content, dict):
        return human_message(list(content.values()))
    if isinstance(content, list):
        if any(isinstance(block, dict) and block.get("type") == "tool_result" for block in content):
            return False
        texts = [
            str(block.get("text", ""))
            for block in content
            if isinstance(block, dict) and block.get("type") == "text"
        ]
        return any(
            text.strip() and not text.strip().lower().startswith(MACHINE_PREFIXES) for text in texts
        )
    return False


def session_turns(
    path: pathlib.Path, tokens: list[str], checkout: pathlib.Path | None = None
) -> list[int] | None:
    """Every human turn's epoch-ms stamp in one session file, or None when the file is unusable.

    Ownership is settled by the `<id>.json` the client writes beside the conversation when it exists:
    an exact workspace compare, where the raw-text substring test read a Windows path as `C:\\...`
    against the `C:\\\\...` the JSON actually holds and cached a morning of real turns as "none". A
    file with no such metadata (a fixture, an older store) keeps the text test, whose tokens carry
    the escaped spelling now. A file that names another checkout answers `[]` rather than None: the
    parse succeeded, and "none of my turns are in here" is a fact worth caching.

    `checkout` is what makes the compare exact; `tokens` alone cannot be normalized back into it, since
    the list also carries the `%20` and escaped spellings a raw-text reader needs. Left out, the text
    test runs - which with no tokens claims nothing, rather than claiming every session it can parse.
    """
    owned = transcript_search.session_belongs_to(path, checkout)
    if owned is False:
        return []
    try:
        if path.stat().st_size > transcript_search.MAX_TRANSCRIPT_BYTES:
            return None
        text = path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return None
    if owned is None and not transcript_search.names_checkout(text, tokens):
        return []
    try:
        payload = json.loads(text)
    except json.JSONDecodeError:
        return None
    rows = payload.get("messages") if isinstance(payload, dict) else payload
    if not isinstance(rows, list):
        return None
    found: list[int] = []
    for row in rows:
        if not isinstance(row, dict) or row.get("role") != "user":
            continue
        stamp = row.get("ts")
        if not isinstance(stamp, (int, float)) or isinstance(stamp, bool):
            continue
        if human_message(row.get("content")):
            found.append(int(stamp))
    return found


def human_times(root: pathlib.Path, since: datetime.datetime) -> list[datetime.datetime]:
    """Every supervisor turn written since `since`, pooled across sessions and forked copies.

    The location comes from `transcript_search.session_roots()` rather than a second guess at the
    client's storage, and a file is claimed only when its `<id>.json` - or, for a store that predates
    one, its text - names this checkout, the same rule that keeps a scratch clone from being answered
    with another task's conversation. Each claimed file is kept in `reports/sprint_cache.json` keyed by
    `mtime_ns` and size - a file naming another checkout cached as holding no turn, so it costs one
    read rather than one per run - so a re-run costs a `stat()` per file instead of re-parsing
    megabytes, and no fixed cap has to drop the days a long sprint keeps adding. A row older than
    `since` is dropped even inside a file that was resumed later, so a pre-sprint evening cannot pad
    the sprint.
    """
    tokens = transcript_search.checkout_tokens(root)
    cutoff = since.timestamp()
    candidates: list[pathlib.Path] = []
    for store in transcript_search.session_roots():
        if not store.is_dir():
            continue
        try:
            found = list(store.glob(f"*/{transcript_search.SESSION_MESSAGES_GLOB}"))
        except OSError:
            continue
        for path in found:
            try:
                if path.stat().st_mtime >= cutoff:
                    candidates.append(path)
            except OSError:
                continue
    previous = load_cache(root)
    cache: dict[str, object] = {}
    times: list[datetime.datetime] = []
    for path in candidates:
        try:
            info = path.stat()
        except OSError:
            continue
        key = path.as_posix()
        entry = previous.get(key)
        stamps: list[int] | None = None
        if isinstance(entry, dict) and entry.get("mtime_ns") == info.st_mtime_ns \
                and entry.get("size") == info.st_size:
            kept = entry.get("turns")
            if isinstance(kept, list) and all(
                isinstance(value, int) and not isinstance(value, bool) for value in kept
            ):
                stamps = [int(value) for value in kept]
        if stamps is None:
            stamps = session_turns(path, tokens, root)
            if stamps is None:
                continue
            cache[key] = {"mtime_ns": info.st_mtime_ns, "size": info.st_size, "turns": stamps}
        else:
            cache[key] = entry
        for stamp in stamps:
            if stamp / 1000.0 < cutoff:
                continue
            moment = datetime.datetime.fromtimestamp(stamp / 1000.0, tz=datetime.timezone.utc)
            times.append(moment.astimezone())
    save_cache(root, cache)
    return times


def commit_scope(subject: str) -> str:
    """The conventional-commit scope, lowercased: `feat(hud): x` is `hud`, a bare `fix:` is ''."""
    head = subject.split(":", 1)[0]
    if "(" not in head or ")" not in head:
        return ""
    return head.split("(", 1)[1].split(")", 1)[0].strip().lower()


def harness_commit(paths: tuple[str, ...], scope: str) -> bool:
    """Whether a commit is harness work: its scope names the harness, or every path is harness.

    The scope decides because a tool commit that also carries its own `GDTest/` case or a server
    fixture is still tooling - measured on this repository's own `fix(tools)` animation-recorder
    and `fix(ci)` commits, which the all-paths rule counted as game work and hid the drift.
    """
    if scope in HARNESS_SCOPES:
        return True
    touched = tuple(path for path in paths if path)
    if not touched:
        return False
    return all(path in HARNESS_ROOT_FILES or path.startswith(HARNESS_PREFIXES) for path in touched)


def git_commits(root: pathlib.Path, since: datetime.datetime) -> list[Commit]:
    """Landed non-merge commits authored since `since`, with their scope and touched paths.

    `--no-merges`, `--branches` and the *author* date are all load-bearing: a merged pull request
    adds a merge commit for work authored days earlier, so counting merges and committer dates turned
    a rebase day into a thirty-commit crunch and the days the work happened into idle ones (measured
    on this repository's own history); a commit parked on a side branch is still work, and without
    `--branches` it vanished when the checkout moved off that branch (`--all` would instead add the
    client's own checkpoint refs - 75 `index on` commits on this repository); `HEAD` is named
    explicitly because a Kanban worktree checks out detached, and `--branches` alone skips the commit
    written there. The subject keeps the
    scope for bet attribution, and `--name-only` keeps the paths the harness split reads. `--since`
    matches the committer date, so it only opens a generous window: the author date decides here, and
    a rebased commit authored before the window is dropped instead of inflating the streak past the
    history it can see.
    """
    if not root.joinpath(".git").exists():
        return []
    prefilter = since - datetime.timedelta(days=SINCE_SLACK_DAYS)
    arguments = [
        "git", "-C", str(root), "log", "HEAD", "--branches", "--no-merges", "--name-only",
        f"--since={prefilter.isoformat()}", "--format=@@%aI|%s",
    ]
    try:
        completed = subprocess.run(
            arguments, capture_output=True, text=True, encoding="utf-8", errors="replace", check=False
        )
    except OSError:
        return []
    if completed.returncode != 0:
        return []
    commits: list[Commit] = []
    at: datetime.datetime | None = None
    subject = ""
    paths: list[str] = []

    def flush() -> None:
        if at is None or at < since:
            return
        scope = commit_scope(subject)
        frozen = tuple(path.replace("\\", "/") for path in paths if path)
        commits.append(
            Commit(at, subject, scope, harness_commit(frozen, scope), frozen, commit_task_code(subject))
        )

    for raw in completed.stdout.splitlines():
        if raw.startswith("@@"):
            flush()
            stamp, _, rest = raw[2:].partition("|")
            subject = rest
            paths = []
            try:
                at = datetime.datetime.fromisoformat(stamp.strip()).astimezone()
            except ValueError:
                at = None
        elif raw.strip() and at is not None:
            paths.append(raw.strip())
    flush()
    return commits


def merge_clusters(times: list[datetime.datetime]) -> list[tuple[datetime.datetime, datetime.datetime]]:
    """Pooled events as working blocks: duplicates collapse, a long gap splits, each block pads.

    The pad is why a block reports the approach and the review around its commits instead of the
    seconds between the first and last one, and the duplicate window is why a session the client
    forked is one evening of supervision rather than two.
    """
    accepted: list[datetime.datetime] = []
    for moment in sorted(times):
        if accepted and (moment - accepted[-1]).total_seconds() <= DUPLICATE_SECONDS:
            continue
        accepted.append(moment)
    if not accepted:
        return []
    gap = datetime.timedelta(minutes=SESSION_GAP_MINUTES)
    pad = datetime.timedelta(minutes=BLOCK_LEAD_IN_MINUTES)
    blocks: list[tuple[datetime.datetime, datetime.datetime]] = []
    start = accepted[0]
    previous = accepted[0]
    for moment in accepted[1:]:
        if moment - previous > gap:
            blocks.append((start, previous + pad))
            start = moment
        previous = moment
    blocks.append((start, previous + pad))
    return blocks


def bet_for(commit: Commit, bets: list[Bet]) -> Bet | None:
    """The bet a commit belongs to, by its conventional-commit scope, or None for the general sum."""
    for bet in bets:
        if commit.scope and commit.scope in bet.scopes:
            return bet
    return None


def attribute(
    blocks: list[tuple[datetime.datetime, datetime.datetime]], commits: list[Commit],
    bets: list[Bet], tasks: list[SprintTask] | tuple[()] = (),
) -> Usage:
    """Spread each block's measured hours across the commits inside it, then across bets and kinds.

    A block with one commit spends its whole hour there; a block with three spends a third apiece,
    which is the honest reading of a session that touched three things - a finer split would need a
    per-step timer the client does not write. A block with no commit is supervision without a
    landing (reading, review, a design decision), reported as `unattributed` rather than quietly
    pushed into the nearest bet.

    A board task is billed two ways, in order: the `#code` a commit subject names (one task, no
    ambiguity), then the task's conventional-commit scopes - but only for commits authored after
    the task existed, because a scope is a namespace the whole sprint shares and billing the
    sprint's earlier `chore(kanban)` commits to a task created yesterday is a number that never
    happened (measured on this board: 4.0 h credited to a one-minute-old task). Two sprint tasks
    sharing a scope split evenly; the ambiguity a board allows and the roadmap's `--check` refused.
    """
    usage = Usage(commits=len(commits), harness_commits=sum(1 for commit in commits if commit.harness))
    sprint_tasks = [task for task in tasks if task.sprint]
    by_code = {task.code: task for task in sprint_tasks}
    for start, end in blocks:
        hours = (end - start).total_seconds() / 3600.0
        # ORDER: half-open, so a commit exactly on a rollover cut lands in one block, not both.
        inside = [commit for commit in commits if start <= commit.at < end]
        if not inside:
            usage.unattributed += hours
            continue
        share = hours / len(inside)
        for commit in inside:
            bet = bet_for(commit, bets)
            if bet is not None:
                usage.bets[bet.title] = usage.bets.get(bet.title, 0.0) + share
            billed = None
            for candidate in task_codes(commit.subject):
                if candidate in by_code:
                    billed = by_code[candidate]
                    break
            if billed is not None:
                usage.tasks[billed.code] = usage.tasks.get(billed.code, 0.0) + share
            elif commit.scope:
                shared = [
                    task for task in sprint_tasks
                    if commit.scope in task.scopes
                    and task.created is not None and commit.at >= task.created
                ]
                for task in shared:
                    usage.tasks[task.code] = usage.tasks.get(task.code, 0.0) + share / len(shared)
            if commit.harness:
                usage.harness += share
            else:
                usage.product += share
    return usage


def rollover_boundary(moment: datetime.datetime, rollover_hour: int) -> datetime.datetime:
    """The next `rollover_hour:00` strictly after `moment`, in the moment's own timezone."""
    boundary = datetime.datetime.combine(
        moment.date(), datetime.time(rollover_hour), tzinfo=moment.tzinfo
    )
    while boundary <= moment:
        boundary += datetime.timedelta(days=1)
    return boundary


def split_at_rollover(
    blocks: list[tuple[datetime.datetime, datetime.datetime]], rollover_hour: int
) -> list[tuple[datetime.datetime, datetime.datetime]]:
    """Cut each block at the workday boundary, so an hour after 04:00 is never billed before it.

    A session that runs 03:00-08:00 is work on two workdays, and assigning the whole block to its
    start day both drops the hours a sprint should credit and hides every commit that landed after
    the boundary - measured on this repository's own 03:02-07:56 block, which carried a socket
    commit and was billed entirely to the evening before the sprint began.
    """
    split: list[tuple[datetime.datetime, datetime.datetime]] = []
    for start, end in blocks:
        cursor = start
        while True:
            boundary = rollover_boundary(cursor, rollover_hour)
            if boundary >= end:
                split.append((cursor, end))
                break
            split.append((cursor, boundary))
            cursor = boundary
    return split


def hours_by_day(
    blocks: list[tuple[datetime.datetime, datetime.datetime]], rollover_hour: int
) -> dict[datetime.date, float]:
    """Measured hours per workday over blocks already cut at the boundary, keyed by their start."""
    found: dict[datetime.date, float] = {}
    for start, end in blocks:
        day = workday_of(start, rollover_hour)
        found[day] = found.get(day, 0.0) + (end - start).total_seconds() / 3600.0
    return found


def active_days(
    commits: list[Commit], hours: dict[datetime.date, float], rollover_hour: int
) -> set[datetime.date]:
    """Every workday evidence shows work: a landed commit, or a block long enough to be a day."""
    days = {workday_of(commit.at, rollover_hour) for commit in commits}
    days.update(day for day, spent in hours.items() if spent >= WORKDAY_FLOOR_HOURS)
    return days


def streak_of(days: set[datetime.date], today: datetime.date) -> int:
    """Workdays run back to back from today (or yesterday, before today's first commit)."""
    day = today if today in days else today - datetime.timedelta(days=1)
    count = 0
    while day in days:
        count += 1
        day -= datetime.timedelta(days=1)
    return count


def current_milestone(roadmap: Roadmap) -> Milestone | None:
    """The milestone the sprint is being spent on: the active one, else the first still open."""
    for milestone in roadmap.milestones:
        if milestone.status == "active":
            return milestone
    for milestone in roadmap.milestones:
        if milestone.status not in ("done", "cut", "cooldown"):
            return milestone
    return None


def local_midnight(day: datetime.date) -> datetime.datetime:
    """Local midnight of a date, aware, which is what `--since` and the mtime cutoff compare to."""
    return datetime.datetime.combine(day, datetime.time(0)).astimezone()


def workday_start(day: datetime.date, rollover_hour: int) -> datetime.datetime:
    """The first moment of a workday, so a read window and the day keys it produces agree.

    A turn read from local midnight would put `00:00..03:59` of the sprint's first date into the
    evening before it, a workday no commit read reaches and no sprint day owns.
    """
    return datetime.datetime.combine(day, datetime.time(rollover_hour)).astimezone()


def snapshot_of(root: pathlib.Path, state: dict[str, object], now: datetime.datetime) -> Snapshot:
    """Collect the evidence once: the plan, the commits, the supervisor turns, and the blocks over.

    The two reads have different windows on purpose. Commits reach back to the sprint start or
    `HISTORY_DAYS`, whichever is older, so a sprint longer than the streak still counts its own days
    instead of billing hours to commits it never loaded; supervisor turns are claimed by `mtime` from
    the first workday of the sprint (or of today, outside it), because a session file untouched since
    then cannot hold sprint activity and parsing one costs megabytes; the window starts at the
    rollover hour, so `00:00..03:59` of that date stays with the evening before it. Today is always
    claimed even when it sits outside the sprint window (a cooldown day, or a sprint planned for next
    week): the hours are real, and the cap that asks the supervisor to stop is about them, not about
    the plan. What the plan spends - the bets, the split, the appetite - stays scoped to the sprint,
    so a day after it cannot inflate a bet.
    """
    rollover = whole(state, "rollover_hour", DEFAULT_ROLLOVER_HOUR)
    plan_path = roadmap_path(root)
    roadmap = parse_roadmap(plan_path)
    workday = workday_of(now, rollover)
    span = roadmap.span
    start = roadmap.sprint_start or workday - datetime.timedelta(days=span - 1)
    end = start + datetime.timedelta(days=span - 1)
    fetch_from = min(start, workday - datetime.timedelta(days=HISTORY_DAYS))
    commits = git_commits(root, local_midnight(fetch_from))
    streak_commits = [
        commit for commit in commits
        if workday_of(commit.at, rollover) >= workday - datetime.timedelta(days=HISTORY_DAYS - 1)
    ]
    sprint_commits = [
        commit for commit in commits if start <= workday_of(commit.at, rollover) <= end
    ]
    outside = [] if start <= workday <= end else [
        commit for commit in commits if workday_of(commit.at, rollover) == workday
    ]
    events = [commit.at for commit in sprint_commits + outside]
    events += human_times(root, workday_start(min(start, workday), rollover))
    blocks = split_at_rollover(merge_clusters(events), rollover)
    hours = hours_by_day(blocks, rollover)
    sprint_blocks = [
        (begin, finish) for begin, finish in blocks
        if start <= workday_of(begin, rollover) <= end
    ]
    # WHY: a watched-only day is not distinguishable from a day off, so only a landing holds the streak.
    streak_days = {workday_of(commit.at, rollover) for commit in streak_commits}
    sprint_worked = active_days(sprint_commits, hours, rollover)
    sprint_days = [start + datetime.timedelta(days=offset) for offset in range(span)]
    board_file = board_path(root)
    board_tasks = [task for task in parse_board_tasks(board_file) if task.sprint]
    return Snapshot(
        now=now,
        workday=workday,
        roadmap=roadmap,
        state=state,
        today=load_goal(state, workday),
        queued=load_goal(state, workday + datetime.timedelta(days=1)),
        hours_today=hours.get(workday, 0.0),
        sprint_hours=sum(hours.get(day, 0.0) for day in sprint_days),
        hours_by_day=hours,
        sprint_start=start,
        sprint_end=end,
        active_days=sum(1 for day in sprint_days if day in sprint_worked),
        streak=streak_of(streak_days, workday),
        usage=attribute(sprint_blocks, sprint_commits, roadmap.bets, board_tasks),
        sprint_commits=len(sprint_commits),
        harness_commits=sum(1 for commit in sprint_commits if commit.harness),
        milestone=current_milestone(roadmap),
        roadmap_present=plan_path.is_file(),
        board_tasks=board_tasks,
        board_present=board_file.is_file(),
    )


def pace_lines(snapshot: Snapshot) -> list[str]:
    """The plan-shaped findings: appetite, milestone, drift, rest. What `--retro` reports as watch.

    Kept apart from the clock findings because they answer a different question - "is the plan still
    on its feet" rather than "is this evening over yet" - and a retro that mixed the two would read
    a bedtime as a schedule risk.
    """
    lines: list[str] = []
    for bet in snapshot.roadmap.bets:
        spent = snapshot.usage.bets.get(bet.title, 0.0)
        # PRINT: verdict and number must round alike, or a card reads "10.0h / 10.0h - hammer scope".
        if bet.nice or round(spent, 1) <= round(bet.appetite, 1):
            continue
        lines.append(
            f"appetite: {bet.title} {spent:.1f}h / {bet.appetite:.1f}h - hammer scope: ship the "
            "must-haves, cut the ~ lines, or re-shape the bet."
        )
    milestone = snapshot.milestone
    for task in snapshot.board_tasks:
        spent = snapshot.usage.tasks.get(task.code, 0.0)
        if task.appetite > 0 and round(spent, 1) > round(task.appetite, 1):
            lines.append(
                f"task: #{task.code} `{task.title}` {spent:.1f}h / {task.appetite:.1f}h - over its "
                "appetite: shrink the scope, or move the rest to a later sprint."
            )
    if milestone is not None and milestone.target is not None:
        left = (milestone.target - snapshot.workday).days
        if left < 0:
            lines.append(
                f"milestone: `{milestone.title}` target {milestone.target.isoformat()} is {-left}d "
                "overdue - re-shape the bets rather than extend the nights."
            )
        elif left <= MILESTONE_WARN_DAYS:
            lines.append(
                f"milestone: `{milestone.title}` target {milestone.target.isoformat()} ({left}d) - "
                f"exit: {milestone.exit_criterion}"
            )
    if snapshot.usage.commits >= DRIFT_MIN_COMMITS and snapshot.usage.harness_share >= DRIFT_HARNESS_SHARE:
        lines.append(
            f"drift: harness {snapshot.usage.harness_share:.0%} of {snapshot.usage.commits} commit(s) "
            "this sprint - the milestone wants game work; park the tooling."
        )
    if snapshot.streak >= REST_STREAK_LIMIT:
        # The history window bounds what the streak can see, so past it the count is a floor.
        shown = f"{HISTORY_DAYS}+" if snapshot.streak >= HISTORY_DAYS else str(snapshot.streak)
        lines.append(
            f"rest: {shown} workday(s) straight - take the next one off; a rest day is part of the "
            "sprint, not a debt to repay."
        )
    return lines


def verdicts(snapshot: Snapshot) -> list[str]:
    """Every finding a turn can act on, most urgent first: clock, then plan, then today's goal."""
    state = snapshot.state
    moment = minutes_of(snapshot.now)
    quiet_start, quiet_end = quiet_bounds(state)
    daily_cap = number(state, "daily_cap", DEFAULT_DAILY_CAP)
    crunch_hours = number(state, "crunch_hours", DEFAULT_CRUNCH_HOURS)
    weekly_cap = number(state, "weekly_cap", DEFAULT_WEEKLY_CAP)
    in_sprint = (
        snapshot.sprint_start is not None and snapshot.sprint_end is not None
        and snapshot.sprint_start <= snapshot.workday <= snapshot.sprint_end
    )
    lines: list[str] = []
    if in_window(moment, quiet_start[0] * 60 + quiet_start[1], quiet_end[0] * 60 + quiet_end[1]):
        lines.append(
            f"quiet: {clock_text(quiet_start)}-{clock_text(quiet_end)} - wrap up: /checkpoint, set "
            "tomorrow's goal, then rest."
        )
    if snapshot.hours_today >= crunch_hours:
        lines.append(
            f"crunch: {snapshot.hours_today:.1f}h today, past the {crunch_hours:.1f}h ceiling - finish "
            "the current step, then /checkpoint and rest."
        )
    elif snapshot.hours_today >= daily_cap:
        lines.append(
            f"cap: {snapshot.hours_today:.1f}h today at the {daily_cap:.1f}h target - wrap up rather "
            "than start another bet."
        )
    if in_window(moment, BRAIN_DUMP_START[0] * 60 + BRAIN_DUMP_START[1],
                 BRAIN_DUMP_END[0] * 60 + BRAIN_DUMP_END[1]) and not snapshot.queued.goal:
        # WHY: an action already taken, re-asked, is the fatigue this guard exists to avoid.
        lines.append(
            "brain-dump: write tomorrow's goal (--set-day --tomorrow \"<the one outcome>\") and the "
            "handoff (/checkpoint) before lights out."
        )
    if in_sprint and snapshot.sprint_hours >= weekly_cap:
        lines.append(
            f"sprint: {snapshot.sprint_hours:.1f}h at the {weekly_cap:.1f}h ceiling - the next step is "
            "rest, not another commit."
        )
    # WHY: a closed sprint's ceiling, appetite and drift are history, not tonight's advice.
    lines.extend(
        line for line in pace_lines(snapshot)
        if in_sprint or not line.startswith(("appetite:", "drift:"))
    )
    # WHY: a missing plan is static, so repeating it every turn is the fatigue this guard avoids.
    if snapshot.roadmap_present and not snapshot.today.goal:
        lines.append(
            f"goal: no expected goal for {snapshot.workday.isoformat()} - --set-day \"<the one outcome>\""
        )
    return lines


def labelled(label: str, text: str) -> str:
    """One card line: a short label column and the fact, so the card scans as a table."""
    return f"{label:<{LABEL_WIDTH}}{text}"


def split_line(snapshot: Snapshot) -> str:
    """Game against harness of the committed hours; supervision with no commit is said separately."""
    usage = snapshot.usage
    if usage.committed <= 0:
        return f"game - / harness - over {usage.commits} commit(s) (no block measured yet)"
    # PRINT: the denominator is hours, not commits - drift names its own commit share beside this.
    return (
        f"game {usage.product_share:.0%} / harness {1 - usage.product_share:.0%} of "
        f"{usage.committed:.1f}h committed ({usage.commits} commit(s))"
    )


def render_live(snapshot: Snapshot) -> str:
    """The guard's whole output in the loop: nothing on a healthy day, capped when it is not."""
    found = verdicts(snapshot)
    if not found:
        return ""
    if len(found) > MAX_LIVE_LINES:
        hidden = len(found) - MAX_LIVE_LINES
        found = found[:MAX_LIVE_LINES] + [f"(+{hidden} more: python Tools/sprint_tracker.py)"]
    return "\n".join(found)


def _standing(snapshot: Snapshot) -> str:
    """Where today sits against the sprint: a day number inside it, a distance outside it."""
    start, end, workday = snapshot.sprint_start, snapshot.sprint_end, snapshot.workday
    if start is None or end is None:
        return "no window"
    before = (start - workday).days
    if before > 0:
        return f"starts in {before}d"
    after = (workday - end).days
    if after > 0:
        return f"ended {after}d ago"
    return f"day {(workday - start).days + 1}/{snapshot.roadmap.span}"


def render_dashboard(snapshot: Snapshot) -> str:
    """The whole ledger on one screen: today, the sprint, the bets, and what is overdue."""
    state = snapshot.state
    plan = snapshot.roadmap
    rollover = whole(state, "rollover_hour", DEFAULT_ROLLOVER_HOUR)
    lines = [f"sprint_tracker.py - {snapshot.now.strftime('%Y-%m-%d %H:%M')}"]
    lines.append(labelled("workday", f"{snapshot.workday.isoformat()} (rollover {rollover:02d}:00)"))
    if not snapshot.roadmap_present:
        lines.append(labelled("plan", "no ROADMAP.md - `/sprint` carries the shape to copy"))
    if snapshot.today.goal:
        won = "won" if snapshot.today.done else "open"
        lines.append(labelled("goal", f"{snapshot.today.goal}  [{won}]"))
    else:
        lines.append(labelled("goal", "none - --set-day \"<the one outcome>\""))
    if snapshot.today.stretch:
        lines.append(labelled("stretch", snapshot.today.stretch))
    if snapshot.queued.goal and snapshot.queued.date is not None:
        lines.append(labelled(
            "next", f"{snapshot.queued.goal}  (queued for {snapshot.queued.date.isoformat()})"
        ))
    lines.append(labelled(
        "hours",
        f"{snapshot.hours_today:.1f}h today (cap {number(state, 'daily_cap', DEFAULT_DAILY_CAP):.1f}, "
        f"crunch {number(state, 'crunch_hours', DEFAULT_CRUNCH_HOURS):.1f}) | "
        f"sprint {snapshot.sprint_hours:.1f}h / "
        f"{number(state, 'weekly_cap', DEFAULT_WEEKLY_CAP):.1f}h",
    ))
    streak = f"{snapshot.streak}+" if snapshot.streak >= HISTORY_DAYS else str(snapshot.streak)
    lines.append(labelled(
        "active",
        f"{snapshot.active_days} of {plan.span} sprint day(s), streak {streak} workday(s)",
    ))
    lines.append(labelled("split", split_line(snapshot)))
    if plan.sprint_name and snapshot.sprint_start is not None:
        lines.append(labelled(
            "sprint",
            f"{plan.sprint_name}  {_standing(snapshot)}  "
            f"({snapshot.sprint_start.isoformat()} -> {snapshot.sprint_end.isoformat()})",
        ))
    else:
        lines.append(labelled("sprint", f"none declared - the window is {plan.span} day(s)"))
    for bet in plan.bets:
        spent = snapshot.usage.bets.get(bet.title, 0.0)
        marker = "~" if bet.nice else "+"
        lines.append(labelled("bet", f"{marker} {bet.title} {spent:.1f}h / {bet.appetite:.1f}h"))
    if snapshot.board_tasks:
        done = sum(1 for task in snapshot.board_tasks if task.done)
        lines.append(labelled("tasks", f"{done}/{len(snapshot.board_tasks)} sprint task(s) done"))
        for task in snapshot.board_tasks:
            spent = snapshot.usage.tasks.get(task.code, 0.0)
            progress = f"{task.steps_done}/{task.steps_total}" if task.steps_total else "-"
            budget = f"{spent:.1f}h / {task.appetite:.1f}h" if task.appetite > 0 else f"{spent:.1f}h"
            state = "done" if task.done else task.stage
            lines.append(labelled("task", f"#{task.code} {state} [{progress}] {budget} {task.title}"))
    if snapshot.usage.unattributed > 0.05:
        lines.append(labelled("open", f"{snapshot.usage.unattributed:.1f}h supervision with no commit"))
    milestone = snapshot.milestone
    if milestone is not None:
        target = milestone.target.isoformat() if milestone.target else "no date"
        lines.append(labelled("milestone", f"{milestone.title}  target {target}  status {milestone.status}"))
        if milestone.exit_criterion:
            lines.append(" " * LABEL_WIDTH + f"exit: {milestone.exit_criterion}")
    found = verdicts(snapshot)
    if found:
        lines.append(labelled("verdict", f"{len(found)} item(s) for this turn:"))
        lines.extend(" " * LABEL_WIDTH + f"- {line}" for line in found)
    else:
        lines.append(labelled("verdict", "OK - inside every ceiling"))
    return "\n".join(lines)


def render_retro(snapshot: Snapshot) -> str:
    """The sprint in one block: hours per day, bet spend against appetite, and what to carry over.

    Deliberately not a scorecard of commits: a sprint that spent its appetite on two must-haves and
    left three nice-to-haves cut is a success, and a retro that ranked commit counts would train the
    next sprint to look busy instead of to ship.
    """
    plan = snapshot.roadmap
    lines = [f"sprint_tracker.py - retro {plan.sprint_name or '(no sprint declared)'}"]
    if snapshot.sprint_start is not None and snapshot.sprint_end is not None:
        lines.append(labelled(
            "window", f"{snapshot.sprint_start.isoformat()} -> {snapshot.sprint_end.isoformat()}"
        ))
        window = [
            (day, spent) for day, spent in snapshot.hours_by_day.items()
            if snapshot.sprint_start <= day <= snapshot.sprint_end
        ]
    else:
        window = list(snapshot.hours_by_day.items())
    streak = f"{snapshot.streak}+" if snapshot.streak >= HISTORY_DAYS else str(snapshot.streak)
    lines.append(labelled(
        "hours", f"{snapshot.sprint_hours:.1f}h over {snapshot.active_days} active day(s), "
                 f"streak {streak} workday(s)"
    ))
    if window:
        peak_day, peak_hours = max(window, key=lambda item: item[1])
        lines.append(labelled("peak", f"{peak_day.isoformat()} {peak_hours:.1f}h"))
    lines.append(labelled("split", split_line(snapshot)))
    for bet in plan.bets:
        spent = snapshot.usage.bets.get(bet.title, 0.0)
        over = round(spent, 1) > round(bet.appetite, 1)
        lines.append(labelled("bet", f"{bet.title} {spent:.1f}h / {bet.appetite:.1f}h  "
                                       f"{'over appetite' if over else 'inside appetite'}"))
    if snapshot.board_tasks:
        done = sum(1 for task in snapshot.board_tasks if task.done)
        lines.append(labelled("tasks", f"{done}/{len(snapshot.board_tasks)} sprint task(s) done"))
        for task in snapshot.board_tasks:
            spent = snapshot.usage.tasks.get(task.code, 0.0)
            progress = f"{task.steps_done}/{task.steps_total}" if task.steps_total else "-"
            if task.appetite > 0:
                over = round(spent, 1) > round(task.appetite, 1)
                budget = f"{spent:.1f}h / {task.appetite:.1f}h  {'over appetite' if over else 'inside appetite'}"
            else:
                budget = f"{spent:.1f}h  (untimed)"
            state = "done" if task.done else task.stage
            lines.append(labelled("task", f"#{task.code} {state} [{progress}] {budget} {task.title}"))
    if snapshot.usage.unattributed > 0.05:
        lines.append(labelled("open", f"{snapshot.usage.unattributed:.1f}h supervision with no commit"))
    for day, spent in sorted(window):
        lines.append(labelled("day", f"{day.isoformat()} {spent:.1f}h"))
    milestone = snapshot.milestone
    if milestone is not None:
        target = milestone.target.isoformat() if milestone.target else "no date"
        lines.append(labelled("milestone", f"{milestone.title}  target {target} status {milestone.status}"))
        if milestone.cooldown:
            lines.append(" " * LABEL_WIDTH + f"cooldown: {milestone.cooldown}")
    found = pace_lines(snapshot)
    if found:
        lines.extend(" " * LABEL_WIDTH + f"watch: {line}" for line in found)
    else:
        lines.append(labelled("watch", "nothing over appetite, no overdue milestone, rest taken"))
    return "\n".join(lines)


def snapshot_json(snapshot: Snapshot) -> str:
    """The snapshot as JSON for a caller that would otherwise scrape the card."""
    plan = snapshot.roadmap
    payload = {
        "now": snapshot.now.isoformat(timespec="minutes"),
        "workday": snapshot.workday.isoformat(),
        "hours_today": round(snapshot.hours_today, 2),
        "sprint_hours": round(snapshot.sprint_hours, 2),
        "active_days": snapshot.active_days,
        "streak": snapshot.streak,
        "streak_floor": snapshot.streak >= HISTORY_DAYS,
        "sprint": {
            "name": plan.sprint_name,
            "start": snapshot.sprint_start.isoformat() if snapshot.sprint_start else None,
            "end": snapshot.sprint_end.isoformat() if snapshot.sprint_end else None,
            "days": plan.span,
        },
        "goal": {
            "date": snapshot.today.date.isoformat() if snapshot.today.date else None,
            "text": snapshot.today.goal,
            "stretch": snapshot.today.stretch,
            "done": snapshot.today.done,
            "for_today": snapshot.today.date == snapshot.workday,
        },
        "queued_goal": {
            "date": snapshot.queued.date.isoformat() if snapshot.queued.date else None,
            "text": snapshot.queued.goal,
            "stretch": snapshot.queued.stretch,
            "done": snapshot.queued.done,
        },
        "usage": {
            "bets": {title: round(spent, 2) for title, spent in snapshot.usage.bets.items()},
            "tasks": {str(code): round(spent, 2) for code, spent in snapshot.usage.tasks.items()},
            "product": round(snapshot.usage.product, 2),
            "harness": round(snapshot.usage.harness, 2),
            "unattributed": round(snapshot.usage.unattributed, 2),
            "commits": snapshot.usage.commits,
            "harness_commits": snapshot.usage.harness_commits,
        },
        "bets": [
            {
                "title": bet.title,
                "appetite": bet.appetite,
                "nice": bet.nice,
                "spent": round(snapshot.usage.bets.get(bet.title, 0.0), 2),
            }
            for bet in plan.bets
        ],
        "board": {
            "present": snapshot.board_present,
            "done": sum(1 for task in snapshot.board_tasks if task.done),
            "total": len(snapshot.board_tasks),
            "tasks": [
                {
                    "code": task.code,
                    "title": task.title,
                    "stage": task.stage,
                    "done": task.done,
                    "steps_done": task.steps_done,
                    "steps_total": task.steps_total,
                    "attachments": task.attachments,
                    "appetite": round(task.appetite, 2),
                    "spent": round(snapshot.usage.tasks.get(task.code, 0.0), 2),
                    "scopes": list(task.scopes),
                }
                for task in snapshot.board_tasks
            ],
        },
        "milestone": _milestone_json(snapshot.milestone),
        "milestones": [_milestone_json(milestone) for milestone in plan.milestones],
        "hours_by_day": {day.isoformat(): round(spent, 2) for day, spent in sorted(snapshot.hours_by_day.items())},
        "verdicts": verdicts(snapshot),
    }
    return json.dumps(payload, indent=2, ensure_ascii=False)


def _milestone_json(milestone: Milestone | None) -> dict[str, object] | None:
    """One milestone as JSON, or None: the dashboard and the payload share this shape."""
    if milestone is None:
        return None
    return {
        "title": milestone.title,
        "target": milestone.target.isoformat() if milestone.target else None,
        "exit": milestone.exit_criterion,
        "cooldown": milestone.cooldown,
        "status": milestone.status,
    }




def sprint_summary(snapshot: Snapshot) -> dict[str, object]:
    """The small card the Godot board reads: no git, no transcript, no engine start."""
    plan = snapshot.roadmap
    day = None
    if snapshot.sprint_start is not None:
        day = (snapshot.workday - snapshot.sprint_start).days + 1
    return {
        "generated": snapshot.now.isoformat(timespec="minutes"),
        "workday": snapshot.workday.isoformat(),
        "sprint": {
            "name": plan.sprint_name,
            "start": snapshot.sprint_start.isoformat() if snapshot.sprint_start else None,
            "end": snapshot.sprint_end.isoformat() if snapshot.sprint_end else None,
            "day": day,
            "days": plan.span,
        },
        "goal": {
            "text": snapshot.today.goal,
            "stretch": snapshot.today.stretch,
            "done": snapshot.today.done,
        },
        "hours": {
            "today": round(snapshot.hours_today, 2),
            "sprint": round(snapshot.sprint_hours, 2),
            "daily_cap": number(snapshot.state, "daily_cap", DEFAULT_DAILY_CAP),
            "weekly_cap": number(snapshot.state, "weekly_cap", DEFAULT_WEEKLY_CAP),
        },
        "tasks": {
            "done": sum(1 for task in snapshot.board_tasks if task.done),
            "total": len(snapshot.board_tasks),
            "detail": [
                {
                    "code": task.code,
                    "title": task.title,
                    "stage": task.stage,
                    "done": task.done,
                    "steps_done": task.steps_done,
                    "steps_total": task.steps_total,
                    "spent": round(snapshot.usage.tasks.get(task.code, 0.0), 2),
                    "appetite": round(task.appetite, 2),
                }
                for task in snapshot.board_tasks
            ],
        },
        "verdicts": verdicts(snapshot),
    }


def write_sprint_summary(root: pathlib.Path, snapshot: Snapshot) -> None:
    """Publish the card atomically; a read-only checkout costs the board a refresh, not a crash.

    The `reports/` rule matches `save_cache`: a scratch checkout that has no `reports/` folder is
    not made to grow one by a read-only question, so `--json` on a fresh clone writes nothing.
    """
    folder = root / "reports"
    if not folder.is_dir():
        return
    try:
        write_atomic(
            folder / SUMMARY_RELATIVE[1],
            json.dumps(sprint_summary(snapshot), indent=2, ensure_ascii=False) + "\n",
        )
    except OSError:
        return

def main(argv: list[str]) -> int: # noqa: C901 - legacy: complexity 31, do not grow
    """One mode per run; the dashboard is the default because that is what a human wants first."""
    parser = argparse.ArgumentParser(description="Supervisor pace guard and sprint ledger.")
    parser.add_argument("--root", default="", help="repository root (default: this file's parent)")
    # WHY: one mode per run; before, `--live --retro` silently ran the first that parsed.
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--live", action="store_true", help="print only what a turn can act on")
    modes.add_argument("--json", action="store_true", help="the snapshot as JSON")
    modes.add_argument("--retro", action="store_true", help="the end-of-sprint summary")
    modes.add_argument("--check", action="store_true", help="lint ROADMAP.md")
    modes.add_argument("--init", action="store_true", help="write the tuning file with defaults")
    modes.add_argument("--set-day", dest="set_day", default=None,
                       help="today's goal, written to reports/sprint_state.json")
    modes.add_argument("--day-done", dest="day_done", action="store_true", help="mark today's goal won")
    modes.add_argument("--day-undone", dest="day_undone", action="store_true",
                       help="reopen today's won goal, so the board's Won toggle is reversible")
    parser.add_argument("--tomorrow", action="store_true",
                        help="with --set-day: date the goal to the next workday (the 22:30 note)")
    parser.add_argument("--stretch", default=None,
                        help="with --set-day: the optional nice-to-have; omit to keep the day's own, "
                             "pass an empty string to clear it")
    parser.add_argument("--daily-cap", dest="daily_cap", type=float, default=None,
                        help=f"hours a day that count as full (default {DEFAULT_DAILY_CAP})")
    parser.add_argument("--crunch", type=float, default=None,
                        help=f"hours a day past which rest is the only remaining task (default {DEFAULT_CRUNCH_HOURS})")
    parser.add_argument("--weekly-cap", dest="weekly_cap", type=float, default=None,
                        help=f"hours a sprint that count as full (default {DEFAULT_WEEKLY_CAP})")
    parser.add_argument("--rollover", type=int, default=None,
                        help=f"hour the workday starts (default {DEFAULT_ROLLOVER_HOUR})")
    parser.add_argument("--quiet", default="", help='quiet window as "HH:MM-HH:MM" (default 23:00-07:30)')
    arguments = parser.parse_args(argv)

    # SYNC: a modifier flag with no mode refuses; before, a typo'd --daily-cap printed the card.
    if (arguments.tomorrow or arguments.stretch is not None) and arguments.set_day is None:
        print("sprint_tracker.py: --tomorrow and --stretch only apply with --set-day.", file=sys.stderr)
        return 2
    if arguments.set_day is not None and not arguments.set_day.strip():
        print("sprint_tracker.py: --set-day wants the one outcome, not a blank string.", file=sys.stderr)
        return 2
    tuned = (arguments.daily_cap, arguments.crunch, arguments.weekly_cap, arguments.rollover)
    if (arguments.quiet or any(value is not None for value in tuned)) and not arguments.init:
        print("sprint_tracker.py: --daily-cap, --crunch, --weekly-cap, --rollover and --quiet only "
              "apply with --init.", file=sys.stderr)
        return 2
    # SYNC: clamped silently before, so an hour nobody has was written as if it were the tuning.
    if arguments.rollover is not None and not 0 <= arguments.rollover <= 23:
        print("sprint_tracker.py: --rollover wants an hour from 0 to 23.", file=sys.stderr)
        return 2

    root = pathlib.Path(arguments.root).resolve() if arguments.root else pathlib.Path(__file__).resolve().parent.parent
    state = load_state(root)
    now = now_local()
    workday = workday_of(now, whole(state, "rollover_hour", DEFAULT_ROLLOVER_HOUR))
    plan = roadmap_path(root)

    if arguments.init:
        for key, flag, value in (
            ("daily_cap", "--daily-cap", arguments.daily_cap),
            ("crunch_hours", "--crunch", arguments.crunch),
            ("weekly_cap", "--weekly-cap", arguments.weekly_cap),
        ):
            if value is None:
                continue
            if value <= 0:
                print(f"sprint_tracker.py: {flag} wants a positive number of hours.", file=sys.stderr)
                return 2
            state[key] = float(value)
        if arguments.rollover is not None:
            state["rollover_hour"] = arguments.rollover
        if arguments.quiet:
            parts = [part.strip() for part in arguments.quiet.split("-", 1)]
            if len(parts) != 2 or parse_clock(parts[0]) is None or parse_clock(parts[1]) is None:
                print("sprint_tracker.py: --quiet wants HH:MM-HH:MM (e.g. 23:00-07:30).", file=sys.stderr)
                return 2
            state["quiet"] = parts
        if number(state, "crunch_hours", DEFAULT_CRUNCH_HOURS) < number(state, "daily_cap", DEFAULT_DAILY_CAP):
            print("sprint_tracker.py: --crunch must be at least --daily-cap, or the soft card never "
                  "prints before the crunch one.", file=sys.stderr)
            return 2
        if not save_state(root, state):
            print(f"sprint_tracker.py: cannot write {state_path(root)}.", file=sys.stderr)
            return 1
        # SYNC: the board re-reads the card, so tuned ceilings must republish it like --set-day does.
        write_sprint_summary(root, snapshot_of(root, state, now))
        quiet_start, quiet_end = quiet_bounds(state)
        print(f"wrote {state_path(root)}")
        print(
            f"  daily {number(state, 'daily_cap', DEFAULT_DAILY_CAP):.1f}h, "
            f"crunch {number(state, 'crunch_hours', DEFAULT_CRUNCH_HOURS):.1f}h, "
            f"sprint {number(state, 'weekly_cap', DEFAULT_WEEKLY_CAP):.1f}h, "
            f"rollover {whole(state, 'rollover_hour', DEFAULT_ROLLOVER_HOUR):02d}:00, "
            f"quiet {clock_text(quiet_start)}-{clock_text(quiet_end)}"
        )
        return 0

    if arguments.check:
        roadmap = parse_roadmap(plan)
        board_tasks = [task for task in parse_board_tasks(board_path(root)) if task.sprint]
        problems = roadmap_problems(roadmap, len(board_tasks))
        if not plan.is_file():
            problems.insert(0, f"no {ROADMAP_NAME} - `/sprint` carries the shape to copy")
        if problems:
            for problem in problems:
                print(f"FAIL: {problem}")
            print(f"roadmap: {len(problems)} problem(s)")
            return 1
        print(f"OK: {ROADMAP_NAME} reads as {len(roadmap.milestones)} milestone(s), "
              f"{len(roadmap.bets)} bet(s), {len(board_tasks)} sprint task(s)")
        return 0

    if arguments.set_day is not None:
        goal = arguments.set_day.strip()
        date = workday + datetime.timedelta(days=1) if arguments.tomorrow else workday
        # SYNC: an omitted --stretch keeps the day's own, so a typo fix from the board cannot erase it.
        stretch = load_goal(state, date).stretch if arguments.stretch is None else arguments.stretch.strip()
        saved = set_goal(
            root, state,
            Today(date=date, goal=goal, stretch=stretch, done=False),
            workday,
        )
        if not saved:
            print(f"sprint_tracker.py: cannot write {state_path(root)}.", file=sys.stderr)
            return 1
        # SYNC: the board only re-reads the summary file, so a goal write must republish it.
        write_sprint_summary(root, snapshot_of(root, state, now))
        print(f"goal for {date.isoformat()}: {goal}")
        return 0

    if arguments.day_done:
        goal = load_goal(state, workday)
        if not goal.goal:
            queued = load_goal(state, workday + datetime.timedelta(days=1))
            if queued.goal:
                print("sprint_tracker.py: today's goal is empty (tomorrow's is already queued) - "
                      "set today's goal first (--set-day).", file=sys.stderr)
            else:
                print("sprint_tracker.py: today's goal is empty, so there is nothing to call won.",
                      file=sys.stderr)
            return 1
        if not set_goal(root, state, dataclasses.replace(goal, done=True), workday):
            print(f"sprint_tracker.py: cannot write {state_path(root)}.", file=sys.stderr)
            return 1
        write_sprint_summary(root, snapshot_of(root, state, now))
        print(f"goal won for {workday.isoformat()}: {goal.goal}")
        return 0

    if arguments.day_undone:
        goal = load_goal(state, workday)
        if not goal.goal:
            print("sprint_tracker.py: today's goal is empty, so there is nothing to reopen.",
                  file=sys.stderr)
            return 1
        if not set_goal(root, state, dataclasses.replace(goal, done=False), workday):
            print(f"sprint_tracker.py: cannot write {state_path(root)}.", file=sys.stderr)
            return 1
        write_sprint_summary(root, snapshot_of(root, state, now))
        print(f"goal reopened for {workday.isoformat()}: {goal.goal}")
        return 0

    snapshot = snapshot_of(root, state, now)
    write_sprint_summary(root, snapshot)
    if arguments.json:
        print(snapshot_json(snapshot))
        return 0
    if arguments.retro:
        print(render_retro(snapshot))
        return 0
    if arguments.live:
        text = render_live(snapshot)
        if text:
            print(text)
        return 0
    print(render_dashboard(snapshot))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
