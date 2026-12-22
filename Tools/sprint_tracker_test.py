#!/usr/bin/env python3
"""Regression suite for Tools/sprint_tracker.py - the ledger a supervisor is asked to trust.

    python Tools/sprint_tracker_test.py

Why this exists: this tool's job is to tell a person to stop working, so every way it can be wrong
costs something real. A false alarm at 18:00 teaches the reader to skip the card; a missed one at
01:00 is the night the ledger was built to prevent. The cases below are the measured failure modes,
each one found against this repository's own history rather than imagined: the `user` role that is
97% tool output (counting it makes the agent's autonomy look like the supervisor's crunch), the
client's own "turn ended unexpectedly" note read as a turn, a pre-sprint evening padding the sprint
from a session file that was resumed, the forked session recorded twice (an evening counted as two),
the day split at midnight (a 23:30 start and a 01:00 finish billed to two days), the block that
crosses 04:00 billed entirely to the day before (4.9 h and the commits inside it lost), the split
line that subtracted supervision from the game share instead of the harness share, the rebased
commit whose committer date leaked it past `--since` (a 16-day streak out of a 14-day window), a
tool commit carrying its own `GDTest/` case read as game work (drift hidden at 48%), and a bet whose
`tools` scope billed twenty unrelated commits to it.
"""

from __future__ import annotations

import atexit
import contextlib
import datetime
import importlib.util
import io
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

MODULE = pathlib.Path(__file__).with_name("sprint_tracker.py")
WORK = pathlib.Path(tempfile.mkdtemp(prefix="sprint-tracker-test-"))
atexit.register(shutil.rmtree, WORK, True)

spec = importlib.util.spec_from_file_location("sprint_tracker", MODULE)
sprint_tracker = importlib.util.module_from_spec(spec)
sys.modules["sprint_tracker"] = sprint_tracker
spec.loader.exec_module(sprint_tracker)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def at(hour: int, minute: int = 0, day: int = 13) -> datetime.datetime:
    """A local wall-clock moment on the fixture's December, so date logic is machine-independent."""
    return datetime.datetime(2026, 12, day, hour, minute).astimezone()


def ms(moment: datetime.datetime) -> int:
    """The client stores a millisecond epoch, so a fixture does too."""
    return int(moment.timestamp() * 1000)


def run_cli(*arguments: str) -> tuple[int, str, str]:
    """The tool's real `main`, with its streams captured and an argparse refusal read as its code."""
    out, err = io.StringIO(), io.StringIO()
    try:
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = sprint_tracker.main(list(arguments))
    except SystemExit as refusal:
        code = int(refusal.code) if isinstance(refusal.code, int) else 0
    return code, out.getvalue(), err.getvalue()


ENV_SESSIONS = sprint_tracker.transcript_search.ENV_SESSIONS_DIR
previous_env = os.environ.get(ENV_SESSIONS)
EMPTY_STORE = WORK / "empty-store"
EMPTY_STORE.mkdir(parents=True, exist_ok=True)


def store(path: pathlib.Path) -> None:
    """Point the tool at one fixture store, so no real session on this machine is ever judged."""
    os.environ[ENV_SESSIONS] = str(path)


def restore() -> None:
    if previous_env is None:
        os.environ.pop(ENV_SESSIONS, None)
    else:
        os.environ[ENV_SESSIONS] = previous_env


store(EMPTY_STORE)

# WHY: the suite pins the wall clock, so a CLI case reads the fixture's December, not today's date.
sprint_tracker.now_local = lambda: at(21)


def human(ts: datetime.datetime, text: str = "work") -> dict:
    """One supervisor turn, in the wrapper this client writes around a real `<user_input>`."""
    return {"role": "user", "content": f'<user_input mode="act">{text}</user_input>', "ts": ms(ts)}


def tool_result(ts: datetime.datetime) -> dict:
    """One tool result the store labels `user`, which is what the naive count mistakes for a turn."""
    return {"role": "user", "content": [{"type": "tool_result", "content": "x" * 50}], "ts": ms(ts)}


def hook(ts: datetime.datetime) -> dict:
    """The harness preamble, also written into the `user` role."""
    return {"role": "user", "content": "<hook_context>environment</hook_context>", "ts": ms(ts)}


def session(name: str, rows: list) -> tuple[pathlib.Path, pathlib.Path]:
    """One session store and its message file; the store root is what `store()` is pointed at."""
    root = WORK / f"{name}-store"
    if root.exists():
        shutil.rmtree(root)
    folder = root / f"9{abs(hash(name)) % 1000}"
    folder.mkdir(parents=True)
    text = json.dumps({"version": 1, "messages": rows})
    path = folder / f"{folder.name}.messages.json"
    path.write_text(text, encoding="utf-8")
    return root, path


def checkout(name: str) -> pathlib.Path:
    """A scratch checkout whose path the fixtures write into a session so it is claimed."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    return root


ROADMAP_TEXT = """# Roadmap

## Milestones

### M1 - Card play feel
- target: 2026-12-20
- exit: a hand card animates entrance and merge
- cooldown: 3 days
- status: active

### M2 - Demo
- target: 2027-03-14
- exit: three encounters play end to end
- cooldown: 1 week
- status: planned

## Sprint
- name: Sprint 1
- start: 2026-12-11
- length: 7 days

## Bets
- [10h] cards: hand-card entrance and merge
- [~4h] items: socket polish
"""

FAR_TEXT = ROADMAP_TEXT.replace("- target: 2026-12-20", "- target: 2027-03-14")


def roadmap(root: pathlib.Path, text: str = ROADMAP_TEXT) -> pathlib.Path:
    path = root / "ROADMAP.md"
    path.write_text(text, encoding="utf-8")
    return path


def remember(root: pathlib.Path, goal: str, date: str = "2026-12-13", done: bool = False) -> None:
    """Today's goal as `--set-day` writes it, so a card can be judged without the CLI."""
    saved = dict(sprint_tracker.default_state())
    saved["today"] = {"date": date, "goal": goal, "stretch": "", "done": done}
    path = root / "reports/sprint_state.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(saved), encoding="utf-8")


def marked(rows: list, root: pathlib.Path) -> list:
    """The rows plus the checkout path the store needs before this tool will claim the file."""
    return list(rows) + [{"role": "system", "content": f"cwd {root.as_posix()}"}]


def git(root: pathlib.Path) -> pathlib.Path:
    """A scratch repository with an identity, so a commit can be dated by a case."""
    subprocess.run(["git", "init", "-q", str(root)], capture_output=True, check=False)
    for key, value in (("user.email", "test@example.com"), ("user.name", "test")):
        subprocess.run(["git", "-C", str(root), "config", key, value], capture_output=True, check=False)
    return root


def land(root: pathlib.Path, subject: str, when: datetime.datetime, files: dict[str, str],
         committer: datetime.datetime | None = None) -> None:
    """One commit authored at `when`, and committed at `committer` when a rebase is the case."""
    for relative, text in files.items():
        path = root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
    subprocess.run(["git", "-C", str(root), "add", "-A"], capture_output=True, check=False)
    environment = os.environ.copy()
    environment["GIT_AUTHOR_DATE"] = when.isoformat()
    environment["GIT_COMMITTER_DATE"] = (committer or when).isoformat()
    subprocess.run(
        ["git", "-C", str(root), "commit", "-q", "-m", subject],
        capture_output=True, check=False, env=environment,
    )


def branch(root: pathlib.Path) -> str:
    """The branch git checked out, so a merge case returns to it by name."""
    completed = subprocess.run(
        ["git", "-C", str(root), "rev-parse", "--abbrev-ref", "HEAD"],
        capture_output=True, text=True, encoding="utf-8", errors="replace", check=False,
    )
    return completed.stdout.strip() or "master"


def made(
    hours_today: float = 0.0,
    sprint_hours: float = 0.0,
    streak: int = 0,
    bets: list | None = None,
    spent: dict | None = None,
    milestone=None,
    now: datetime.datetime | None = None,
    goal: tuple[str | None, str, bool] = ("2026-12-13", "land it", False),
    stretch: str = "",
    queued: tuple[str | None, str] | None = None,
    present: bool = True,
    commit_count: int = 0,
    harness_commits: int = 0,
    workday: datetime.date | None = None,
    sprint_end: datetime.date | None = None,
):
    """A hand-built snapshot, so a verdict is judged without a repository or a clock dependency."""
    plan = sprint_tracker.Roadmap(
        milestones=[milestone] if milestone is not None else [],
        bets=list(bets or []),
        sprint_name="Sprint 1",
        sprint_start=datetime.date(2026, 12, 11),
        sprint_days=7,
    )
    today = sprint_tracker.Today(
        date=datetime.date.fromisoformat(goal[0]) if goal[0] else None,
        goal=goal[1],
        stretch=stretch,
        done=goal[2],
    )
    tomorrow = sprint_tracker.Today(
        date=datetime.date.fromisoformat(queued[0]) if queued and queued[0] else None,
        goal=queued[1] if queued else "",
    )
    return sprint_tracker.Snapshot(
        now=now if now is not None else at(21),
        workday=workday if workday is not None else datetime.date(2026, 12, 13),
        roadmap=plan,
        state=sprint_tracker.default_state(),
        today=today,
        queued=tomorrow,
        hours_today=hours_today,
        sprint_hours=sprint_hours,
        sprint_start=plan.sprint_start,
        sprint_end=sprint_end if sprint_end is not None else datetime.date(2026, 12, 17),
        streak=streak,
        usage=sprint_tracker.Usage(
            bets=dict(spent or {}), commits=commit_count, harness_commits=harness_commits
        ),
        milestone=milestone,
        roadmap_present=present,
    )


def lines_of(snapshot) -> str:
    """The verdicts as one searchable block, which is how each case reads them."""
    return "\n".join(sprint_tracker.verdicts(snapshot))


check("a tool result in the user role is not a supervisor turn",
      sprint_tracker.human_message([{"type": "tool_result", "content": "x"}]) is False)
check("the harness preamble in the user role is not a turn",
      sprint_tracker.human_message("<hook_context>ctx</hook_context>") is False)
check("the client's own resume note is not a turn",
      sprint_tracker.human_message(
          "Previous turn ended unexpectedly. Continue from where you left off.") is False)
check("a wrapped <user_input> row is a turn",
      sprint_tracker.human_message('<user_input mode="act">x</user_input>') is True)
check("plain prose is a turn, for a client that wraps nothing",
      sprint_tracker.human_message("do the thing") is True)
check("an empty row is not a turn", sprint_tracker.human_message("   ") is False)
check("a hook block ahead of a real turn does not hide the turn",
      sprint_tracker.human_message([
          {"type": "text", "text": '<hook_context source="ToolSuccess">answered</hook_context>'},
          {"type": "text", "text": '<user_input mode="plan">x</user_input>'},
      ]) is True)
check("...while two machine blocks are still not a turn",
      sprint_tracker.human_message([
          {"type": "text", "text": "<hook_context>a</hook_context>"},
          {"type": "text", "text": "<environment_details>b</environment_details>"},
      ]) is False)

checkout_mixed = checkout("mixed")
store_root, _unused = session("mixed", marked(
    [human(at(10)), tool_result(at(10, 5)), hook(at(10, 10)),
     {"role": "assistant", "content": "ok", "ts": ms(at(10, 20))}], checkout_mixed,
))
store(store_root)
try:
    collected = sprint_tracker.human_times(
        checkout_mixed, sprint_tracker.local_midnight(datetime.date(2026, 12, 1))
    )
    check("only the real turn is collected from a mixed session",
          [moment.strftime("%H:%M") for moment in collected] == ["10:00"], repr(collected))
    blocks = sprint_tracker.merge_clusters(collected)
    check("...and it becomes one block with the lead-in pad",
          len(blocks) == 1
          and abs((blocks[0][1] - blocks[0][0]).total_seconds() / 3600 - 0.25) < 0.01, repr(blocks))
finally:
    restore()

checkout_fork = checkout("fork")
fork_store = WORK / "fork-store"
shutil.rmtree(fork_store, ignore_errors=True)
for copy in ("a", "b"):
    folder = fork_store / copy
    folder.mkdir(parents=True)
    payload = json.dumps({"version": 1, "messages": marked([human(at(10))], checkout_fork)})
    (folder / f"{copy}.messages.json").write_text(payload, encoding="utf-8")
store(fork_store)
try:
    forked = sprint_tracker.human_times(
        checkout_fork, sprint_tracker.local_midnight(datetime.date(2026, 12, 1))
    )
    fused = sprint_tracker.merge_clusters(forked)
    check("a forked session recorded twice is one event",
          len(forked) == 2 and len(fused) == 1, repr(forked))
    check("...so the evening is not counted twice",
          abs((fused[0][1] - fused[0][0]).total_seconds() / 3600 - 0.25) < 0.01, repr(fused))
finally:
    restore()

checkout_resumed = checkout("resumed")
resumed_store, _second = session("resumed", marked(
    [human(at(10, 0, 10)), human(at(10, 0, 12))], checkout_resumed,
))
store(resumed_store)
try:
    inside = sprint_tracker.human_times(
        checkout_resumed, sprint_tracker.local_midnight(datetime.date(2026, 12, 11))
    )
    check("a turn from before the window is dropped, even in a session resumed later",
          [moment.day for moment in inside] == [12], repr(inside))
finally:
    restore()

# WHY: tokens said `C:\Repo` while the JSON holds `C:\\Repo`, so 26 sessions cached as "none".
meta_checkout = checkout("meta-checkout")
meta_store = WORK / "meta-store"
shutil.rmtree(meta_store, ignore_errors=True)
meta_mine = meta_store / "meta-mine"
meta_mine.mkdir(parents=True)
(meta_mine / "meta-mine.messages.json").write_text(
    json.dumps({"version": 1, "messages": [human(at(9)), human(at(9, 40))]}), encoding="utf-8")
(meta_mine / "meta-mine.json").write_text(
    json.dumps({"workspace_root": str(meta_checkout.resolve()).replace("/", "\\")}), encoding="utf-8")
meta_prefix = meta_store / "meta-prefix"
meta_prefix.mkdir(parents=True)
(meta_prefix / "meta-prefix.messages.json").write_text(
    json.dumps({"version": 1, "messages": marked([human(at(11))], meta_checkout)}), encoding="utf-8")
(meta_prefix / "meta-prefix.json").write_text(
    json.dumps({"workspace_root": str(meta_checkout.resolve()) + "2"}), encoding="utf-8")
store(meta_store)
try:
    by_metadata = sprint_tracker.human_times(
        meta_checkout, sprint_tracker.local_midnight(datetime.date(2026, 12, 1))
    )
    check("a session is claimed by its metadata even when no message names the checkout",
          [moment.strftime("%H:%M") for moment in by_metadata] == ["09:00", "09:40"], repr(by_metadata))
    check("...and a prefixed sibling the text would have claimed is refused by the exact match",
          all(moment.hour == 9 for moment in by_metadata), repr(by_metadata))
    foreign = meta_prefix / "meta-prefix.messages.json"
    check("a foreign session is refused before its turns are read, so its hours cannot leak in",
          sprint_tracker.session_turns(foreign, [], meta_checkout) == [],
          repr(sprint_tracker.session_turns(foreign, [], meta_checkout)))
    check("...and with no checkout and no tokens it is not claimed on its metadata alone",
          sprint_tracker.session_turns(foreign, []) == [], repr(sprint_tracker.session_turns(foreign, [])))
finally:
    restore()

# WHY: a store predating `<id>.json` keeps the text test, which needs the escaped spelling too.
legacy_checkout = checkout("legacy-checkout")
legacy_store = WORK / "legacy-store"
shutil.rmtree(legacy_store, ignore_errors=True)
legacy_folder = legacy_store / "legacy-1"
legacy_folder.mkdir(parents=True)
legacy_windows = str(legacy_checkout.resolve()).replace("/", "\\")
(legacy_folder / "legacy-1.messages.json").write_text(
    json.dumps({"version": 1, "messages": [
        human(at(8)),
        {"role": "system", "content": f"Working Directory: {legacy_windows}"},
    ]}), encoding="utf-8")
store(legacy_store)
try:
    fallback = sprint_tracker.human_times(
        legacy_checkout, sprint_tracker.local_midnight(datetime.date(2026, 12, 1))
    )
    check("a session with no metadata is claimed through the escaped Windows path its JSON holds",
          [moment.strftime("%H:%M") for moment in fallback] == ["08:00"], repr(fallback))
finally:
    restore()


cache_checkout = checkout("cache")
cache_store, _cache_file = session("cache", marked(
    [human(at(10)), tool_result(at(10, 5))], cache_checkout,
))
cache_calls = {"n": 0}
real_turns = sprint_tracker.session_turns


def counted(path, tokens, checkout=None):
    cache_calls["n"] += 1
    return real_turns(path, tokens, checkout)


store(cache_store)
sprint_tracker.session_turns = counted
try:
    cold = sprint_tracker.human_times(
        cache_checkout, sprint_tracker.local_midnight(datetime.date(2026, 12, 1))
    )
    parses = cache_calls["n"]
    warm = sprint_tracker.human_times(
        cache_checkout, sprint_tracker.local_midnight(datetime.date(2026, 12, 1))
    )
    check("the session cache answers a second run without a second parse",
          parses == 1 and cache_calls["n"] == 1 and warm == cold,
          f"{parses} then {cache_calls['n']}")
    check("...and it is written where a run can find it again",
          (cache_checkout / "reports/sprint_cache.json").is_file())
finally:
    sprint_tracker.session_turns = real_turns
    restore()

check("a 23:30 start belongs to the day it began",
      sprint_tracker.workday_of(at(23, 30, 12), 4) == datetime.date(2026, 12, 12))
check("a 01:15 finish is still the same workday",
      sprint_tracker.workday_of(at(1, 15), 4) == datetime.date(2026, 12, 12))
check("03:50 is still the evening before",
      sprint_tracker.workday_of(at(3, 50), 4) == datetime.date(2026, 12, 12))
check("04:10 opens a new workday",
      sprint_tracker.workday_of(at(4, 10), 4) == datetime.date(2026, 12, 13))
crossed = sprint_tracker.hours_by_day(
    sprint_tracker.split_at_rollover(sprint_tracker.merge_clusters([at(23, 30, 12), at(1, 15)]), 4), 4
)
check("an evening across midnight lands on one day",
      abs(crossed.get(datetime.date(2026, 12, 12), 0.0) - 0.5) < 0.01
      and datetime.date(2026, 12, 13) not in crossed, repr(crossed))

across = sprint_tracker.split_at_rollover([(at(3, 2, 12), at(7, 56, 12))], 4)
across_hours = sprint_tracker.hours_by_day(across, 4)
check("a block that spans 04:00 is cut at the boundary",
      len(across) == 2
      and across[0][1] == at(4, 0, 12)
      and across[1][0] == at(4, 0, 12), repr(across))
check("...so the hours after it belong to the day that worked them",
      abs(across_hours.get(datetime.date(2026, 12, 11), 0.0) - 0.97) < 0.02
      and abs(across_hours.get(datetime.date(2026, 12, 12), 0.0) - 3.93) < 0.02,
      repr(across_hours))
check("...and the pad keeps a single short block one block",
      sprint_tracker.split_at_rollover([(at(10), at(10, 15))], 4) == [(at(10), at(10, 15))])

check("23:30 is inside a 23:00-07:30 window",
      sprint_tracker.in_window(23 * 60 + 30, 23 * 60, 7 * 60 + 30) is True)
check("07:29 is inside it",
      sprint_tracker.in_window(7 * 60 + 29, 23 * 60, 7 * 60 + 30) is True)
check("07:30 is outside it",
      sprint_tracker.in_window(7 * 60 + 30, 23 * 60, 7 * 60 + 30) is False)
check("midday is outside it",
      sprint_tracker.in_window(12 * 60, 23 * 60, 7 * 60 + 30) is False)
check("a card at 02:00 asks for rest", "quiet:" in lines_of(made(hours_today=2.0, now=at(2))))
check("...while the same day at 21:00 does not", "quiet:" not in lines_of(made(hours_today=2.0)))

capped = lines_of(made(hours_today=9.0, streak=2))
check("nine hours is at the daily target", "cap:" in capped and "crunch:" not in capped, capped)
crushed = lines_of(made(hours_today=10.4, streak=2))
check("10.4 hours is past the crunch ceiling", "crunch:" in crushed, crushed)
check("a healthy five-hour day says nothing",
      lines_of(made(hours_today=5.0, streak=2)) == "", lines_of(made(hours_today=5.0, streak=2)))
check("22:45 is the brain-dump slot",
      "brain-dump:" in lines_of(made(hours_today=5.0, now=at(22, 45))))
check("...and it names the tomorrow form, so it cannot overwrite today's won goal",
      "--set-day --tomorrow" in lines_of(made(hours_today=5.0, now=at(22, 45))))
check("...and it goes quiet once tomorrow's goal is already queued",
      "brain-dump:" not in lines_of(made(
          hours_today=5.0, now=at(22, 45),
          goal=("2026-12-13", "land it", True), queued=("2026-12-14", "next bet"))))
check("a sprint past its ceiling says so",
      "sprint:" in lines_of(made(sprint_hours=41.0)))

cards = sprint_tracker.Bet("hand cards", 10.0, False, ("cards",))
nice = sprint_tracker.Bet("socket polish", 4.0, True, ("items",))
check("a must-have bet past its appetite asks for scope hammering",
      "appetite:" in lines_of(made(bets=[cards], spent={"hand cards": 11.0})))
check("...while a nice-to-have over its appetite is simply cut",
      "appetite:" not in lines_of(made(bets=[nice], spent={"socket polish": 9.0})))
check("...and a must-have inside its appetite is silent",
      "appetite:" not in lines_of(made(bets=[cards], spent={"hand cards": 9.0})))

close = sprint_tracker.Milestone("M1 - Card play feel", datetime.date(2026, 12, 20),
                                 "a card animates merge", "3 days", "active")
overdue = sprint_tracker.Milestone("M1 - Card play feel", datetime.date(2026, 12, 10),
                                   "a card animates merge", "3 days", "active")
far = sprint_tracker.Milestone("M2 - Demo", datetime.date(2027, 3, 14),
                               "three encounters play", "1 week", "planned")
check("a milestone inside a week shows its exit criterion",
      "milestone:" in lines_of(made(milestone=close))
      and "a card animates merge" in lines_of(made(milestone=close)))
check("a milestone far out is not a warning",
      "milestone:" not in lines_of(made(milestone=far)))
check("an overdue milestone says so",
      "overdue" in lines_of(made(milestone=overdue)))

check("a sprint spent mostly on the harness says so",
      "drift:" in lines_of(made(commit_count=20, harness_commits=12)))
check("...but three commits are not a share",
      "drift:" not in lines_of(made(commit_count=3, harness_commits=2)))

check("seven workdays straight asks for a rest day",
      "rest:" in lines_of(made(streak=sprint_tracker.REST_STREAK_LIMIT)))
check("...while five is an ordinary week",
      "rest:" not in lines_of(made(streak=sprint_tracker.REST_STREAK_LIMIT - 1)))
check("...and a streak the history window cannot see past reads as a floor",
      f"{sprint_tracker.HISTORY_DAYS}+" in lines_of(made(streak=sprint_tracker.HISTORY_DAYS + 4)))

check("a goal dated elsewhere cannot reach today's card, so no stale-date branch exists",
      "goal:" not in lines_of(made(goal=("2026-12-12", "old goal", False))))
check("no goal at all asks for one",
      "goal:" in lines_of(made(goal=(None, "", False))))
check("a goal that is set and won is silent",
      "goal:" not in lines_of(made(goal=("2026-12-13", "land it", True))))
check("a checkout with no ROADMAP.md is named on the dashboard, not on every turn",
      "no ROADMAP.md" in sprint_tracker.render_dashboard(made(present=False))
      and lines_of(made(present=False)) == "")

goals_root = checkout("goal-keyed")
goals_state = sprint_tracker.load_state(goals_root)
goals_day = datetime.date(2026, 12, 13)
sprint_tracker.set_goal(
    goals_root, goals_state,
    sprint_tracker.Today(date=goals_day, goal="land it", done=True), goals_day,
)
sprint_tracker.set_goal(
    goals_root, goals_state,
    sprint_tracker.Today(date=goals_day + datetime.timedelta(days=1), goal="next bet",
                         stretch="~ tooltip pass"),
    goals_day,
)
reloaded = sprint_tracker.load_state(goals_root)
check("a goal set for tomorrow leaves the goal the day just won in place",
      sprint_tracker.load_goal(reloaded, goals_day).goal == "land it"
      and sprint_tracker.load_goal(reloaded, goals_day).done is True
      and sprint_tracker.load_goal(reloaded, goals_day + datetime.timedelta(days=1)).goal == "next bet",
      repr(reloaded.get("goals")))
check("...and the single-slot reading of tomorrow is empty, so it cannot answer for today",
      sprint_tracker.load_goal(reloaded, goals_day + datetime.timedelta(days=2)).goal == "")
queued_card = made(goal=("2026-12-13", "land it", True), queued=("2026-12-14", "next bet"))
check("...so the turn after the 22:30 note does not ask for a goal that is already won",
      "goal:" not in lines_of(queued_card), lines_of(queued_card))
stretch_card = sprint_tracker.render_dashboard(
    made(stretch="~ tooltip pass", queued=("2026-12-14", "next bet")))
check("the dashboard prints the stretch beside the goal", "~ tooltip pass" in stretch_card)
check("...and the goal queued for tomorrow", "next bet" in stretch_card and "2026-12-14" in stretch_card)

legacy_state = sprint_tracker.default_state()
legacy_state["today"] = {"date": "2026-12-13", "goal": "old file", "stretch": "", "done": False}
check("a state file in the single-slot shape still reads today's goal",
      sprint_tracker.load_goal(legacy_state, goals_day).goal == "old file")
check("...and a legacy goal dated elsewhere does not answer for today",
      sprint_tracker.load_goal(legacy_state, goals_day + datetime.timedelta(days=1)).goal == "")

blocks = [(at(10), at(12))]
two = [
    sprint_tracker.Commit(at(10, 30), "feat(cards): entrance", "cards", False, ("Scenes/Cards/a.gd",)),
    sprint_tracker.Commit(at(11, 0), "feat(items): sockets", "items", False, ("Scenes/Cards/b.gd",)),
]
usage = sprint_tracker.attribute(blocks, two, [cards, nice])
check("a two-hour block with two commits splits an hour apiece",
      abs(usage.bets.get("hand cards", 0.0) - 1.0) < 0.01
      and abs(usage.bets.get("socket polish", 0.0) - 1.0) < 0.01, repr(usage.bets))
check("...and the saved hour is the product, not the harness",
      abs(usage.product - 2.0) < 0.01 and abs(usage.harness) < 0.01, repr(usage))
check("a block with no commit is supervision, not a bet",
      abs(sprint_tracker.attribute(blocks, [], [cards]).unattributed - 2.0) < 0.01)

edge = sprint_tracker.attribute(
    [(at(9), at(10)), (at(10), at(11))],
    [sprint_tracker.Commit(at(10), "feat(cards): on the cut", "cards", False, ("Scenes/Cards/a.gd",))],
    [cards],
)
check("a commit exactly on a cut is billed once, to the block that starts there",
      abs(edge.product - 1.0) < 0.01 and abs(edge.unattributed - 1.0) < 0.01, repr(edge))

split_case = made(commit_count=69, harness_commits=33)
split_case.usage = sprint_tracker.Usage(
    product=13.44, harness=15.10, unattributed=2.93, commits=69, harness_commits=33
)
shares = sprint_tracker.split_line(split_case)
check("the game share is measured over the committed hour, not the open one",
      "game 47% / harness 53% of 28.5h committed (69 commit(s))" in shares, shares)
check("...and the split names its hours denominator, so it cannot contradict drift's commit share",
      "harness" in shares and "committed" in shares and "over 69 commit(s)" not in shares, shares)
check("...and supervision with no commit is not folded into either side",
      "2.9h supervision with no commit" in sprint_tracker.render_dashboard(split_case))

check("a Tools-only commit is harness work",
      sprint_tracker.harness_commit(("Tools/sprint_tracker.py",), "") is True)
check("a commit touching the game is game work",
      sprint_tracker.harness_commit(("Tools/x.py", "Scenes/HUD/y.gd"), "") is False)
check("a tool commit that carries its own suite is still harness",
      sprint_tracker.harness_commit(("Tools/a.py", "GDTest/ATest.gd", "Docs/SCRIPTS.md"), "tools") is True)
check("...and a CI commit carrying a server fixture is still harness",
      sprint_tracker.harness_commit((".github/workflows/ci.yml", "Server/tests/a.test.ts"), "ci") is True)
check("a game commit with its own suite is game work",
      sprint_tracker.harness_commit(("Core/Card.gd", "GDTest/CardTest.gd"), "cards") is False)
check("the kanban file is harness work",
      sprint_tracker.harness_commit(("kanban_tasks_data.kanban",), "kanban") is True)
check("a vendored addon is harness work",
      sprint_tracker.harness_commit(("addons/dialogue_manager/plugin.gd",), "addons") is True)
check("with no paths the scope decides",
      sprint_tracker.harness_commit((), "hud") is False
      and sprint_tracker.harness_commit((), "tools") is True)
check("a conventional scope is read from the subject",
      sprint_tracker.commit_scope("feat(hud): plate") == "hud"
      and sprint_tracker.commit_scope("fix: wrap") == "")

check("a three-day streak counts today",
      sprint_tracker.streak_of({datetime.date(2026, 12, 11), datetime.date(2026, 12, 12),
                                datetime.date(2026, 12, 13)}, datetime.date(2026, 12, 13)) == 3)
check("...and yesterday alone is still one",
      sprint_tracker.streak_of({datetime.date(2026, 12, 12)}, datetime.date(2026, 12, 13)) == 1)
check("...and a gap ends it",
      sprint_tracker.streak_of(set(), datetime.date(2026, 12, 13)) == 0)
check("a commit day is an active day",
      len(sprint_tracker.active_days(two, {}, 4)) == 1)

parsed = sprint_tracker.parse_roadmap(roadmap(checkout("parsed")))
check("the sprint start is read from ROADMAP.md",
      parsed.sprint_start == datetime.date(2026, 12, 11), repr(parsed.sprint_start))
check("...and its bets carry their appetites",
      [bet.appetite for bet in parsed.bets] == [10.0, 4.0], repr(parsed.bets))
check("...and a nice-to-have is marked",
      [bet.nice for bet in parsed.bets] == [False, True], repr(parsed.bets))
check("...and no daily goal is read out of the committed plan", parsed.legacy_today is False)
check("an unknown key in the roadmap is ignored, not a failure",
      sprint_tracker.roadmap_problems(
          sprint_tracker.parse_roadmap(roadmap(
              checkout("tolerant"), ROADMAP_TEXT.replace("- status: active", "- owner: me")
          )))
      == [])

legacy = sprint_tracker.parse_roadmap(roadmap(
    checkout("legacy"), ROADMAP_TEXT + "\n## Today\n\n- date: 2026-12-13\n- goal: old home\n"))
check("a roadmap that still carries `## Today` is flagged, not silently ignored",
      legacy.legacy_today is True and "reports/sprint_state.json" in " ".join(
          sprint_tracker.roadmap_problems(legacy)))

repo = git(checkout("repo-one"))
land(repo, "feat(hud): plate", at(10), {"Scenes/HUD/Plate.gd": "x\n"})
land(repo, "chore(tools): tracker", at(11), {"Tools/x.py": "x\n"})
commits = sprint_tracker.git_commits(repo, sprint_tracker.local_midnight(datetime.date(2026, 12, 12)))
check("both authored commits land in the window", len(commits) == 2, repr(commits))
check("...with the scope read from each subject",
      sorted(commit.scope for commit in commits) == ["hud", "tools"], repr(commits))
check("...and the Tools commit marked harness",
      sorted(commit.harness for commit in commits) == [False, True], repr(commits))

rebased = git(checkout("rebased"))
land(rebased, "feat(cards): old work", at(10, 0, 1), {"Scenes/Cards/old.gd": "x\n"},
     committer=at(10, 0, 13))
check("a commit authored before the window is dropped even though its committer date is inside",
      sprint_tracker.git_commits(
          rebased, sprint_tracker.local_midnight(datetime.date(2026, 12, 12))) == [])
land(rebased, "feat(cards): today", at(10, 0, 13), {"Scenes/Cards/new.gd": "y\n"},
     committer=at(10, 0, 1))
check("...and one authored inside it is kept even though its committer date is older",
      len(sprint_tracker.git_commits(
          rebased, sprint_tracker.local_midnight(datetime.date(2026, 12, 12)))) == 1)

merged = git(checkout("repo-merge"))
land(merged, "feat(cards): base", at(9), {"Scenes/Cards/a.gd": "x\n"})
home = branch(merged)
subprocess.run(["git", "-C", str(merged), "checkout", "-q", "-b", "side"], capture_output=True, check=False)
land(merged, "feat(cards): side", at(10), {"Scenes/Cards/b.gd": "y\n"})
subprocess.run(["git", "-C", str(merged), "checkout", "-q", home], capture_output=True, check=False)
subprocess.run(
    ["git", "-C", str(merged), "merge", "--no-ff", "-q", "-m", "Merge branch side", "side"],
    capture_output=True, check=False,
)
merged_commits = sprint_tracker.git_commits(
    merged, sprint_tracker.local_midnight(datetime.date(2026, 12, 12))
)
check("a merge commit is not counted as a day of work", len(merged_commits) == 2, repr(merged_commits))

full = git(checkout("full"))
roadmap(full)
land(full, "feat(cards): entrance", at(10), {"Scenes/Cards/x.gd": "x\n"})
land(full, "feat(items): socket", at(11), {"Scenes/Cards/y.gd": "y\n"})
remember(full, "land it")
full_store, _second = session("full", marked([human(at(10))], full))
store(full_store)

real_now = sprint_tracker.now_local
sprint_tracker.now_local = lambda: at(21)
try:
    snapshot = sprint_tracker.snapshot_of(full, sprint_tracker.load_state(full), at(21))
    check("the sprint collects its commits", snapshot.sprint_commits == 2, repr(snapshot.sprint_commits))
    check("...and claims the roadmap", snapshot.roadmap_present is True)
    check("...and reads today's goal out of the state file",
          snapshot.today.goal == "land it", repr(snapshot.today))
    check("...and measures today", snapshot.hours_today >= 0.5, repr(snapshot.hours_today))
    check("...and lands the hour on the product, not the harness",
          snapshot.usage.product > 0.0, repr(snapshot.usage))
    check("...and names the active milestone",
          snapshot.milestone is not None and snapshot.milestone.title.startswith("M1"))

    code, out, _err = run_cli("--json", "--root", str(full))
    try:
        payload = json.loads(out)
    except json.JSONDecodeError:
        payload = {}
    check("--json is parseable and carries today's goal",
          code == 0 and payload.get("goal", {}).get("text") == "land it", out[:200])
    check("...and the verdict list", isinstance(payload.get("verdicts"), list))

    code, out, _err = run_cli("--root", str(full))
    check("the dashboard prints the goal and the caps",
          code == 0 and "cap 8.5" in out and "land it" in out, out[:300])
    code, out, _err = run_cli("--retro", "--root", str(full))
    check("--retro reads the sprint back", code == 0 and "retro Sprint 1" in out, out[:120])

    quiet_root = git(checkout("quiet"))
    roadmap(quiet_root, FAR_TEXT)
    remember(quiet_root, "one small thing")
    land(quiet_root, "feat(cards): one", at(9), {"Scenes/Cards/q.gd": "x\n"})
    code, out, _err = run_cli("--live", "--root", str(quiet_root))
    check("a healthy live card says nothing", code == 0 and out.strip() == "", out)

    stale_root = git(checkout("stale-live"))
    roadmap(stale_root, FAR_TEXT)
    remember(stale_root, "yesterday's goal", "2026-12-12")
    land(stale_root, "feat(cards): one", at(9), {"Scenes/Cards/q.gd": "x\n"})
    code, out, _err = run_cli("--live", "--root", str(stale_root))
    check("...but yesterday's goal still asks for today's", code == 0 and "goal:" in out, out)

    writable = checkout("writable")
    code, out, _err = run_cli("--set-day", "ship the guard", "--stretch", "~ tooltip pass",
                               "--root", str(writable))
    saved = json.loads((writable / "reports/sprint_state.json").read_text(encoding="utf-8"))
    check("--set-day writes today's goal to the state file",
          code == 0 and saved["goals"]["2026-12-13"]["goal"] == "ship the guard"
          and saved["today"]["goal"] == "ship the guard", out)
    card_path = writable / "reports/sprint_summary.json"
    check("--set-day republishes the board card, so a stale goal cannot linger there",
          card_path.is_file()
          and json.loads(card_path.read_text(encoding="utf-8"))["goal"]["text"] == "ship the guard",
          repr(card_path))
    check("...and never writes the committed plan", not (writable / "ROADMAP.md").exists())
    code, out, _err = run_cli("--root", str(writable))
    check("...and the dashboard prints the goal with its stretch beside it",
          code == 0 and "ship the guard" in out and "~ tooltip pass" in out, out[:400])
    code, _out, _err = run_cli("--day-done", "--root", str(writable))
    saved = json.loads((writable / "reports/sprint_state.json").read_text(encoding="utf-8"))
    check("--day-done flips the goal to won",
          code == 0 and saved["goals"]["2026-12-13"]["done"] is True
          and saved["today"]["done"] is True, saved)
    check("...and --day-done republishes the card as won",
          json.loads(card_path.read_text(encoding="utf-8"))["goal"]["done"] is True,
          repr(card_path))
    code, _out, _err = run_cli("--day-undone", "--root", str(writable))
    saved = json.loads((writable / "reports/sprint_state.json").read_text(encoding="utf-8"))
    check("--day-undone reopens the goal the board's Won toggle unchecked",
          code == 0 and saved["goals"]["2026-12-13"]["done"] is False
          and saved["today"]["done"] is False, saved)
    check("...and republishes the card as open",
          json.loads(card_path.read_text(encoding="utf-8"))["goal"]["done"] is False,
          repr(card_path))
    code, _out, _err = run_cli("--set-day", "ship the guard", "--root", str(writable))
    saved = json.loads((writable / "reports/sprint_state.json").read_text(encoding="utf-8"))
    check("a goal edit that omits --stretch keeps the day's stretch",
          code == 0 and saved["goals"]["2026-12-13"]["stretch"] == "~ tooltip pass", saved)
    code, _out, _err = run_cli("--set-day=- leading dash", "--root", str(writable))
    saved = json.loads((writable / "reports/sprint_state.json").read_text(encoding="utf-8"))
    check("a goal that opens with a dash is still one argument",
          code == 0 and saved["goals"]["2026-12-13"]["goal"] == "- leading dash", saved)

    next_root = checkout("tomorrow")
    code, _out, _err = run_cli("--set-day", "next bet", "--tomorrow", "--stretch", "~ tooltip pass",
                               "--root", str(next_root))
    saved = json.loads((next_root / "reports/sprint_state.json").read_text(encoding="utf-8"))
    check("--set-day --tomorrow dates the goal to the next workday",
          code == 0 and saved["goals"]["2026-12-14"]["goal"] == "next bet"
          and saved["goals"]["2026-12-14"]["stretch"] == "~ tooltip pass", saved)
    check("...without writing the legacy slot for a day that has not happened",
          "today" not in saved, saved)
    code, _out, err = run_cli("--day-done", "--root", str(next_root))
    check("...and --day-done refuses when only tomorrow's goal is queued",
          code == 1 and "empty" in err, err)

    quiet_again = checkout("goals-quiet")
    roadmap(quiet_again, FAR_TEXT)
    land(quiet_again, "feat(cards): one", at(9), {"Scenes/Cards/q.gd": "x\n"})
    run_cli("--set-day", "the one outcome", "--root", str(quiet_again))
    run_cli("--day-done", "--root", str(quiet_again))
    run_cli("--set-day", "tomorrow's outcome", "--tomorrow", "--root", str(quiet_again))
    code, out, _err = run_cli("--live", "--root", str(quiet_again))
    check("the 22:30 note for tomorrow keeps a healthy day silent",
          code == 0 and out.strip() == "", out)
finally:
    sprint_tracker.now_local = real_now
    restore()

stale = checkout("stale-goal")
remember(stale, "old goal", "2026-12-12")
code, _out, err = run_cli("--day-done", "--root", str(stale))
check("--day-done refuses a goal dated yesterday", code == 1 and "empty" in err, err)
code, _out, err = run_cli("--day-undone", "--root", str(stale))
check("--day-undone refuses when today's goal is empty", code == 1 and "empty" in err, err)

good = checkout("check-good")
roadmap(good)
check("--check passes the shipped plan", run_cli("--check", "--root", str(good))[0] == 0)

targetless = checkout("check-target")
roadmap(targetless, ROADMAP_TEXT.replace("- target: 2026-12-20\n", ""))
code, out, _err = run_cli("--check", "--root", str(targetless))
check("--check refuses a milestone with no date", code == 1 and "target" in out, out)

betless = checkout("check-bets")
roadmap(betless, ROADMAP_TEXT.replace(
    "- [10h] cards: hand-card entrance and merge\n- [~4h] items: socket polish", "- hand cards next"))
code, out, _err = run_cli("--check", "--root", str(betless))
check("--check refuses a sprint with no bets", code == 1 and "## Bets" in out, out)

startless = checkout("check-start")
roadmap(startless, ROADMAP_TEXT.replace("- start: 2026-12-11\n", ""))
code, out, _err = run_cli("--check", "--root", str(startless))
check("--check refuses a sprint with no start", code == 1 and "start" in out, out)

legacy_root = checkout("check-legacy")
roadmap(legacy_root, ROADMAP_TEXT + "\n## Today\n\n- date: 2026-12-13\n- goal: old home\n")
code, out, _err = run_cli("--check", "--root", str(legacy_root))
check("--check refuses the old committed `## Today` section",
      code == 1 and "sprint_state.json" in out, out)

store(cache_store)
real_atomic_write = sprint_tracker.write_atomic
blocked_writes = {"n": 0}


def refused_write(path, text):
    blocked_writes["n"] += 1
    raise OSError("held open")


sprint_tracker.write_atomic = refused_write
try:
    survived = sprint_tracker.human_times(
        cache_checkout, sprint_tracker.local_midnight(datetime.date(2026, 12, 1))
    )
    check("a cache the reader cannot write costs a re-parse, not the card",
          blocked_writes["n"] == 1
          and [moment.strftime("%H:%M") for moment in survived] == ["10:00"], repr(survived))
finally:
    sprint_tracker.write_atomic = real_atomic_write
    restore()

negative_checkout = checkout("negative-cache")
elsewhere = checkout("someone-elses")
negative_store, _negative = session(
    "negative-cache", marked([human(at(10))], negative_checkout),
)
other_folder = negative_store / "9someone"
other_folder.mkdir(parents=True, exist_ok=True)
(other_folder / "someone.messages.json").write_text(
    json.dumps({"version": 1, "messages": marked([human(at(10))], elsewhere)}),
    encoding="utf-8",
)
reads = {"n": 0}


def counted_again(path, tokens, checkout=None):
    reads["n"] += 1
    return real_turns(path, tokens, checkout)


store(negative_store)
sprint_tracker.session_turns = counted_again
try:
    first = sprint_tracker.human_times(
        negative_checkout, sprint_tracker.local_midnight(datetime.date(2026, 12, 1))
    )
    cold = reads["n"]
    second = sprint_tracker.human_times(
        negative_checkout, sprint_tracker.local_midnight(datetime.date(2026, 12, 1))
    )
    check("a file naming another checkout is cached as empty, so it is read once, not every run",
          cold == 2 and reads["n"] == 2 and second == first, f"{cold} then {reads['n']}")
finally:
    sprint_tracker.session_turns = real_turns
    restore()

LONG_TEXT = ROADMAP_TEXT.replace("- start: 2026-12-11", "- start: 2026-11-23").replace(
    "- length: 7 days", "- length: 21 days")
long_root = git(checkout("long-sprint"))
roadmap(long_root, LONG_TEXT)
land(long_root, "feat(cards): first week",
     datetime.datetime(2026, 11, 25, 10, 0).astimezone(), {"Scenes/Cards/l1.gd": "x\n"})
land(long_root, "feat(cards): today", at(10), {"Scenes/Cards/l2.gd": "y\n"})
store(EMPTY_STORE)
try:
    long_snap = sprint_tracker.snapshot_of(long_root, sprint_tracker.load_state(long_root), at(21))
finally:
    restore()
check("a sprint longer than the streak window still counts its first day's commits",
      long_snap.sprint_commits == 2, repr(long_snap.sprint_commits))
check("...and counts its first day as active even past the 14-day streak window",
      long_snap.active_days == 2, repr(long_snap.active_days))

after_root = git(checkout("post-sprint"))
roadmap(after_root)
land(after_root, "feat(cards): cooldown work", at(10, 0, 18), {"Scenes/Cards/p.gd": "x\n"})
after_store, _after = session("post-sprint", marked([human(at(10, 30, 18))], after_root))
store(after_store)
try:
    after_snap = sprint_tracker.snapshot_of(
        after_root, sprint_tracker.load_state(after_root), at(15, 0, 18)
    )
finally:
    restore()
check("a cooldown day still measures today's work, even past the sprint end",
      after_snap.hours_today > 0.4 and after_snap.sprint_commits == 0, repr(after_snap.hours_today))
check("...without billing it to a bet or the sprint",
      after_snap.sprint_hours == 0.0 and after_snap.usage.commits == 0, repr(after_snap.usage))
check("...and the dashboard names the distance, not `day 8/7`",
      "ended 1d ago" in sprint_tracker.render_dashboard(after_snap))

early_root = git(checkout("pre-sprint"))
roadmap(early_root, ROADMAP_TEXT.replace("- start: 2026-12-11", "- start: 2026-12-21"))
land(early_root, "feat(cards): plan the bets", at(11, 0, 18), {"Scenes/Cards/s.gd": "x\n"})
early_store, early_file = session("pre-sprint", marked([human(at(11, 20, 18))], early_root))
written = at(15, 0, 18).timestamp()
os.utime(early_file, (written, written))
store(early_store)
try:
    early_snap = sprint_tracker.snapshot_of(
        early_root, sprint_tracker.load_state(early_root), at(15, 0, 18)
    )
finally:
    restore()
check("a sprint that starts next week does not blank today's hours",
      early_snap.hours_today > 0.4 and early_snap.sprint_commits == 0, repr(early_snap.hours_today))
check("...and the dashboard says when it starts, not `day 1/7`",
      "starts in 3d" in sprint_tracker.render_dashboard(early_snap))

plain = checkout("no-writes")
store(EMPTY_STORE)
try:
    code, _out, _err = run_cli("--json", "--root", str(plain))
finally:
    restore()
check("a read-only question does not grow a scratch checkout's reports/",
      code == 0 and not (plain / "reports").exists())

badbet = checkout("check-bad-bet")
roadmap(badbet, ROADMAP_TEXT.replace("- [~4h] items: socket polish", "- items: socket polish"))
code, out, _err = run_cli("--check", "--root", str(badbet))
check("--check refuses a bet bullet the grammar cannot read",
      code == 1 and "bet bullet" in out, out)

zero_bet = checkout("check-zero-appetite")
roadmap(zero_bet, ROADMAP_TEXT.replace("- [~4h] items: socket polish", "- [0h] items: socket polish"))
code, out, _err = run_cli("--check", "--root", str(zero_bet))
check("--check refuses a zero appetite", code == 1 and "more than 0h" in out, out)

shared = checkout("check-shared-scope")
roadmap(shared, ROADMAP_TEXT.replace("- [~4h] items: socket polish", "- [~4h] cards: second cards bet"))
code, out, _err = run_cli("--check", "--root", str(shared))
check("--check refuses a scope two bets would bill", code == 1 and "already billed" in out, out)

code, out, _err = run_cli("--check", "--root", str(checkout("check-absent")))
check("--check refuses a missing roadmap", code == 1 and "no ROADMAP.md" in out, out)

init_root = checkout("init")
code, _out, _err = run_cli("--init", "--daily-cap", "7.5", "--quiet", "23:00-07:30",
                           "--root", str(init_root))
saved = json.loads((init_root / "reports/sprint_state.json").read_text(encoding="utf-8"))
check("--init writes the tuned ceilings",
      code == 0 and saved["daily_cap"] == 7.5 and saved["quiet"] == ["23:00", "07:30"], repr(saved))
check("...and republishes the board card with the new cap, like --set-day",
      json.loads((init_root / "reports/sprint_summary.json").read_text(encoding="utf-8"))
      ["hours"]["daily_cap"] == 7.5, repr(init_root))
code, _out, _err = run_cli("--init", "--quiet", "23:00", "--root", str(init_root))
check("...and refuses a window it cannot read", code == 2)
code, _out, err = run_cli("--init", "--daily-cap", "0", "--root", str(init_root))
check("--init refuses a zero daily cap", code == 2 and "positive" in err, err)
code, _out, err = run_cli("--init", "--crunch", "4", "--root", str(init_root))
check("--init refuses a crunch below the daily cap", code == 2 and "--daily-cap" in err, err)

code, _out, err = run_cli("--stretch", "~ tooltip", "--root", str(init_root))
check("--stretch without --set-day refuses, instead of silently printing the card",
      code == 2 and "--set-day" in err, err)
code, _out, err = run_cli("--tomorrow", "--root", str(init_root))
check("--tomorrow without --set-day refuses too", code == 2 and "--set-day" in err, err)
code, _out, err = run_cli("--daily-cap", "7", "--root", str(init_root))
check("--daily-cap without --init refuses, so a typo cannot look applied",
      code == 2 and "--init" in err, err)

check("the sprint's first read window starts at the rollover hour, not midnight",
      sprint_tracker.workday_start(datetime.date(2026, 12, 11), 4) == at(4, 0, 11))

closed = dict(sprint_hours=41.0, commit_count=20, harness_commits=12, bets=[cards],
              spent={"hand cards": 11.0}, goal=(None, "", False))
inside_window = lines_of(made(**closed))
outside_window = lines_of(made(workday=datetime.date(2026, 12, 18), **closed))
check("a closed sprint's ceiling, appetite and drift stay off the live card",
      all(tag in inside_window for tag in ("sprint:", "drift:", "appetite:"))
      and not any(tag in outside_window for tag in ("sprint:", "drift:", "appetite:")),
      outside_window)
check("...while --retro still reports them as that sprint's history",
      "drift:" in sprint_tracker.render_retro(made(workday=datetime.date(2026, 12, 18), **closed))
      and "over appetite" in sprint_tracker.render_retro(
          made(workday=datetime.date(2026, 12, 18), **closed)))

phantom_root = git(checkout("start-eve"))
roadmap(phantom_root)
phantom_store, _phantom = session(
    "start-eve", marked([human(at(1, 0, 11)), human(at(2, 0, 11)), human(at(10, 0, 11))],
                        phantom_root),
)
store(phantom_store)
try:
    phantom = sprint_tracker.snapshot_of(
        phantom_root, sprint_tracker.load_state(phantom_root), at(15, 0, 12)
    )
finally:
    restore()
check("turns before the sprint's first rollover stay with the evening before it",
      datetime.date(2026, 12, 10) not in phantom.hours_by_day, repr(sorted(phantom.hours_by_day)))
check("...and the sprint's first workday still measures its own hours",
      abs(phantom.hours_by_day.get(datetime.date(2026, 12, 11), 0.0) - 0.25) < 0.01,
      repr(phantom.hours_by_day))

sided = git(checkout("side-branch"))
land(sided, "feat(cards): home", at(10), {"Scenes/Cards/a.gd": "x\n"})
side_home = branch(sided)
subprocess.run(["git", "-C", str(sided), "checkout", "-q", "-b", "side"], capture_output=True,
               check=False)
land(sided, "feat(cards): parked", at(11), {"Scenes/Cards/b.gd": "y\n"})
subprocess.run(["git", "-C", str(sided), "checkout", "-q", side_home], capture_output=True,
               check=False)
check("a commit parked on another local branch is still this sprint's work",
      len(sprint_tracker.git_commits(
          sided, sprint_tracker.local_midnight(datetime.date(2026, 12, 12)))) == 2,
      repr(sprint_tracker.git_commits(
          sided, sprint_tracker.local_midnight(datetime.date(2026, 12, 12)))))

detached = git(checkout("detached-head"))
land(detached, "feat(cards): home", at(10), {"Scenes/Cards/a.gd": "x\n"})
subprocess.run(["git", "-C", str(detached), "checkout", "-q", "--detach", "HEAD"],
               capture_output=True, check=False)
land(detached, "feat(cards): on the detached checkout", at(11), {"Scenes/Cards/b.gd": "y\n"})
detached_commits = sprint_tracker.git_commits(
    detached, sprint_tracker.local_midnight(datetime.date(2026, 12, 12)))
check("a commit written on a detached HEAD (a Kanban worktree) is read too",
      len(detached_commits) == 2, repr(detached_commits))

check("a bet a hundredth over appetite does not print `10.0h / 10.0h`",
      "appetite:" not in lines_of(made(bets=[cards], spent={"hand cards": 10.02})))
check("...while a tenth over does, and the retro agrees with the verdict",
      "appetite:" in lines_of(made(bets=[cards], spent={"hand cards": 10.06}))
      and "over appetite" in sprint_tracker.render_retro(
          made(bets=[cards], spent={"hand cards": 10.06})))

code, _out, err = run_cli("--live", "--json", "--root", str(init_root))
check("two modes in one run refuse instead of silently dropping one", code == 2, err)
code, _out, err = run_cli("--set-day", "x", "--day-done", "--root", str(init_root))
check("...and a goal write combined with --day-done refuses the same way", code == 2, err)
code, _out, err = run_cli("--set-day", "   ", "--root", str(init_root))
check("--set-day with a blank goal refuses, instead of printing the dashboard",
      code == 2 and "blank" in err, err)
code, _out, err = run_cli("--init", "--rollover", "99", "--root", str(init_root))
check("--init refuses an hour the clock does not have", code == 2 and "0 to 23" in err, err)
check("...and writes nothing when it refuses",
      json.loads((init_root / "reports/sprint_state.json").read_text(encoding="utf-8"))["rollover_hour"]
      == 4)

short_sprint = checkout("check-length")
roadmap(short_sprint, ROADMAP_TEXT.replace("- length: 7 days", "- length: 0 days"))
code, out, _err = run_cli("--check", "--root", str(short_sprint))
check("--check refuses a sprint with no days in it", code == 1 and "length" in out, out)
store(EMPTY_STORE)
try:
    zero_span = sprint_tracker.snapshot_of(
        short_sprint, sprint_tracker.default_state(), at(10, 0, 11))
finally:
    restore()
zero_card = sprint_tracker.render_dashboard(zero_span)
check("a `length: 0` typo renders one day, never `day 1/0`",
      "day 1/1" in zero_card and "of 1 sprint day(s)" in zero_card and "day 1/0" not in zero_card,
      zero_card)
check("...and its JSON reports the same one-day window",
      '"days": 1' in sprint_tracker.snapshot_json(zero_span))



# The board is the task plan.
board_root = checkout("board-plan")
board_root.joinpath("ROADMAP.md").write_text(
    ROADMAP_TEXT.split("## Bets")[0], encoding="utf-8")
board = {
    "categories": [{"uuid": "c1", "title": "Task", "color": "569eff"}],
    "stages": [
        {"uuid": "s1", "title": "Backend", "tasks": ["t21", "t22"]},
        {"uuid": "s2", "title": "Shipped", "tasks": ["t23"], "is_done": True},
    ],
    "tasks": [
        {"uuid": "t21", "title": "connect the board", "code": 21, "in_sprint": True,
         "appetite_hours": 6.0, "created_at": "2026-12-05T00:00:00",
         "scopes": ["kanban", "sprint"], "steps": [
             {"details": "read", "done": True}, {"details": "write", "done": False}],
         "attachments": [{"path": "kanban_media/a.png", "kind": "image", "caption": ""}]},
        {"uuid": "t22", "title": "fix the kanban", "code": 22, "in_sprint": True,
         "appetite_hours": 0.0, "created_at": "2026-12-05T00:00:00",
         "scopes": ["kanban"], "steps": []},
        {"uuid": "t23", "title": "shipped task", "code": 23, "in_sprint": True,
         "appetite_hours": 2.0, "created_at": "2026-12-05T00:00:00",
         "scopes": [], "steps": []},
    ],
    "layout": {"columns": [["s1"], ["s2"]]},
}
board_root.joinpath("kanban_tasks_data.kanban").write_text(
    json.dumps(board, indent="\t"), encoding="utf-8")
parsed_tasks = sprint_tracker.parse_board_tasks(
    sprint_tracker.board_path(board_root))
check("the board is read as the sprint's tasks",
      [(task.code, task.sprint, task.done) for task in parsed_tasks]
      == [(21, True, False), (22, True, False), (23, True, True)], repr(parsed_tasks))
check("...with the steps, appetite and media the tracker bills and reports",
      parsed_tasks[0].steps_done == 1 and parsed_tasks[0].steps_total == 2
      and parsed_tasks[0].appetite == 6.0 and parsed_tasks[0].attachments == 1,
      repr(parsed_tasks[0]))
check("...and a column whose title closes a task is read as done",
      parsed_tasks[2].done is True, repr(parsed_tasks[2]))

code_commit = sprint_tracker.Commit(
    at(10, 30), "feat(kanban): wire the board (#21)", "kanban", True,
    ("Tools/kanban_board.py",), sprint_tracker.commit_task_code("wire the board (#21)"))
check("a commit subject names its task handle",
      sprint_tracker.commit_task_code("feat(kanban): wire the board (#21)") == 21
      and sprint_tracker.commit_task_code("fix(kanban): no handle") is None)
board_usage = sprint_tracker.attribute([(at(10), at(12))], [code_commit], [], parsed_tasks)
check("a commit that names #21 is billed to task 21, not to its scope",
      abs(board_usage.tasks.get(21, 0.0) - 2.0) < 0.01 and 22 not in board_usage.tasks,
      repr(board_usage.tasks))

pr_commit = sprint_tracker.Commit(
    at(10, 30), "feat(kanban): land #202 for the sprint (#21)", "kanban", True,
    ("Tools/kanban_board.py",),
    sprint_tracker.commit_task_code("feat(kanban): land #202 for the sprint (#21)"))
pr_usage = sprint_tracker.attribute([(at(10), at(12))], [pr_commit], [], parsed_tasks)
check("a PR number beside a task handle bills the task, never the PR",
      abs(pr_usage.tasks.get(21, 0.0) - 2.0) < 0.01 and 202 not in pr_usage.tasks,
      repr(pr_usage.tasks))

scope_commit = sprint_tracker.Commit(
    at(10, 30), "feat(kanban): shared scope", "kanban", True, ("Tools/x.py",))
shared_usage = sprint_tracker.attribute([(at(10), at(12))], [scope_commit], [], parsed_tasks)
check("a scope two sprint tasks share splits the hour evenly, never one task taking all",
      abs(shared_usage.tasks.get(21, 0.0) - 1.0) < 0.01
      and abs(shared_usage.tasks.get(22, 0.0) - 1.0) < 0.01, repr(shared_usage.tasks))

early_commit = sprint_tracker.Commit(
    at(10, 30, 1), "chore(kanban): before the task existed", "kanban", True, ("Tools/x.py",))
early_usage = sprint_tracker.attribute([(at(10, 1), at(11, 1))], [early_commit], [], parsed_tasks)
check("a scope commit authored before the task existed is not billed to it",
      early_usage.tasks == {}, repr(early_usage.tasks))

no_bets = sprint_tracker.parse_roadmap(board_root / "ROADMAP.md")
check("a sprint with board tasks needs no `## Bets` line",
      sprint_tracker.roadmap_problems(no_bets, len(parsed_tasks)) == [],
      repr(sprint_tracker.roadmap_problems(no_bets, len(parsed_tasks))))
check("...while a sprint with neither is still refused",
      any("no plan" in problem
          for problem in sprint_tracker.roadmap_problems(no_bets, 0)),
      repr(sprint_tracker.roadmap_problems(no_bets, 0)))

board_card = made(bets=[], spent={})
board_card.board_tasks = parsed_tasks
board_card.usage.tasks = {21: 7.0, 22: 0.5, 23: 2.0}
board_card.usage.bets = {}
dashboard = sprint_tracker.render_dashboard(board_card)
check("the dashboard prints sprint progress against the board",
      "1/3 sprint task(s) done" in dashboard and "#21" in dashboard
      and "7.0h / 6.0h" in dashboard, dashboard)
check("...and a task past its appetite is a plan finding",
      any(line.startswith("task: #21") and "over its appetite" in line
          for line in sprint_tracker.pace_lines(board_card)),
      repr(sprint_tracker.pace_lines(board_card)))
check("...and the JSON carries the board block a HUD reads",
      '"total": 3' in sprint_tracker.snapshot_json(board_card)
      and '"done": 1' in sprint_tracker.snapshot_json(board_card),
      sprint_tracker.snapshot_json(board_card)[-400:])

summary_root = checkout("summary-writes")
sprint_tracker.write_sprint_summary(summary_root, board_card)
check("a scratch checkout with no reports/ is not made to grow one",
      not (summary_root / "reports").exists())
summary_root.joinpath("reports").mkdir()
sprint_tracker.write_sprint_summary(summary_root, board_card)
summary_path = summary_root / "reports/sprint_summary.json"
check("...but an existing reports/ receives the board card",
      summary_path.is_file() and '"total": 3' in summary_path.read_text(encoding="utf-8"),
      repr(summary_path))


failed = [name for name, passed, _detail in results if not passed]

for name, passed, detail in results:
    print(f"{'ok  ' if passed else 'FAIL'} {name}")
    if not passed and detail:
        print(f"     {detail}")
print(f"\n{len(results) - len(failed)}/{len(results)} passed")
raise SystemExit(1 if failed else 0)







