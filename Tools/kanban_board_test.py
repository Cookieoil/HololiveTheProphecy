#!/usr/bin/env python3
"""Regression suite for Tools/kanban_board.py - the writer an agent shares with the Godot plugin.

    python Tools/kanban_board_test.py

Why this exists: two programs write the same file. The plugin saves it with
`JSON.stringify(data, "\\t", false)` and a human edits it through the board; this tool edits it
from a shell. The failure modes that matter are the ones neither program sees: a second task
minted with a used `#code` (the handle an agent is told to trust), a formatting difference that
turns one edit into a whole-file diff, a media copy that lands where the editor imports it and
the export plugin ships it, and a refusal that prints a traceback instead of naming the code.
Each case below is one of those directions.
"""

from __future__ import annotations

import atexit
import contextlib
import datetime
import io
import json
import pathlib
import shutil
import tempfile

import kanban_board
import sprint_tracker

WORK = pathlib.Path(tempfile.mkdtemp(prefix="kanban-board-test-"))
atexit.register(shutil.rmtree, WORK, True)
results: list[tuple[str, bool, str]] = []

# A 1x1 transparent PNG, so the media path is exercised without an image dependency.
PNG = bytes.fromhex(
    "89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c489"
    "0000000d4944415478da63fcffff3f0300050001a5f645400000000049454e44ae426082"
)


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def fresh(name: str) -> pathlib.Path:
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    return root


def make_board() -> dict:
    return {
        "categories": [{"uuid": "c1", "title": "Task", "color": "569eff"}],
        "stages": [
            {"uuid": "s1", "title": "Backend", "tasks": []},
            {"uuid": "s2", "title": "Frontend", "tasks": []},
            {"uuid": "s3", "title": "Done", "tasks": [], "is_done": True},
        ],
        "tasks": [],
        "layout": {"columns": [["s1"], ["s2"], ["s3"]]},
    }


def seed(board: dict, handle: int, title: str, stage_uuid: str, sprint: bool = False) -> str:
    task_uuid = f"t{handle}"
    board["tasks"].append({
        "title": title, "description": "", "category": "c1", "steps": [],
        "code": handle, "in_sprint": sprint, "appetite_hours": 0.0,
        "scopes": [], "attachments": [], "uuid": task_uuid,
    })
    for stage in board["stages"]:
        if stage["uuid"] == stage_uuid:
            stage["tasks"].append(task_uuid)
    return task_uuid


def write(root: pathlib.Path, board: dict) -> pathlib.Path:
    path = root / kanban_board.BOARD_NAME
    path.write_text(kanban_board.dump_board(board), encoding="utf-8")
    return path


def run(arguments: list[str]) -> tuple[int, str, str]:
    out, err = io.StringIO(), io.StringIO()
    try:
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = kanban_board.main(list(arguments))
    except SystemExit as refusal:
        code = int(refusal.code) if isinstance(refusal.code, int) else 0
    return code, out.getvalue(), err.getvalue()


# Codes are the handle every caller uses.
legacy = make_board()
seed(legacy, 0, "no code yet", "s1")
seed(legacy, 0, "also none", "s2")
root = fresh("legacy")
write(root, legacy)
rows = kanban_board.task_rows(kanban_board.load_board(root / kanban_board.BOARD_NAME))
check("a legacy board reads with positional codes", [row["code"] for row in rows] == [1, 2],
      repr([row["code"] for row in rows]))

duplicate = make_board()
seed(duplicate, 5, "first", "s1")
seed(duplicate, 5, "second", "s2")
code_map = kanban_board.normalize_codes(duplicate)
check("a duplicated code is repaired instead of trusted", sorted(code_map) == [5, 6],
      repr(sorted(code_map)))
check("...and next_code only moves forward", duplicate["next_code"] == 7,
      repr(duplicate.get("next_code")))

added_root = fresh("added")
board = make_board()
seed(board, 3, "existing", "s1")
board["next_code"] = 4
write(added_root, board)
code, out, err = run(["--root", str(added_root), "add", "--title", "new one",
                      "--stage", "frontend", "--sprint", "--appetite", "4", "--scopes", "cards,hud"])
saved = (added_root / kanban_board.BOARD_NAME).read_text(encoding="utf-8")
reloaded = json.loads(saved)
merged = [task for task in reloaded["tasks"] if task["title"] == "new one"]
check("add mints the stored next_code, never a used one",
      code == 0 and merged and merged[0]["code"] == 4, out + err)
check("...and advances the counter", reloaded.get("next_code") == 5, repr(reloaded.get("next_code")))
check("...stamping when it was created, so scopes cannot bill earlier work",
      bool(merged) and isinstance(merged[0].get("created_at"), str)
      and bool(merged[0]["created_at"]), repr(merged))
check("...carrying the sprint fields the tracker reads",
      bool(merged) and merged[0]["in_sprint"] is True and merged[0]["appetite_hours"] == 4.0
      and merged[0]["scopes"] == ["cards", "hud"], repr(merged))
check("...and writes Godot's tab-indented JSON without a trailing newline",
      "\t" in saved and not saved.endswith("\n") and "\r" not in saved, repr(saved[:40]))

frontend = [stage for stage in reloaded["stages"] if stage["title"] == "Frontend"][0]
check("...placed in the stage it named", merged[0]["uuid"] in frontend["tasks"], repr(frontend))


# Update, steps and move.
update_root = fresh("update")
board = make_board()
seed(board, 7, "step me", "s1", sprint=True)
write(update_root, board)
code, out, err = run(["--root", str(update_root), "update", "7", "--add-step", "draft",
                      "--check-step", "1", "--title", "renamed", "--no-sprint"])
updated = json.loads((update_root / kanban_board.BOARD_NAME).read_text(encoding="utf-8"))
task = updated["tasks"][0]
check("update edits the named task", code == 0 and task["title"] == "renamed", out + err)
check("...flips the sprint flag off", task["in_sprint"] is False, repr(task))
check("...and marks the step it was told to", task["steps"][0]["done"] is True, repr(task["steps"]))

code, out, err = run(["--root", str(update_root), "update", "7", "--check-step", "9"])
check("a step index past the list is refused by name",
      code == 1 and "1 step(s)" in err, out + err)

move_root = fresh("move")
board = make_board()
seed(board, 1, "a", "s1")
seed(board, 2, "b", "s1")
write(move_root, board)
code, out, err = run(["--root", str(move_root), "move", "2", "--stage", "Done", "--index", "0"])
moved = json.loads((move_root / kanban_board.BOARD_NAME).read_text(encoding="utf-8"))
done_stage = [stage for stage in moved["stages"] if stage["title"] == "Done"][0]
backend = [stage for stage in moved["stages"] if stage["title"] == "Backend"][0]
check("move erases the task from its old column", code == 0 and "t2" not in backend["tasks"],
      out + err + repr(backend))
check("...and inserts it where it was told", done_stage["tasks"] == ["t2"], repr(done_stage))

# Resolution and refusals.
resolve_root = fresh("resolve")
board = make_board()
seed(board, 21, "resolvable", "s2")
write(resolve_root, board)
for handle in ("#21", "21", "#021"):
    code, out, err = run(["--root", str(resolve_root), "show", handle])
    check(f"`{handle}` resolves to the same task", code == 0 and "resolvable" in out, out + err)
code, out, err = run(["--root", str(resolve_root), "show", "#404"])
check("an unknown code is refused with the real codes, not a traceback",
      code == 1 and "#404" in err and "#21" in err, out + err)
missing_root = fresh("missing")
code, out, err = run(["--root", str(missing_root), "list"])
check("a missing board is refused by path", code == 1 and "no board file" in err, out + err)

# Media never ships.
media_root = fresh("media")
board = make_board()
seed(board, 5, "needs a reference", "s2", sprint=True)
write(media_root, board)
source = media_root / "ref.png"
source.write_bytes(PNG)
code, out, err = run(["--root", str(media_root), "attach", "5", str(source), "--caption", "look"])
media = media_root / kanban_board.MEDIA_NAME
guard = media / kanban_board.GUARD_NAME
attached = json.loads((media_root / kanban_board.BOARD_NAME).read_text(encoding="utf-8"))
attachments = attached["tasks"][0].get("attachments", [])
check("attach copies the media under kanban_media/", code == 0 and len(attachments) == 1,
      out + err + repr(attachments))
check("...guards the folder so the editor never imports it", guard.is_file(), repr(media))
copied = media_root / attachments[0]["path"] if attachments else media_root
check("...records an image kind and its caption",
      bool(attachments) and attachments[0]["kind"] == "image"
      and attachments[0]["caption"] == "look", repr(attachments))
code, out, err = run(["--root", str(media_root), "attach", "5", str(source), "--caption", "again"])
check("...and re-attaching the same bytes reuses one file, not a copy per click",
      code == 0 and len(list(media.glob("*.png"))) == 1, repr(list(media.iterdir())))

code, out, err = run(["--root", str(media_root), "inspect-media", "5"])
check("inspect-media prints an absolute path an image reader can open",
      code == 0 and str(copied) in out, out + err)
code, out, err = run(["--root", str(media_root), "inspect-media", "5", "--json"])
payload = json.loads(out) if out.strip().startswith("{") else {}
check("...and the JSON carries the same attachment", code == 0 and bool(payload.get("media")),
      out + err)

# List, sprint filter and stage.
list_root = fresh("list")
board = make_board()
seed(board, 1, "sprint task", "s1", sprint=True)
seed(board, 2, "someday", "s2")
seed(board, 3, "finished", "s3")
write(list_root, board)
code, out, err = run(["--root", str(list_root), "list", "--sprint"])
check("--sprint lists only the commitments", code == 0 and "sprint task" in out
      and "someday" not in out, out + err)
code, out, err = run(["--root", str(list_root), "list", "--stage", "done"])
check("--stage matches a column case-insensitively", code == 0 and "finished" in out
      and "sprint task" not in out, out + err)
rows = kanban_board.task_rows(kanban_board.load_board(list_root / kanban_board.BOARD_NAME))
check("a done column is read from is_done, not from its title alone",
      [row["done"] for row in rows] == [False, False, True], repr(rows))

renamed = make_board()
renamed["stages"][2]["title"] = "Shipped"
renamed["stages"][2]["is_done"] = False
check("a renamed legacy column still closes a task",
      kanban_board.is_done_stage(renamed["stages"][2]) is True, repr(renamed["stages"][2]))

# A task no stage holds is a real shape after an undo glitch, and it used to crash `--stage`.
orphan_root = fresh("orphan")
board = make_board()
seed(board, 1, "attached", "s1")
board["tasks"].append({"uuid": "lost", "title": "orphan", "steps": []})
write(orphan_root, board)
code, out, err = run(["--root", str(orphan_root), "list", "--stage", "backend"])
check("a task no stage holds does not crash `--stage`",
      code == 0 and "attached" in out, out + err)

check("scopes are stored lowercased and de-duplicated, the form the tracker compares",
      kanban_board.parse_scopes("Cards, HUD, cards") == ["cards", "hud"],
      repr(kanban_board.parse_scopes("Cards, HUD, cards")))

# The tracker skips a scope match before `created_at`, so a legacy task joining needs one.
legacy_sprint_root = fresh("legacy-sprint")
board = make_board()
seed(board, 9, "old task", "s1")
write(legacy_sprint_root, board)
code, out, err = run(["--root", str(legacy_sprint_root), "update", "9", "--sprint"])
stamped = json.loads((legacy_sprint_root / kanban_board.BOARD_NAME).read_text(encoding="utf-8"))
check("marking a legacy task in-sprint stamps created_at, so its scopes can bill",
      code == 0 and stamped["tasks"][0]["in_sprint"] is True
      and bool(stamped["tasks"][0].get("created_at")), out + err + repr(stamped["tasks"][0]))

# The media reader an agent trusts must not follow a path out of the folder the CLI owns.
outside_root = fresh("outside")
board = make_board()
seed(board, 6, "escaping", "s2")
board["tasks"][0]["attachments"] = [{"path": "../secret.txt", "kind": "file", "caption": ""}]
write(outside_root, board)
(outside_root / "secret.txt").write_text("not for a board reader", encoding="utf-8")
code, out, err = run(["--root", str(outside_root), "inspect-media", "6", "--json"])
payload = json.loads(out) if out.strip().startswith("{") else {}
entry = (payload.get("media") or [{}])[0]
check("inspect-media refuses a path outside kanban_media/",
      code == 0 and "outside" in str(entry.get("problem", "")) and "view" not in entry,
      out + err)

# A prefix check alone lets `kanban_media/../secret` through: containment is the resolved path.
prefix_root = fresh("prefix-escape")
board = make_board()
seed(board, 8, "prefixed", "s2")
board["tasks"][0]["attachments"] = [
    {"path": "kanban_media/../secret.txt", "kind": "file", "caption": ""}]
write(prefix_root, board)
(prefix_root / "secret.txt").write_text("not for a board reader", encoding="utf-8")
code, out, err = run(["--root", str(prefix_root), "inspect-media", "8", "--json"])
payload = json.loads(out) if out.strip().startswith("{") else {}
entry = (payload.get("media") or [{}])[0]
check("...including a `kanban_media/..` path that only passes a prefix check",
      code == 0 and "outside" in str(entry.get("problem", "")) and "view" not in entry,
      out + err)

# The ledger reads the same file, so it must answer the handles `list` prints and `update` takes.
parity_root = fresh("parity")
board = make_board()
board["tasks"].append({
    "uuid": "tlegacy", "title": "legacy", "description": "", "category": "c1",
    "steps": [], "in_sprint": True,
})
board["stages"][0]["tasks"].append("tlegacy")
seed(board, 5, "explicit", "s1", sprint=True)
board["next_code"] = 10
write(parity_root, board)
board_file = parity_root / kanban_board.BOARD_NAME
published = sorted(row["code"] for row in kanban_board.task_rows(kanban_board.load_board(board_file)))
ledger = sorted(task.code for task in sprint_tracker.parse_board_tasks(board_file))
check("a legacy task is published under the handle a write would persist",
      published == ledger == [5, 10], f"cli {published} ledger {ledger}")
code, out, err = run(["--root", str(parity_root), "update", "10", "--title", "renamed"])
check("...so `update` accepts the handle `list` just printed", code == 0, out + err)

# An appetite is hours to spend, and a negative one is a typo the UI would clamp to zero.
refused_root = fresh("appetite")
board = make_board()
seed(board, 1, "tiny", "s1")
write(refused_root, board)
code, out, err = run(["--root", str(refused_root), "update", "1", "--appetite", "-5"])
check("a negative appetite is refused instead of written as a number",
      code == 1 and "negative" in err, out + err)
code, out, err = run(["--root", str(refused_root), "add", "--title", "x", "--appetite", "-1"])
check("...by `add` as well", code == 1 and "negative" in err, out + err)

check("...and a stamp is written in UTC, the format the Godot writer emits",
      str(stamped["tasks"][0].get("created_at", "")).endswith("+00:00"),
      repr(stamped["tasks"][0].get("created_at")))

# `NaN`/`Infinity` are tokens Godot's parser refuses for the whole file, so neither may land.
for literal in ("nan", "inf", "-inf"):
    code, out, err = run(["--root", str(refused_root), "update", "1", f"--appetite={literal}"])
    check(f"a `{literal}` appetite is refused before it can be written",
          code == 1 and "finite" in err, out + err)
try:
    kanban_board.save_board(refused_root / "nan.kanban", {"value": float("nan")})
    refused_json = ""
except kanban_board.BoardError as failure:
    refused_json = str(failure)
check("...and the serializer refuses a NaN instead of writing JSON Godot cannot parse",
      "JSON" in refused_json, refused_json)

# `True` is an int in Python, so a boolean `code` used to read as the handle `#1`.
boolean_board = make_board()
seed(boolean_board, 0, "boolean code", "s1")
boolean_board["tasks"][0]["code"] = True
boolean_board["next_code"] = 4
boolean_handles = sorted(kanban_board.read_only_codes(boolean_board))
check("a boolean `code` mints a real handle instead of reading as #1",
      boolean_handles == [4], repr(boolean_handles))

# The containment rule the Godot mirror shares: no backslash, and the folder is not a file.
folder_as_media = kanban_board.MEDIA_NAME + "/"
check("the media folder itself is not a media path",
      kanban_board.media_path(prefix_root, folder_as_media) is None,
      repr(kanban_board.media_path(prefix_root, folder_as_media)))
check("...and a backslash is refused, the same rule the Godot mirror applies",
      kanban_board.media_path(prefix_root, "kanban_media/sub\\a.png") is None,
      repr(kanban_board.media_path(prefix_root, "kanban_media/sub\\a.png")))

# A closed task leaves the board after 30 days; its #code stays claimed.
def days_ago(days: int) -> str:
    moment = datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=days)
    return moment.isoformat(timespec="seconds")


done_root = fresh("done-stamp")
board = make_board()
seed(board, 1, "finished", "s3")
seed(board, 2, "open", "s1")
write(done_root, board)
code, out, err = run(["--root", str(done_root), "move", "2", "--stage", "done"])
moved = json.loads((done_root / kanban_board.BOARD_NAME).read_text(encoding="utf-8"))
stamped = next(task for task in moved["tasks"] if task["code"] == 2)
check("moving a task into a closing column stamps completed_at",
      code == 0 and bool(stamped.get("completed_at")), out + err + repr(stamped))
code, out, err = run(["--root", str(done_root), "move", "2", "--stage", "backend"])
reopened = json.loads((done_root / kanban_board.BOARD_NAME).read_text(encoding="utf-8"))
back = next(task for task in reopened["tasks"] if task["code"] == 2)
check("...and moving it back out clears the stamp, so an old date cannot archive it",
      code == 0 and back.get("completed_at") == "", out + err + repr(back))

prune_board = make_board()
seed(prune_board, 1, "recent", "s3")
seed(prune_board, 2, "stale", "s3")
seed(prune_board, 3, "live", "s1")
prune_board["stages"][2]["tasks"] = ["t1", "t2"]
prune_board["tasks"][0]["completed_at"] = days_ago(29)
prune_board["tasks"][1]["completed_at"] = days_ago(31)
prune_board["tasks"][2]["completed_at"] = days_ago(45)
prune_board["next_code"] = 4
counts = kanban_board.prune_completed_tasks(prune_board)
titles = sorted(str(task["title"]) for task in prune_board["tasks"])
check("prune archives the task closed 31 days ago and keeps the 29-day one",
      counts == {"stamped": 0, "cleared": 1, "archived": 1} and titles == ["live", "recent"],
      repr(counts) + repr(titles))
check("...removes it from every stage list", prune_board["stages"][2]["tasks"] == ["t1"],
      repr(prune_board["stages"][2]["tasks"]))
check("...and clears the stamp of a task that is not in a closing column",
      prune_board["tasks"][1].get("completed_at") == "", repr(prune_board["tasks"][1]))

grace_board = make_board()
seed(grace_board, 1, "legacy done", "s3")
grace = kanban_board.prune_completed_tasks(grace_board)
check("a done task with no completed_at gets a grace period instead of being deleted",
      grace["stamped"] == 1 and len(grace_board["tasks"]) == 1, repr(grace))
check("...and the stamp is readable back as a datetime",
      kanban_board.parse_stamp(grace_board["tasks"][0].get("completed_at")) is not None,
      repr(grace_board["tasks"][0].get("completed_at")))
check("...and a stamp this tool writes reads back unchanged",
      kanban_board.parse_stamp("2026-12-21T10:00:00+00:00").isoformat() == "2026-12-21T10:00:00+00:00",
      repr(kanban_board.parse_stamp("2026-12-21T10:00:00+00:00")))
check("an unreadable stamp is treated as missing, never as an archive today",
      kanban_board.parse_stamp("yesterday") is None, "yesterday parsed")

prune_cli_root = fresh("prune-cli")
board = make_board()
seed(board, 1, "old closed", "s3")
seed(board, 2, "fresh closed", "s3")
board["stages"][2]["tasks"] = ["t1", "t2"]
board["tasks"][0]["completed_at"] = days_ago(40)
board["tasks"][1]["completed_at"] = days_ago(2)
board["next_code"] = 3
write(prune_cli_root, board)
code, out, err = run(["--root", str(prune_cli_root), "prune", "--dry-run"])
untouched = json.loads((prune_cli_root / kanban_board.BOARD_NAME).read_text(encoding="utf-8"))
check("prune --dry-run reports the archive without writing it",
      code == 0 and "would prune 1" in out and len(untouched["tasks"]) == 2, out + err)
code, out, err = run(["--root", str(prune_cli_root), "prune"])
after = json.loads((prune_cli_root / kanban_board.BOARD_NAME).read_text(encoding="utf-8"))
check("prune archives it on disk and names the #code it held",
      code == 0 and [task["code"] for task in after["tasks"]] == [2] and "#1" in out, out + err)
check("...and next_code never moves back, so a handle is never recycled",
      after.get("next_code") == 3, repr(after.get("next_code")))
shown = kanban_board.show_json(after, 2, after["tasks"][0])
check("show reports the closing stamp", bool(shown.get("completed_at")), repr(shown))

failed = [name for name, passed, _detail in results if not passed]
for name, passed, detail in results:
    print(("ok   " if passed else "FAIL ") + name + ("" if passed else f"  [{detail}]"))
print(f"\n{len(results) - len(failed)}/{len(results)} passed")
raise SystemExit(1 if failed else 0)

