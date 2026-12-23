#!/usr/bin/env python3
"""Read and edit the Godot Kanban board (`kanban_tasks_data.kanban`) without opening the editor.

    python Tools/kanban_board.py list [--sprint] [--stage NAME] [--json]
    python Tools/kanban_board.py show <code> [--json]
    python Tools/kanban_board.py add --title <t> [--stage <s>] [--description <d>]
                                     [--sprint] [--appetite <h>] [--scopes a,b] [--step <t>]...
    python Tools/kanban_board.py update <code> [--title <t>] [--description <d>] [--stage <s>]
                                          [--sprint|--no-sprint] [--appetite <h>] [--scopes a,b]
                                          [--add-step <t>] [--check-step N] [--uncheck-step N]
                                          [--remove-step N]
    python Tools/kanban_board.py move <code> --stage <s> [--index N]
    python Tools/kanban_board.py prune [--days 30] [--dry-run]
    python Tools/kanban_board.py attach <code> <file> [--caption <c>]
    python Tools/kanban_board.py inspect-media <code> [--json]

Why this exists: the board is the supervisor's plan, and an agent asked to `make a plan for
task #21` needs to read and edit that task without a copy of the editor, a GUI session, or a
screen to paste into. Every subcommand is one atomic read-modify-write of the same JSON the
plugin saves, so the two writers cannot disagree about the schema, and a task's `#code` is the
handle both sides use.

The file stays Godot-shaped on purpose: tab-indented JSON with no sorted keys, because the
plugin rewrites it with `JSON.stringify(data, "\\t", false)` and a second formatting would turn
one board edit into a whole-file diff.

Reference media is the second job. `attach` copies a screenshot or clip under `kanban_media/`
and guarantees that folder carries a `.gdignore`, so the editor never imports it and the export
plugin never ships it; `inspect-media` prints an image's path for a reader that can look at
pixels, and turns a video into one labelled contact sheet through `ffmpeg` (best-effort - a
missing `ffmpeg` is named, not fatal) so an agent sees the gesture in one frame.

Exit codes: 0 the mode answered, 1 a refusal (no board, an unknown code, an unwritable board),
2 an argument the tool cannot use.
"""

from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import math
import os
import pathlib
import re
import shutil
import subprocess
import sys
import uuid

BOARD_NAME = "kanban_tasks_data.kanban"
MEDIA_NAME = "kanban_media"
GUARD_NAME = ".gdignore"
GUARD_BODY = "# Written by Tools/kanban_board.py - task media, never project resources.\n"
STRIPS_NAME = "strips"
DONE_STAGE_TITLES = frozenset({"done", "shipped", "completed", "closed", "archive", "archived"})
# A task closed longer ago than this leaves the board, so the Done column stays a list.
STALE_DONE_DAYS = 30
IMAGE_SUFFIXES = frozenset({".png", ".jpg", ".jpeg", ".webp", ".bmp", ".gif"})
VIDEO_SUFFIXES = frozenset({".mp4", ".webm", ".mov", ".mkv", ".avi"})
# One contact sheet must fit a screen: 12 samples (4x3) is a gesture, not a film.
STRIP_TILE = "4x3"
STRIP_EVERY = 30
STRIP_WIDTH = 320
SLUG = re.compile(r"[^a-z0-9]+")
CODE_HANDLE = re.compile(r"^#?(\d+)$")


class BoardError(ValueError):
    """A board this tool will not act on, or a code/stage that does not resolve."""


def board_path(root: pathlib.Path, override: str = "") -> pathlib.Path:
    """The board file: `--board` wins, else the plugin's default at the checkout root."""
    return pathlib.Path(override).resolve() if override else root / BOARD_NAME


def load_board(path: pathlib.Path) -> dict:
    """The board as JSON, refused by name when it is not the shape the plugin writes."""
    try:
        decoded = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError as failure:
        raise BoardError(
            f"{path}: no board file - open the Godot Tasks panel once, or pass --board"
        ) from failure
    except json.JSONDecodeError as failure:
        raise BoardError(
            f"{path}: not readable JSON ({failure.msg} at line {failure.lineno})"
        ) from failure
    if not isinstance(decoded, dict):
        raise BoardError(f"{path}: a board is a JSON object, got {type(decoded).__name__}")
    for key in ("categories", "stages", "tasks", "layout"):
        if key not in decoded:
            raise BoardError(f"{path}: missing `{key}` - not a Kanban board")
    for key in ("categories", "stages", "tasks"):
        if not isinstance(decoded[key], list):
            raise BoardError(f"{path}: `{key}` is not a list")
    return decoded


def dump_board(board: dict) -> str:
    """Godot's own formatting, so a Python edit and a plugin save produce the same bytes.

    `allow_nan=False` because Python writes `NaN`/`Infinity` by default and Godot's
    `JSON.parse_string()` refuses the whole file over one such token - a board the panel
    cannot open is worse than a refused edit.
    """
    return json.dumps(board, indent="\t", ensure_ascii=False, allow_nan=False)


def write_atomic(path: pathlib.Path, text: str) -> None:
    """Write beside the target and rename, so a crash never leaves half a board behind.

    `newline="\\n"` keeps Godot's own bytes: the plugin writes LF with `store_string`, and the
    platform default here would write CRLF, turning one editor save into a whole-file diff.
    """
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(f"{path.name}.{os.getpid()}.tmp")
    with temporary.open("w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)
    os.replace(temporary, path)


def save_board(path: pathlib.Path, board: dict) -> None:
    try:
        text = dump_board(board)
    except ValueError as failure:
        raise BoardError(f"{path}: a value cannot be written as JSON ({failure})") from failure
    write_atomic(path, text)


def default_next_code(board: dict) -> int:
    """The stored counter as an int, tolerating a hand-edited or missing one."""
    stored = board.get("next_code")
    if isinstance(stored, bool) or not isinstance(stored, (int, float)):
        return 1
    return max(1, int(stored))


def utc_now() -> str:
    """The stamp the Godot writer produces: UTC with an explicit `+00:00`, never a local offset."""
    return datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")


def allocate_codes(board: dict) -> tuple[dict[int, dict], int]:
    """One `#code` per task by the plugin's own `__allocate_code` rule, without touching the board.

    The read, the mutating write and the Godot writer must answer the same handle for the same
    bytes: a `list` that derived a missing code by position disagreed with the `update` that then
    repaired it with the stored `next_code`, so `update <the code list just printed>` was refused.
    """
    counter = default_next_code(board)
    highest = 0
    used: set[int] = set()
    code_map: dict[int, dict] = {}
    for task in board["tasks"]:
        if not isinstance(task, dict):
            continue
        raw = task.get("code", 0)
        try:
            code = 0 if isinstance(raw, bool) else int(raw)
        except (TypeError, ValueError):
            code = 0
        if code <= 0 or code in used:
            candidate = max(counter, highest + 1, 1)
            while candidate in used:
                candidate += 1
            code = candidate
        used.add(code)
        highest = max(highest, code)
        code_map.setdefault(code, task)
    return code_map, max(counter, highest + 1)


def normalize_codes(board: dict) -> dict[int, dict]:
    """Assign a unique `#code` to every task that lacks one, and return code -> task.

    A legacy board (or a duplicate the plugin cloned) can carry two tasks with one code, and a
    code is the handle an agent is told to use - so a mutating command repairs the file rather
    than leaving the ambiguity in place. `next_code` only moves forward: a deleted task's code
    is never recycled to a different task.
    """
    code_map, counter = allocate_codes(board)
    for code, task in code_map.items():
        task["code"] = code
    board["next_code"] = counter
    return code_map


def read_only_codes(board: dict) -> dict[int, dict]:
    """The code map a read uses: the handles a write would persist, without editing the file."""
    code_map, _ = allocate_codes(board)
    return code_map


def stage_of_task(board: dict) -> dict[str, dict]:
    """uuid -> the stage dict its `tasks` list names; a task in two lists keeps the first."""
    found: dict[str, dict] = {}
    for stage in board["stages"]:
        if not isinstance(stage, dict):
            continue
        for task_uuid in stage.get("tasks", []):
            found.setdefault(str(task_uuid), stage)
    return found


def is_done_stage(stage: dict) -> bool:
    """An explicit `is_done` decides; a renamed legacy column falls back to its own title."""
    if stage.get("is_done") is True:
        return True
    return str(stage.get("title", "")).strip().lower() in DONE_STAGE_TITLES


def stage_title(stage: dict | None) -> str:
    return str(stage.get("title", "?")) if isinstance(stage, dict) else "?"


def parse_stamp(value: object) -> datetime.datetime | None:
    """A `completed_at` as an aware datetime, or None when it is empty or unreadable."""
    if not isinstance(value, str) or not value.strip():
        return None
    try:
        parsed = datetime.datetime.fromisoformat(value.strip())
    except ValueError:
        return None
    return parsed if parsed.tzinfo else parsed.replace(tzinfo=datetime.timezone.utc)


def stamp_completed(task: dict, stage: dict | None, now: datetime.datetime | None = None) -> None:
    """Entering a closing column stamps `completed_at`; leaving one clears it."""
    if isinstance(stage, dict) and is_done_stage(stage):
        if not str(task.get("completed_at", "")).strip():
            moment = now or datetime.datetime.now(datetime.timezone.utc)
            task["completed_at"] = moment.isoformat(timespec="seconds")
    else:
        task["completed_at"] = ""


def prune_completed_tasks(board: dict, max_age_days: int = STALE_DONE_DAYS,
                          now: datetime.datetime | None = None,
                          archived: list[dict] | None = None) -> dict[str, int]:
    """Stamp the tasks that entered a closing column and drop the ones closed long enough ago.

    Mirrors `Board.prune_completed_tasks()` in the plugin: a task with no `completed_at` gets its
    grace period from this run rather than being deleted, because the field arrived after the tasks
    did. Leaving a closing column clears the stamp, so a reopened task is never archived on the
    strength of an old date. `archived` collects what was removed when the caller names them.
    """
    counts = {"stamped": 0, "cleared": 0, "archived": 0}
    moment = now or datetime.datetime.now(datetime.timezone.utc)
    cutoff = moment - datetime.timedelta(days=max(1, max_age_days))
    by_stage = stage_of_task(board)
    doomed: list[dict] = []
    for task in board["tasks"]:
        if not isinstance(task, dict):
            continue
        stage = by_stage.get(str(task.get("uuid", "")))
        if isinstance(stage, dict) and is_done_stage(stage):
            when = parse_stamp(task.get("completed_at"))
            if when is None:
                task["completed_at"] = moment.isoformat(timespec="seconds")
                counts["stamped"] += 1
            elif when <= cutoff:
                doomed.append(task)
        elif parse_stamp(task.get("completed_at")) is not None:
            task["completed_at"] = ""
            counts["cleared"] += 1
    for task in doomed:
        remove_from_stages(board, task_uuid(board, task))
        board["tasks"] = [item for item in board["tasks"] if item is not task]
        counts["archived"] += 1
        if archived is not None:
            archived.append(task)
    return counts


def resolve_stage(board: dict, name: str) -> dict:
    """One stage by title, case-insensitively, named back with the choices when it misses."""
    wanted = name.strip().lower()
    titles = [str(stage.get("title", "")) for stage in board["stages"] if isinstance(stage, dict)]
    for stage in board["stages"]:
        if isinstance(stage, dict) and str(stage.get("title", "")).strip().lower() == wanted:
            return stage
    raise BoardError(f"no stage `{name}`; the board has: {', '.join(titles) or '(none)'}")


def resolve_task(board: dict, handle: str) -> tuple[int, dict]:
    """`#21`, `21` and `#021` name the same task; anything else is refused with the real codes."""
    match = CODE_HANDLE.match(handle.strip())
    if not match:
        raise BoardError(f"`{handle}` is not a task handle - use `#<code>` (e.g. #21)")
    code = int(match.group(1))
    code_map = read_only_codes(board)
    task = code_map.get(code)
    if task is None:
        known = ", ".join(f"#{value}" for value in sorted(code_map)) or "(none)"
        raise BoardError(f"no task #{code}; the board has: {known}")
    return code, task


def task_category(board: dict, task: dict) -> dict | None:
    wanted = str(task.get("category", ""))
    for category in board["categories"]:
        if isinstance(category, dict) and str(category.get("uuid", "")) == wanted:
            return category
    return None


def task_uuid(board: dict, task: dict) -> str:
    """The uuid the stages hold for a task object, by identity of the dict's own `uuid`."""
    return str(task.get("uuid", ""))



def steps_of(task: dict) -> list[dict]:
    steps = task.get("steps")
    return [step for step in steps if isinstance(step, dict)] if isinstance(steps, list) else []


def attachments_of(task: dict) -> list[dict]:
    items = task.get("attachments")
    return [item for item in items if isinstance(item, dict)] if isinstance(items, list) else []


def scopes_of(task: dict) -> list[str]:
    items = task.get("scopes")
    return [str(item) for item in items] if isinstance(items, list) else []


def task_rows(board: dict, sprint_only: bool = False, stage_filter: str = "") -> list[dict]:
    """One flat row per task: what `list` prints and what `--json` hands a caller."""
    by_stage = stage_of_task(board)
    wanted_stage = stage_filter.strip().lower()
    rows: list[dict] = []
    for code, task in sorted(read_only_codes(board).items()):
        stage = by_stage.get(task_uuid(board, task))
        if wanted_stage and stage_title(stage).strip().lower() != wanted_stage:
            continue
        sprint = task.get("in_sprint") is True
        if sprint_only and not sprint:
            continue
        steps = steps_of(task)
        rows.append({
            "code": code,
            "title": str(task.get("title", "")),
            "stage": stage_title(stage),
            "sprint": sprint,
            "done": isinstance(stage, dict) and is_done_stage(stage),
            "steps_done": sum(1 for step in steps if step.get("done") is True),
            "steps_total": len(steps),
            "attachments": len(attachments_of(task)),
            "appetite": float(task.get("appetite_hours", 0.0) or 0.0),
            "scopes": scopes_of(task),
        })
    return rows



def render_list(rows: list[dict]) -> str:
    """A table a reader scans: handle, column, sprint/done flags, steps, attachments, title."""
    if not rows:
        return "(no tasks match)"
    lines = [f"{'code':>5}  {'stage':<12} {'flags':<8} {'steps':>5} {'att':>3}  title"]
    for row in rows:
        flags = ("S" if row["sprint"] else "-") + ("D" if row["done"] else "-")
        steps = f"{row['steps_done']}/{row['steps_total']}" if row["steps_total"] else "-"
        lines.append(
            f"#{row['code']:<4}  {row['stage'][:12]:<12} {flags:<8} {steps:>5} "
            f"{row['attachments']:>3}  {row['title']}"
        )
    return "\n".join(lines)


def render_show(board: dict, code: int, task: dict) -> str:
    """The whole task: the fields the board shows, the tracker reads, and the media names."""
    by_stage = stage_of_task(board)
    stage = by_stage.get(task_uuid(board, task))
    steps = steps_of(task)
    lines = [f"#{code}  {task.get('title', '')}"]
    lines.append(f"stage        {stage_title(stage)}")
    lines.append(f"sprint       {'yes' if task.get('in_sprint') is True else 'no'}")
    appetite = float(task.get("appetite_hours", 0.0) or 0.0)
    lines.append(f"appetite     {appetite:.1f}h" if appetite > 0 else "appetite     (untimed)")
    scopes = scopes_of(task)
    lines.append(f"scopes       {', '.join(scopes) if scopes else '(none)'}")
    created = str(task.get("created_at", "")).strip()
    if created:
        lines.append(f"created      {created}")
    completed = str(task.get("completed_at", "")).strip()
    if completed:
        lines.append(f"completed    {completed}")
    category = task_category(board, task)
    lines.append(f"category     {category.get('title', '?') if isinstance(category, dict) else '?'}")
    lines.append(f"steps        {sum(1 for s in steps if s.get('done') is True)}/{len(steps)}")
    for index, step in enumerate(steps, start=1):
        mark = "x" if step.get("done") is True else " "
        lines.append(f"  [{mark}] {index}. {step.get('details', '')}")
    media = attachments_of(task)
    lines.append(f"attachments  {len(media)}")
    for item in media:
        caption = str(item.get("caption", "")).strip()
        lines.append(f"  {item.get('kind', 'file')}  {item.get('path', '')}  {caption}".rstrip())
    description = str(task.get("description", "")).strip()
    lines.append("description")
    if description:
        lines.extend(f"  {line}" for line in description.splitlines())
    else:
        lines.append("  (empty)")
    return "\n".join(lines)


def show_json(board: dict, code: int, task: dict) -> dict:
    by_stage = stage_of_task(board)
    stage = by_stage.get(task_uuid(board, task))
    category = task_category(board, task)
    return {
        "code": code,
        "title": str(task.get("title", "")),
        "description": str(task.get("description", "")),
        "stage": stage_title(stage),
        "done": isinstance(stage, dict) and is_done_stage(stage),
        "sprint": task.get("in_sprint") is True,
        "appetite": float(task.get("appetite_hours", 0.0) or 0.0),
        "scopes": scopes_of(task),
        "completed_at": str(task.get("completed_at", "")),
        "category": category.get("title", "?") if isinstance(category, dict) else "?",
        "steps": steps_of(task),
        "attachments": attachments_of(task),
    }



def media_dir(root: pathlib.Path) -> pathlib.Path:
    return root / MEDIA_NAME


def media_path(root: pathlib.Path, relative: str) -> pathlib.Path | None:
    """The file a board-relative attachment names, or None when it escapes `kanban_media/`.

    A prefix check alone passes `kanban_media/../secret`, so containment is decided on the
    resolved path; the board is hand-editable, which makes this the only trust boundary.
    """
    # SYNC: mirrors addons/kanban_tasks/view/details/details.gd `__safe_media_path`.
    if not relative or "\\" in relative or not relative.startswith(MEDIA_NAME + "/"):
        return None
    pure = pathlib.PurePosixPath(relative)
    if pure.is_absolute() or ".." in pure.parts:
        return None
    folder = media_dir(root).resolve()
    target = (root / pure).resolve()
    return target if target != folder and target.is_relative_to(folder) else None


def ensure_media_guard(root: pathlib.Path) -> pathlib.Path:
    """Create `kanban_media/` and its `.gdignore`: the editor must never import task media."""
    folder = media_dir(root)
    folder.mkdir(parents=True, exist_ok=True)
    guard = folder / GUARD_NAME
    if not guard.is_file():
        with guard.open("w", encoding="utf-8", newline="\n") as handle:
            handle.write(GUARD_BODY)
    return folder


def slugify(text: str) -> str:
    cleaned = SLUG.sub("-", text.strip().lower()).strip("-")
    return cleaned[:40] or "file"


def content_digest(path: pathlib.Path) -> str:
    """A short content hash, streamed, so a replaced file gets a distinct media name."""
    digest = hashlib.sha1()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()[:8]


def kind_of(path: pathlib.Path) -> str:
    suffix = path.suffix.lower()
    if suffix in IMAGE_SUFFIXES:
        return "image"
    if suffix in VIDEO_SUFFIXES:
        return "video"
    return "file"


def copy_into_media(root: pathlib.Path, source: pathlib.Path, code: int) -> tuple[str, str]:
    """Copy one media file under `kanban_media/` and return its board-relative path and kind."""
    if not source.is_file():
        raise BoardError(f"{source}: no such file")
    folder = ensure_media_guard(root)
    name = f"T{code}_{slugify(source.stem)}_{content_digest(source)}{source.suffix.lower()}"
    destination = folder / name
    if not destination.is_file():
        shutil.copyfile(source, destination)
    return f"{MEDIA_NAME}/{name}", kind_of(source)


def find_stage_index(stage: dict, task_uuid_value: str) -> int:
    tasks = stage.get("tasks")
    if not isinstance(tasks, list):
        return -1
    for index, value in enumerate(tasks):
        if str(value) == task_uuid_value:
            return index
    return -1


def remove_from_stages(board: dict, task_uuid_value: str) -> None:
    for stage in board["stages"]:
        if not isinstance(stage, dict):
            continue
        tasks = stage.get("tasks")
        if isinstance(tasks, list):
            tasks[:] = [value for value in tasks if str(value) != task_uuid_value]


def place_task(board: dict, stage: dict, task_uuid_value: str, index: int | None = None) -> None:
    """Move one task into `stage`, at `index` (0-based) when given, else at the end."""
    remove_from_stages(board, task_uuid_value)
    tasks = stage.setdefault("tasks", [])
    if not isinstance(tasks, list):
        tasks = []
        stage["tasks"] = tasks
    position = len(tasks) if index is None else max(0, min(index, len(tasks)))
    tasks.insert(position, task_uuid_value)


def default_stage(board: dict) -> dict:
    for stage in board["stages"]:
        if isinstance(stage, dict):
            return stage
    raise BoardError("the board has no stage to place a task in")


def default_category_uuid(board: dict, name: str = "") -> str:
    wanted = name.strip().lower()
    for category in board["categories"]:
        if not isinstance(category, dict):
            continue
        if not wanted or str(category.get("title", "")).strip().lower() == wanted:
            return str(category.get("uuid", ""))
    raise BoardError(f"no category `{name}`; the board has no matching category")


def parse_scopes(value: str) -> list[str]:
    """Lowercased and de-duplicated, exactly the form `attribute()` compares a commit scope to."""
    parsed: list[str] = []
    for part in value.split(","):
        cleaned = part.strip().lower()
        if cleaned and cleaned not in parsed:
            parsed.append(cleaned)
    return parsed


def appetite_value(value: float | None) -> float:
    """A Shape Up appetite is hours to spend; a negative one is a typo the board would show as 0."""
    if value is None:
        return 0.0
    if not math.isfinite(value):
        raise BoardError(f"--appetite {value}: an appetite is a finite number of hours")
    if value < 0:
        raise BoardError(f"--appetite {value}: an appetite is hours to spend, never negative")
    return float(value)


def command_list(root: pathlib.Path, path: pathlib.Path, sprint_only: bool,
                 stage_filter: str, as_json: bool) -> int:
    board = load_board(path)
    rows = task_rows(board, sprint_only=sprint_only, stage_filter=stage_filter)
    if as_json:
        print(json.dumps(rows, indent=2, ensure_ascii=False))
    else:
        print(render_list(rows))
    return 0


def command_show(path: pathlib.Path, handle: str, as_json: bool) -> int:
    board = load_board(path)
    code, task = resolve_task(board, handle)
    if as_json:
        print(json.dumps(show_json(board, code, task), indent=2, ensure_ascii=False))
    else:
        print(render_show(board, code, task))
    return 0


def command_add(root: pathlib.Path, path: pathlib.Path, arguments: argparse.Namespace) -> int:
    board = load_board(path)
    normalize_codes(board)
    code = board["next_code"]
    board["next_code"] = code + 1
    stage = resolve_stage(board, arguments.stage) if arguments.stage else default_stage(board)
    steps = [{"details": text, "done": False} for text in (arguments.step or [])]
    task = {
        "title": arguments.title,
        "description": arguments.description,
        "category": default_category_uuid(board, arguments.category),
        "steps": steps,
        "code": code,
        "in_sprint": bool(arguments.sprint),
        "appetite_hours": appetite_value(arguments.appetite),
        "created_at": utc_now(),
        "completed_at": utc_now() if is_done_stage(stage) else "",
        "scopes": parse_scopes(arguments.scopes),
        "attachments": [],
    }
    task["uuid"] = str(uuid.uuid4())
    board["tasks"].append(task)
    place_task(board, stage, task["uuid"])
    save_board(path, board)
    print(f"added #{code} to {stage_title(stage)}: {arguments.title}")
    return 0



def command_update(path: pathlib.Path, handle: str, arguments: argparse.Namespace) -> int:
    board = load_board(path)
    code_map = normalize_codes(board)
    match = CODE_HANDLE.match(handle.strip())
    if not match or int(match.group(1)) not in code_map:
        resolve_task(board, handle)
    code = int(match.group(1))
    task = code_map[code]
    if arguments.title is not None:
        task["title"] = arguments.title
    if arguments.description is not None:
        task["description"] = arguments.description
    if arguments.sprint is not None:
        task["in_sprint"] = bool(arguments.sprint)
        if task["in_sprint"] and not str(task.get("created_at", "")).strip():
            task["created_at"] = utc_now()
    if arguments.appetite is not None:
        task["appetite_hours"] = appetite_value(arguments.appetite)
    if arguments.scopes is not None:
        task["scopes"] = parse_scopes(arguments.scopes)
    if arguments.stage:
        destination = resolve_stage(board, arguments.stage)
        place_task(board, destination, task_uuid(board, task), arguments.index)
        stamp_completed(task, destination)
    steps = task.setdefault("steps", [])
    if not isinstance(steps, list):
        steps = []
        task["steps"] = steps
    for text in arguments.add_step or []:
        steps.append({"details": text, "done": False})
    for position in arguments.check_step or []:
        if not 1 <= position <= len(steps):
            raise BoardError(f"--check-step {position}: the task has {len(steps)} step(s)")
        steps[position - 1]["done"] = True
    for position in arguments.uncheck_step or []:
        if not 1 <= position <= len(steps):
            raise BoardError(f"--uncheck-step {position}: the task has {len(steps)} step(s)")
        steps[position - 1]["done"] = False
    for position in sorted(arguments.remove_step or [], reverse=True):
        if not 1 <= position <= len(steps):
            raise BoardError(f"--remove-step {position}: the task has {len(steps)} step(s)")
        steps.pop(position - 1)
    save_board(path, board)
    print(f"updated #{code}: {task.get('title', '')}")
    return 0


def command_move(path: pathlib.Path, handle: str, stage_name: str, index: int | None) -> int:
    board = load_board(path)
    normalize_codes(board)
    code, task = resolve_task(board, handle)
    stage = resolve_stage(board, stage_name)
    place_task(board, stage, task_uuid(board, task), index)
    stamp_completed(task, stage)
    save_board(path, board)
    print(f"moved #{code} to {stage_title(stage)}")
    return 0


def command_prune(path: pathlib.Path, days: int, dry_run: bool) -> int:
    board = load_board(path)
    code_of = {id(task): code for code, task in read_only_codes(board).items()}
    archived: list[dict] = []
    counts = prune_completed_tasks(board, days, archived=archived)
    if not any(counts.values()):
        print(f"nothing to prune: no task left a closing column more than {max(1, days)} day(s) ago")
        return 0
    if not dry_run:
        save_board(path, board)
    print(f"{'would prune' if dry_run else 'pruned'} {counts['archived']} task(s); "
          f"stamped {counts['stamped']}, cleared {counts['cleared']}")
    for task in archived:
        print(f"  #{code_of.get(id(task), '?')}  {task.get('title', '')}")
    return 0


def command_attach(root: pathlib.Path, path: pathlib.Path, handle: str, source_text: str,
                   caption: str) -> int:
    board = load_board(path)
    normalize_codes(board)
    code, task = resolve_task(board, handle)
    relative, kind = copy_into_media(root, pathlib.Path(source_text).resolve(), code)
    media = task.setdefault("attachments", [])
    if not isinstance(media, list):
        media = []
        task["attachments"] = media
    media.append({"path": relative, "kind": kind, "caption": caption})
    save_board(path, board)
    print(f"attached {kind} to #{code}: {relative}")
    return 0


def contact_sheet(root: pathlib.Path, source: pathlib.Path, code: int) -> tuple[pathlib.Path | None, str]:
    """One labelled strip per clip, cached by the clip's mtime and size; `(path, problem)`."""
    folder = ensure_media_guard(root) / STRIPS_NAME
    folder.mkdir(parents=True, exist_ok=True)
    info = source.stat()
    name = f"T{code}_{slugify(source.stem)}_{int(info.st_mtime)}_{info.st_size}_strip.png"
    output = folder / name
    if output.is_file():
        return output, ""
    executable = shutil.which("ffmpeg")
    if not executable:
        return None, "ffmpeg is not installed, so no contact sheet was built"
    graph = f"select='not(mod(n\\,{STRIP_EVERY}))',scale={STRIP_WIDTH}:-1,tile={STRIP_TILE}"
    completed = subprocess.run(
        [executable, "-loglevel", "error", "-y", "-i", str(source),
         "-vf", graph, "-frames:v", "1", str(output)],
        capture_output=True, text=True, encoding="utf-8", errors="replace", check=False,
    )
    if completed.returncode != 0:
        return None, f"ffmpeg refused {source.name}: {completed.stderr.strip()[:200]}"
    return output, ""


def command_inspect_media(root: pathlib.Path, path: pathlib.Path, handle: str, as_json: bool) -> int:
    board = load_board(path)
    code, task = resolve_task(board, handle)
    views: list[dict] = []
    for item in attachments_of(task):
        relative = str(item.get("path", ""))
        source = media_path(root, relative)
        entry = {"kind": str(item.get("kind", "file")), "path": relative, "caption": str(item.get("caption", "")).strip()}
        if source is None:
            entry["problem"] = f"the path is outside {MEDIA_NAME}/, so it is not read"
        elif not source.is_file():
            entry["problem"] = "the attachment file is missing on disk"
        elif entry["kind"] == "video":
            sheet, problem = contact_sheet(root, source, code)
            if sheet is not None:
                entry["sheet"] = sheet.relative_to(root).as_posix()
                entry["view"] = str(sheet)
            elif problem:
                entry["problem"] = problem
        else:
            entry["view"] = str(source)
        views.append(entry)
    if as_json:
        print(json.dumps({"code": code, "title": task.get("title", ""), "media": views},
                         indent=2, ensure_ascii=False))
        return 0
    if not views:
        print(f"#{code} has no attachments")
        return 0
    lines = [f"#{code}  {task.get('title', '')}  ({len(views)} attachment(s))"]
    for entry in views:
        caption = f"  {entry['caption']}" if entry.get("caption") else ""
        if entry.get("view"):
            lines.append(f"{entry['kind']:<5} {entry['view']}{caption}")
        elif entry.get("problem"):
            lines.append(f"{entry['kind']:<5} {entry['path']}  ({entry['problem']})")
    print("\n".join(lines))
    return 0



def build_parser() -> argparse.ArgumentParser:
    """One subcommand per job; the handle is the `#code` an agent is told to use."""
    parser = argparse.ArgumentParser(description="Read and edit the Godot Kanban board.")
    parser.add_argument("--root", default="", help="checkout root (default: this file's parent)")
    parser.add_argument("--board", default="", help=f"board file (default: <root>/{BOARD_NAME})")
    commands = parser.add_subparsers(dest="command", required=True)

    listing = commands.add_parser("list", help="tasks as a table")
    listing.add_argument("--sprint", action="store_true", help="only the sprint's commitments")
    listing.add_argument("--stage", default="", help="only this column")
    listing.add_argument("--json", action="store_true")

    showing = commands.add_parser("show", help="one task in full")
    showing.add_argument("handle")
    showing.add_argument("--json", action="store_true")

    adding = commands.add_parser("add", help="create a task and mint its #code")
    adding.add_argument("--title", required=True)
    adding.add_argument("--description", default="")
    adding.add_argument("--stage", default="")
    adding.add_argument("--category", default="")
    adding.add_argument("--sprint", action="store_true")
    adding.add_argument("--appetite", type=float, default=0.0, help="Shape Up appetite in hours")
    adding.add_argument("--scopes", default="", help="conventional-commit scopes, comma separated")
    adding.add_argument("--step", action="append", default=[], help="repeatable initial step")

    updating = commands.add_parser("update", help="edit one task by #code")
    updating.add_argument("handle")
    updating.add_argument("--title", default=None)
    updating.add_argument("--description", default=None)
    updating.add_argument("--stage", default="")
    updating.add_argument("--index", type=int, default=None)
    updating.add_argument("--appetite", type=float, default=None)
    updating.add_argument("--scopes", default=None)
    updating.add_argument("--add-step", action="append", default=[])
    updating.add_argument("--check-step", action="append", type=int, default=[])
    updating.add_argument("--uncheck-step", action="append", type=int, default=[])
    updating.add_argument("--remove-step", action="append", type=int, default=[])
    sprint_group = updating.add_mutually_exclusive_group()
    sprint_group.add_argument("--sprint", dest="sprint", action="store_true", default=None)
    sprint_group.add_argument("--no-sprint", dest="sprint", action="store_false")

    moving = commands.add_parser("move", help="move one task to another column")
    moving.add_argument("handle")
    moving.add_argument("--stage", required=True)
    moving.add_argument("--index", type=int, default=None)

    pruning = commands.add_parser("prune", help="archive tasks that left a closing column > N days ago")
    pruning.add_argument("--days", type=int, default=STALE_DONE_DAYS)
    pruning.add_argument("--dry-run", action="store_true")

    attaching = commands.add_parser("attach", help="copy an image or clip onto a task")
    attaching.add_argument("handle")
    attaching.add_argument("file")
    attaching.add_argument("--caption", default="")

    inspecting = commands.add_parser("inspect-media", help="paths for image readers, strips for clips")
    inspecting.add_argument("handle")
    inspecting.add_argument("--json", action="store_true")
    return parser


def main(argv: list[str]) -> int:
    """Dispatch one subcommand; a refusal is one line on stderr and exit 1, never a traceback."""
    arguments = build_parser().parse_args(argv)
    root = (pathlib.Path(arguments.root).resolve() if arguments.root
            else pathlib.Path(__file__).resolve().parent.parent)
    path = board_path(root, arguments.board)
    try:
        if arguments.command == "list":
            return command_list(root, path, arguments.sprint, arguments.stage, arguments.json)
        if arguments.command == "show":
            return command_show(path, arguments.handle, arguments.json)
        if arguments.command == "add":
            return command_add(root, path, arguments)
        if arguments.command == "update":
            return command_update(path, arguments.handle, arguments)
        if arguments.command == "move":
            return command_move(path, arguments.handle, arguments.stage, arguments.index)
        if arguments.command == "prune":
            return command_prune(path, arguments.days, arguments.dry_run)
        if arguments.command == "attach":
            return command_attach(root, path, arguments.handle, arguments.file, arguments.caption)
        return command_inspect_media(root, path, arguments.handle, arguments.json)
    except BoardError as refusal:
        print(f"kanban_board.py: {refusal}", file=sys.stderr)
        return 1
    except OSError as failure:
        print(f"kanban_board.py: cannot write the board: {failure}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

