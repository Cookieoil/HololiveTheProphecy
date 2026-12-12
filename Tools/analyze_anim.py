#!/usr/bin/env python3
"""Read one `record` capture and answer two questions: did the animation break, and what does it look like.

Why not just watch a video: a clip shows *that* something popped, never *which frame*, and the
frame number is the whole answer - a 1-frame alpha snap, a tween that ends 4px short, a Spine
clip that reports itself for 40 frames without advancing are all invisible at playback speed and
unarguable as a number. Every studio debugger that matters (Unreal's Animation Insights, the
Spine runtime's `TrackEntry`) is a *tracer* first for the same reason. So the trace is the
evidence and the image is the illustration:

* `Tools/PlaytestRunner.gd` writes one row per frame per watched target (`trace.json`) plus a
  downscaled PNG every stride frames.
* this reads the trace, finds the discontinuities a human eye misses, and prints them as a short
  table an agent can act on without opening a single image.
* the same run tiles the PNGs into one labelled `filmstrip.png`, so a vision model gets the
  gestures that matter in one frame instead of thirty.

Standard library only - `Tools/compare_snapshots.py` supplies the PNG codec - with `ffmpeg` used
best-effort for an optional `clip.mp4`. A verification tool that cannot run is worse than no tool.

    python Tools/analyze_anim.py --record reports/anim/records/end_turn
    python Tools/analyze_anim.py --record reports/anim/records/end_turn --mp4 --max-tiles 16

Exit codes: 0 the capture was read (anomalies are findings, not failures), 1 nothing to read.
"""

from __future__ import annotations

import argparse
import json
import math
import pathlib
import shutil
import subprocess
import sys

import compare_snapshots

# A jump of more than a quarter of the window in one frame is a teleport, not an interpolation:
# the fastest shipped tween in this project covers about a fifth of the width per frame.
TELEPORT_FRACTION = 0.25
# Alpha and scale snaps. A fade over 12 frames at 60fps moves 0.08 a frame, so anything past
# these two is a state flip rather than a tween.
ALPHA_POP = 0.35
SCALE_POP = 0.5
# A hide-and-show closer together than this is a flicker; wider apart is a real toggle.
FLICKER_FRAMES = 3
# Frames a clip may report itself before "it is playing" and "its time is moving" disagree.
STALL_FRAMES = 12
# How much a channel must move to count as "the node did something at all".
SETTLE_EPSILON = 0.5

TILE_MAX_WIDTH = 320
LABEL_HEIGHT = 16
GAP = 4
PADDING = 6
DEFAULT_COLUMNS = 4
DEFAULT_MAX_TILES = 12

BACKGROUND = (18, 20, 26)
TILE_BORDER = (70, 78, 92)
LABEL_BG = (28, 31, 40)
LABEL_FG = (200, 208, 220)
LABEL_ALERT = (255, 96, 96)

# A 5x7 bitmap font for the label strip. The labels carry digits, `f`, `s`, `.` and `!` and
# nothing else, so a font without a file on disk to find is the honest amount of font: the
# alternative is `drawtext`, whose output depends on which system font a machine happens to have.
GLYPHS = {
    "0": (".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."),
    "1": ("..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."),
    "2": (".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"),
    "3": ("#####", "...#.", "..#..", "...#.", "....#", "#...#", ".###."),
    "4": ("...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."),
    "5": ("#####", "#....", "####.", "....#", "....#", "#...#", ".###."),
    "6": ("..##.", ".#...", "#....", "####.", "#...#", "#...#", ".###."),
    "7": ("#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."),
    "8": (".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."),
    "9": (".###.", "#...#", "#...#", ".####", "....#", "...#.", ".##.."),
    ".": (".....", ".....", ".....", ".....", ".....", "##...", "##..."),
    "f": ("..###", "..#..", "..#..", ".###.", "..#..", "..#..", "..#.."),
    "s": (".####", "#....", "#....", ".###.", "....#", "....#", "####."),
    "!": ("..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#.."),
    " ": (".....", ".....", ".....", ".....", ".....", ".....", "....."),
}
GLYPH_WIDTH = 5
GLYPH_ADVANCE = GLYPH_WIDTH + 1
LABEL_SCALE = 2


class CaptureError(ValueError):
    """Raised when a directory is not a capture this tool can read."""


# ------------------------------------------------------------------ reading the capture


def load_trace(record_dir: pathlib.Path) -> dict:
    """The parsed `trace.json` of one capture, refused by name when it is not one."""
    path = pathlib.Path(record_dir) / "trace.json"
    try:
        parsed = json.loads(path.read_text(encoding="utf-8-sig"))
    except FileNotFoundError as failure:
        raise CaptureError(f"{path}: no trace.json - did the record step run?") from failure
    except json.JSONDecodeError as failure:
        raise CaptureError(f"{path}: trace.json is not readable JSON ({failure.msg})") from failure
    if not isinstance(parsed, dict) or not isinstance(parsed.get("rows"), list):
        raise CaptureError(f"{path}: no rows - an empty capture proves nothing")
    return parsed


def frame_shots(record_dir: pathlib.Path) -> list[tuple[int, pathlib.Path]]:
    """`(frame index, path)` per captured PNG, in frame order. The filename carries the index."""
    shots: list[tuple[int, pathlib.Path]] = []
    for path in (pathlib.Path(record_dir) / "frames").glob("frame_*.png"):
        digits = path.stem.rpartition("_")[2]
        if digits.isdigit():
            shots.append((int(digits), path))
    return sorted(shots, key=lambda item: item[0])


def samples(trace: dict) -> dict[str, list[tuple[int, dict]]]:
    """One time series per watched node, collapsed from the per-frame row list."""
    series: dict[str, list[tuple[int, dict]]] = {}
    for row in trace.get("rows", []):
        if not isinstance(row, dict):
            continue
        frame = row.get("f")
        if not isinstance(frame, int):
            continue
        for entry in row.get("n") or []:
            if isinstance(entry, dict):
                series.setdefault(str(entry.get("p", "")), []).append((frame, entry))
    return series


def _floats(value, count: int, fallback: tuple) -> tuple:
    if isinstance(value, list) and len(value) == count and all(
        isinstance(item, (int, float)) and not isinstance(item, bool) for item in value
    ):
        return tuple(float(item) for item in value)
    return fallback


def _rect(entry: dict) -> tuple:
    """The rect the player sees: the child union when the trace carries one, the target's own.

    `r` is measured in canvas space, so a camera cut moves it, while a card's hover lift, deal
    flight and merge pop live on a child visual root and are only in `c`.
    """
    own = _floats(entry.get("r"), 4, (0.0, 0.0, 0.0, 0.0))
    return _floats(entry.get("c"), 4, own)


def _xy(entry: dict) -> tuple:
    rect = _rect(entry)
    return rect[0], rect[1]


def _size(entry: dict) -> tuple:
    rect = _rect(entry)
    return rect[2], rect[3]


def _alpha(entry: dict) -> float:
    return _floats([entry.get("a")], 1, (1.0,))[0]


def _scale(entry: dict) -> tuple:
    return _floats(entry.get("s"), 2, (1.0, 1.0))


def _visible(entry: dict) -> bool:
    return bool(entry.get("v", True))


def _anim(entry: dict) -> dict:
    raw = entry.get("anim")
    return raw if isinstance(raw, dict) else {}


def _moved(before: dict, after: dict) -> bool:
    """True when anything a player could see changed between two frames."""
    x0, y0 = _xy(before)
    x1, y1 = _xy(after)
    if math.hypot(x1 - x0, y1 - y0) > SETTLE_EPSILON:
        return True
    w0, h0 = _size(before)
    w1, h1 = _size(after)
    if abs(w1 - w0) > SETTLE_EPSILON or abs(h1 - h0) > SETTLE_EPSILON:
        return True
    s0, s1 = _scale(before), _scale(after)
    if abs(s1[0] - s0[0]) > 0.01 or abs(s1[1] - s0[1]) > 0.01:
        return True
    if abs(_alpha(after) - _alpha(before)) > 0.01:
        return True
    rot = _floats([before.get("rot"), after.get("rot")], 2, (0.0, 0.0))
    if abs(rot[1] - rot[0]) > SETTLE_EPSILON:
        return True
    if _clip_advanced(before, after):
        return True
    return _visible(before) != _visible(after) or before.get("z") != after.get("z")


def _is_number(value) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def _clip_advanced(before: dict, after: dict) -> bool:
    """True when a named clip's playback time moved - an in-place Spine loop has no travel."""
    first, second = _anim(before), _anim(after)
    if str(first.get("name", "")) != str(second.get("name", "")):
        return True
    before_time, after_time = first.get("time"), second.get("time")
    if _is_number(before_time) and _is_number(after_time):
        return abs(float(after_time) - float(before_time)) > 0.001
    return False


# ------------------------------------------------------------------ finding the breakages


def find_anomalies(trace: dict) -> list[dict]:
    """Every discontinuity a frame-by-frame read can prove, oldest first."""
    window = _floats(trace.get("window"), 2, (1280.0, 720.0))
    found: list[dict] = []
    for path, series in samples(trace).items():
        found.extend(_series_anomalies(path, series, window[0], window[1]))
    found.sort(key=lambda item: (item["frame"], item["kind"], item["path"]))
    return found


def target_summaries(series: dict) -> list[dict]:
    """One row per watched target: how far it went, how fast, and when it stopped moving."""
    rows: list[dict] = []
    for path, points in series.items():
        if not points:
            continue
        first_frame, first = points[0]
        last_frame, last = points[-1]
        start_x, start_y = _xy(first)
        end_x, end_y = _xy(last)
        travel = math.hypot(end_x - start_x, end_y - start_y)
        peak = 0.0
        settle = first_frame
        moved = False
        for (_, before), (frame, after) in zip(points, points[1:]):
            before_x, before_y = _xy(before)
            after_x, after_y = _xy(after)
            peak = max(peak, math.hypot(after_x - before_x, after_y - before_y))
            if _moved(before, after):
                settle = frame
                moved = True
        rows.append({
            "path": path,
            "first": first_frame,
            "last": last_frame,
            "travel": travel,
            "peak": peak,
            "settle": settle,
            "start": (start_x, start_y),
            "end": (end_x, end_y),
            "still": not moved,
        })
    return rows


def _series_anomalies(path: str, series: list, width: float, height: float) -> list[dict]:
    found: list[dict] = []
    for (first_frame, before), (second_frame, after) in zip(series, series[1:]):
        found.extend(_step_anomalies(path, first_frame, second_frame, before, after, width, height))
    found.extend(_flicker(path, series))
    found.extend(_animation_anomalies(path, series))
    if _never_moved(series):
        found.append({"kind": "FROZEN", "frame": series[-1][0], "path": path,
                      "detail": f"nothing changed across {len(series)} sampled frames"})
    if series and _clipped(series[-1][1], width, height):
        found.append({"kind": "CLIPPED", "frame": series[-1][0], "path": path,
                      "detail": "the target rests outside the window"})
    return found


def _step_anomalies(path: str, first_frame: int, second_frame: int, before: dict,
                    after: dict, width: float, height: float) -> list[dict]:
    found: list[dict] = []
    start_x, start_y = _xy(before)
    end_x, end_y = _xy(after)
    distance = math.hypot(end_x - start_x, end_y - start_y)
    if distance > width * TELEPORT_FRACTION:
        found.append({"kind": "TELEPORT", "frame": second_frame, "path": path,
                      "detail": f"({start_x:.0f},{start_y:.0f}) -> ({end_x:.0f},{end_y:.0f}) "
                                f"is {distance:.0f}px in one frame"})
    start_alpha, end_alpha = _alpha(before), _alpha(after)
    if abs(end_alpha - start_alpha) > ALPHA_POP:
        found.append({"kind": "ALPHA_POP", "frame": second_frame, "path": path,
                      "detail": f"alpha {start_alpha:.2f} -> {end_alpha:.2f} in one frame"})
    start_scale, end_scale = _scale(before), _scale(after)
    snap = max(abs(end_scale[0] - start_scale[0]), abs(end_scale[1] - start_scale[1]))
    if snap > SCALE_POP:
        found.append({"kind": "SCALE_POP", "frame": second_frame, "path": path,
                      "detail": f"scale {start_scale[0]:.2f},{start_scale[1]:.2f} -> "
                                f"{end_scale[0]:.2f},{end_scale[1]:.2f} in one frame"})
    if _visible(before) != _visible(after):
        state = "shown" if _visible(after) else "hidden"
        found.append({"kind": "VISIBILITY", "frame": second_frame, "path": path,
                      "detail": f"{state} (frame {first_frame} was the other way)"})
    return found


def _flicker(path: str, series: list) -> list[dict]:
    found: list[dict] = []
    hidden_at = None
    for frame, entry in series:
        if not _visible(entry):
            if hidden_at is None:
                hidden_at = frame
            continue
        if hidden_at is None:
            continue
        if frame - hidden_at <= FLICKER_FRAMES:
            found.append({"kind": "FLICKER", "frame": hidden_at, "path": path,
                          "detail": f"hidden f{hidden_at}, visible again f{frame}"})
        hidden_at = None
    return found


def _animation_runs(series: list) -> list[dict]:
    """Each stretch of frames one clip was named for, with every time it reported.

    A run keeps its samples as `(frame, time)` pairs rather than a bare time list: a finding has to
    name the frame the trace actually holds, and a stride that skipped a frame would otherwise
    shift it. `length` and `loop` are read from the first sample that carried them, which is what
    tells a finished one-shot apart from a stalled clip.
    """
    runs: list[dict] = []
    current: dict | None = None
    for frame, entry in series:
        anim = _anim(entry)
        name = str(anim.get("name", ""))
        animation_time = anim.get("time")
        if current is None or current["name"] != name:
            current = {"name": name, "start": frame, "end": frame,
                       "first_time": animation_time, "time": animation_time,
                       "samples": [], "length": _clip_length(anim), "loop": anim.get("loop")}
            runs.append(current)
        else:
            current["end"] = frame
            current["time"] = animation_time
            if current["length"] is None:
                current["length"] = _clip_length(anim)
            if current["loop"] is None:
                current["loop"] = anim.get("loop")
        current["samples"].append((frame, animation_time))
    return runs


def _clip_length(anim: dict) -> float | None:
    """The clip's own duration when the trace carries a usable one, else None."""
    value = anim.get("length")
    if _is_number(value) and float(value) > 0.0:
        return float(value)
    return None


def _held_at_end(run: dict, value: float) -> bool:
    """True when a finished one-shot is only parked on its last frame.

    A non-looping clip stops advancing once it reaches its length, and a trace of that reads
    exactly like a frozen clock - so the clip's own length is what settles it: past the end there
    is nothing left to play. A time short of the length, a looping clip frozen anywhere, or a trace
    with no length still is a stall, because none of those explains why the clock stopped.
    """
    length = run.get("length")
    if not _is_number(length):
        return False
    return run.get("loop") is False and value >= float(length) - 0.01


def _animation_anomalies(path: str, series: list) -> list[dict]:
    found: list[dict] = []
    for run in _animation_runs(series):
        if not run["name"] or run["end"] - run["start"] < STALL_FRAMES:
            continue
        points = [(frame, float(value)) for frame, value in run["samples"] if _is_number(value)]
        # A clip that advances for three frames and then stops reads like a normal clip when only
        # its first and last time are compared, and a loop that wraps back near its start reads
        # like a freeze the same way. Only a contiguous stretch of equal times proves the time
        # stopped, so the stretch is measured - in frames, because a heavy stride makes one
        # sample stand for several frames and a sample count would then under-report the stall.
        previous: tuple[int, float] | None = None
        froze_from: int | None = None
        reported = False
        for frame, value in points:
            if previous is not None and abs(value - previous[1]) <= 0.001:
                if froze_from is None:
                    froze_from = previous[0]
            else:
                froze_from = None
                reported = False
            stalled = froze_from is not None and frame - froze_from >= STALL_FRAMES
            if stalled and not reported and not _held_at_end(run, value):
                found.append({"kind": "STALL", "frame": froze_from, "path": path,
                              "detail": f"'{run['name']}' time froze at {value:.2f}s "
                                        f"for {frame - froze_from} frame(s)"})
                reported = True
            previous = (frame, value)
    return found


def _never_moved(series: list) -> bool:
    if len(series) <= 1 or _parked_at_clip_end(series):
        return False
    return not any(
        _moved(before, after) for (_, before), (_, after) in zip(series, series[1:])
    )


def _parked_at_clip_end(series: list) -> bool:
    """True when the whole window is one finished one-shot holding its final pose.

    Nothing moves in such a window, so a bare `_never_moved` would report the clip that just
    played as FROZEN - the same false alarm the length rule removes from STALL.
    """
    runs = [run for run in _animation_runs(series) if run["name"]]
    if len(runs) != 1:
        return False
    last = runs[0]["samples"][-1][1]
    return _is_number(last) and _held_at_end(runs[0], float(last))


def _clipped(entry: dict, width: float, height: float) -> bool:
    """True when almost all of a visible target sits outside the window."""
    if not _visible(entry):
        return False
    x, y = _xy(entry)
    box_width, box_height = _size(entry)
    if box_width <= 0.0 or box_height <= 0.0:
        return False
    inside_width = max(0.0, min(x + box_width, width) - max(x, 0.0))
    inside_height = max(0.0, min(y + box_height, height) - max(y, 0.0))
    return inside_width * inside_height < box_width * box_height * 0.1


# ------------------------------------------------------------------ drawing the filmstrip


def select_tiles(shots: list, alert_frames: set, max_tiles: int) -> list:
    """Indices into `shots` to show: the frames around a finding first, then an even spread.

    The spread has to reach the last shot. Stepping it by half a slot stopped the walk around
    the middle of the clip, so a long record was drawn as its first half twelve times over and
    the tail - where a gesture usually settles - had one tile at the end.
    """
    if len(shots) <= max_tiles:
        return list(range(len(shots)))
    if max_tiles <= 1:
        return [0]
    last = len(shots) - 1
    wanted: set = {0, last}
    alert_indices: set = set()
    for frame in sorted(alert_frames):
        nearest = min(range(len(shots)), key=lambda index: abs(shots[index][0] - frame))
        wanted.add(nearest)
        alert_indices.add(nearest)
    for slot in range(max_tiles):
        wanted.add(int(round(slot * last / float(max_tiles - 1))))
    if len(wanted) <= max_tiles:
        return sorted(wanted)
    # Over budget because findings were added: a finding keeps its tile, the rest is spread.
    keep: set = {0, last} | set(sorted(alert_indices)[: max_tiles - 2])
    for index in sorted(wanted):
        if len(keep) >= max_tiles:
            break
        keep.add(index)
    return sorted(keep)


def downscale(rgba: bytes, width: int, height: int, max_width: int) -> tuple:
    """Nearest-neighbour shrink, so a tile costs only what a reader can actually resolve."""
    if width <= max_width:
        return width, height, rgba
    factor = width / float(max_width)
    target_width = max_width
    target_height = max(1, int(round(height / factor)))
    out = bytearray(target_width * target_height * 4)
    for y in range(target_height):
        source_row = min(height - 1, int(y * factor)) * width * 4
        target_row = y * target_width * 4
        for x in range(target_width):
            source = source_row + min(width - 1, int(x * factor)) * 4
            out[target_row + x * 4:target_row + x * 4 + 4] = rgba[source:source + 4]
    return target_width, target_height, bytes(out)


def fill_rect(canvas: bytearray, width: int, height: int, x: int, y: int,
              box_width: int, box_height: int, rgb: tuple) -> None:
    pixel = bytes((rgb[0], rgb[1], rgb[2], 255))
    for row in range(max(0, y), min(height, y + box_height)):
        start = (row * width + max(0, x)) * 4
        end = (row * width + min(width, x + box_width)) * 4
        if end > start:
            canvas[start:end] = pixel * ((end - start) // 4)


def blit(canvas: bytearray, width: int, height: int, image: bytes,
         image_width: int, image_height: int, x: int, y: int) -> None:
    span = image_width * 4
    for row in range(image_height):
        target_y = y + row
        if target_y < 0 or target_y >= height:
            continue
        source = row * span
        target = (target_y * width + x) * 4
        canvas[target:target + span] = image[source:source + span]


def draw_text(canvas: bytearray, width: int, height: int, x: int, y: int,
              text: str, rgb: tuple) -> int:
    """Stamps `text` with the built-in font and returns where the next character would go."""
    cursor = x
    for character in text:
        glyph = GLYPHS.get(character, GLYPHS[" "])
        for row_index, row in enumerate(glyph):
            for column_index, cell in enumerate(row):
                if cell != "#":
                    continue
                for dy in range(LABEL_SCALE):
                    for dx in range(LABEL_SCALE):
                        pixel_x = cursor + column_index * LABEL_SCALE + dx
                        pixel_y = y + row_index * LABEL_SCALE + dy
                        if 0 <= pixel_x < width and 0 <= pixel_y < height:
                            offset = (pixel_y * width + pixel_x) * 4
                            canvas[offset] = rgb[0]
                            canvas[offset + 1] = rgb[1]
                            canvas[offset + 2] = rgb[2]
        cursor += GLYPH_ADVANCE * LABEL_SCALE
    return cursor


def _fps_of(trace: dict) -> int:
    fps = trace.get("fps")
    if isinstance(fps, (int, float)) and not isinstance(fps, bool) and fps > 0:
        return int(fps)
    return 60


def build_filmstrip(record_dir, columns: int = DEFAULT_COLUMNS,
                    max_tiles: int = DEFAULT_MAX_TILES) -> dict:
    """Tile the captured PNGs into one labelled sheet and say what it drew."""
    record_dir = pathlib.Path(record_dir)
    trace = load_trace(record_dir)
    shots = frame_shots(record_dir)
    if not shots:
        raise CaptureError(f"{record_dir}: no frames/*.png - the record stopped before its first frame")
    fps = _fps_of(trace)
    alert_frames = {item["frame"] for item in find_anomalies(trace)}
    chosen = select_tiles(shots, alert_frames, max_tiles)
    columns = max(1, min(columns, len(chosen)))
    rows = max(1, math.ceil(len(chosen) / columns))
    tiles = []
    tile_width = 0
    tile_height = 0
    for index in chosen:
        frame, path = shots[index]
        source_width, source_height, pixels = compare_snapshots.read_png(path)
        source_width, source_height, pixels = downscale(
            pixels, source_width, source_height, TILE_MAX_WIDTH
        )
        tile_width = tile_width or source_width
        tile_height = tile_height or source_height
        tiles.append((frame, pixels))
    cell_height = tile_height + LABEL_HEIGHT
    strip_width = PADDING * 2 + columns * tile_width + (columns - 1) * GAP
    strip_height = PADDING * 2 + rows * cell_height + (rows - 1) * GAP
    canvas = bytearray(strip_width * strip_height * 4)
    fill_rect(canvas, strip_width, strip_height, 0, 0, strip_width, strip_height, BACKGROUND)
    for position, (frame, pixels) in enumerate(tiles):
        column = position % columns
        row_index = position // columns
        x = PADDING + column * (tile_width + GAP)
        y = PADDING + row_index * (cell_height + GAP)
        blit(canvas, strip_width, strip_height, pixels, tile_width, tile_height, x, y)
        fill_rect(canvas, strip_width, strip_height, x, y + tile_height,
                  tile_width, LABEL_HEIGHT, LABEL_BG)
        for edge_x, edge_y, edge_w, edge_h in (
            (x, y, tile_width, 1),
            (x, y + tile_height - 1, tile_width, 1),
            (x, y, 1, tile_height),
            (x + tile_width - 1, y, 1, tile_height),
        ):
            fill_rect(canvas, strip_width, strip_height, edge_x, edge_y, edge_w, edge_h, TILE_BORDER)
        alert = frame in alert_frames
        label = f"{'!' if alert else ''}f{frame:04d} {frame / float(fps):.2f}s"
        draw_text(canvas, strip_width, strip_height, x + 3, y + tile_height + 1, label,
                  LABEL_ALERT if alert else LABEL_FG)
    out = record_dir / "filmstrip.png"
    compare_snapshots.write_png(out, strip_width, strip_height, bytes(canvas))
    return {"path": out, "shown": [frame for frame, _ in tiles], "total": len(shots),
            "columns": columns, "rows": rows, "width": strip_width, "height": strip_height}


def write_mp4(record_dir, stride) -> tuple:
    """`clip.mp4` for the human who wants motion, when ffmpeg happens to be installed."""
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        return None, "ffmpeg is not on PATH (the filmstrip and trace do not need it)"
    record_dir = pathlib.Path(record_dir)
    shots = [path for _frame, path in frame_shots(record_dir)]
    if not shots:
        return None, "no captured PNGs to encode"
    step = max(1, int(stride)) if isinstance(stride, (int, float)) and stride else 1
    out = record_dir / "clip.mp4"
    # The shots are strided (`frame_0012.png`), and ffmpeg's `image2` reader needs contiguous
    # numbering while its `glob` reader is missing from some Windows builds - so they are staged
    # under a running name instead of encoded in place.
    stage = record_dir / "clip_frames"
    try:
        shutil.rmtree(stage, ignore_errors=True)
        stage.mkdir(parents=True, exist_ok=True)
        for index, shot in enumerate(shots, start=1):
            shutil.copyfile(shot, stage / f"{index:04d}.png")
        argv = [
            ffmpeg, "-y", "-hide_banner", "-loglevel", "error",
            "-framerate", str(max(1, 60 // step)),
            "-i", str(stage / "%04d.png"),
            "-vf", "scale=iw*2:ih*2:flags=neighbor",
            "-c:v", "libx264", "-pix_fmt", "yuv420p", str(out),
        ]
        done = subprocess.run(argv, capture_output=True, text=True, check=False)
        if done.returncode != 0 or not out.is_file():
            tail = [line for line in (done.stderr or "").splitlines() if line.strip()]
            return None, tail[-1] if tail else f"ffmpeg exited {done.returncode}"
        return out, ""
    finally:
        shutil.rmtree(stage, ignore_errors=True)


# ------------------------------------------------------------------ the answer a caller reads


def _short(path: str) -> str:
    """The last two segments of a node path, so a row fits one line."""
    parts = [part for part in path.replace("\\", "/").split("/") if part]
    if not parts:
        return path or "?"
    return "/".join(parts[-2:])


def _animation_lines(series: dict) -> list:
    lines: list[str] = []
    for path, points in list(series.items())[:6]:
        runs = [run for run in _animation_runs(points) if run["name"]]
        if not runs:
            continue
        spans = ", ".join(f"{run['name']} f{run['start']}-{run['end']}" for run in runs[:4])
        lines.append(f"  {_short(path):<26} {spans}")
    return lines


def _frame_table(trace: dict, frames: list, limit: int = 6) -> list:
    """The exact values at the frames a finding names - the row a reviewer has to see."""
    wanted = set(frames[:limit])
    lines: list[str] = []
    for row in trace.get("rows", []):
        if row.get("f") not in wanted:
            continue
        for entry in row.get("n") or []:
            x, y = _xy(entry)
            scale_width, _unused = _scale(entry)
            lines.append(
                f"  f{row['f']:04d} {_short(str(entry.get('p', ''))):<24} "
                f"x{x:>7.1f} y{y:>7.1f} s{scale_width:.2f} a{_alpha(entry):.2f} "
                f"{'shown' if _visible(entry) else 'hidden'}"
            )
    return lines[:18]


def format_report(trace: dict, series: dict, strip: dict, anomalies: list) -> list:
    """The compact answer: what moved, when it settled, and every proven discontinuity."""
    fps = _fps_of(trace)
    frames = trace.get("frames")
    frames = frames if isinstance(frames, int) and frames > 0 else 1
    watched = trace.get("watch")
    watch_count = len(watched) if isinstance(watched, list) else 0
    window = _floats(trace.get("window"), 2, (1280.0, 720.0))
    lines = [
        (
            f"record: {trace.get('record', '?')}  {frames} frame(s) @{fps}fps "
            f"({frames / float(fps):.2f}s)  stride {trace.get('stride')}  watch {watch_count}  "
            f"window {window[0]:.0f}x{window[1]:.0f}"
        ),
        (
            f"filmstrip: {strip['path']}  {len(strip['shown'])} of {strip['total']} image(s), "
            f"{strip['columns']}x{strip['rows']}"
        ),
        "## Targets",
    ]
    for row in target_summaries(series)[:6]:
        if row["still"]:
            motion = "still - nothing moved at all (a frozen target is usually the bug)"
        else:
            start_x, start_y = row["start"]
            end_x, end_y = row["end"]
            motion = (
                f"({start_x:.0f},{start_y:.0f}) -> ({end_x:.0f},{end_y:.0f})  "
                f"{row['travel']:.0f}px, peak {row['peak']:.0f}px/frame, settles f{row['settle']}"
            )
        lines.append(f"  {_short(row['path']):<26} {motion}")
    animations = _animation_lines(series)
    if animations:
        lines += ["## Animation"] + animations
    lines += [f"## Findings ({len(anomalies)})"]
    if not anomalies:
        lines.append("  none - nothing in this window jumps, flickers, stalls or ends outside")
    for item in anomalies[:10]:
        lines.append(
            f"! f{item['frame']:04d} {item['kind']:<10} {_short(item['path']):<24} {item['detail']}"
        )
    if len(anomalies) > 10:
        lines.append(f"  ... {len(anomalies) - 10} more finding(s); the whole list is in trace.json")
    table = _frame_table(trace, [item["frame"] for item in anomalies])
    if table:
        lines += ["## Around the first findings"] + table
    return lines


def analyze(record_dir, columns: int = DEFAULT_COLUMNS, max_tiles: int = DEFAULT_MAX_TILES,
            mp4: bool = False) -> tuple:
    """The report text and the machine-readable answer for one record directory."""
    record_dir = pathlib.Path(record_dir)
    trace = load_trace(record_dir)
    series = samples(trace)
    anomalies = find_anomalies(trace)
    strip = build_filmstrip(record_dir, columns, max_tiles)
    lines = format_report(trace, series, strip, anomalies)
    clip = None
    if mp4:
        clip, problem = write_mp4(record_dir, trace.get("stride"))
        lines.append(f"clip: {clip}" if clip else f"clip: not written - {problem}")
    payload = {
        "record": trace.get("record"),
        "frames": trace.get("frames"),
        "stride": trace.get("stride"),
        "filmstrip": str(strip["path"]),
        "clip": str(clip) if clip else None,
        "shown": strip["shown"],
        "targets": [
            {**row, "start": list(row["start"]), "end": list(row["end"])}
            for row in target_summaries(series)
        ],
        "findings": anomalies,
    }
    return "\n".join(lines), payload


def main(argv: list) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--record", required=True, type=pathlib.Path,
                        help="the directory a `record` step wrote (trace.json + frames/)")
    parser.add_argument("--columns", type=int, default=DEFAULT_COLUMNS,
                        help="tiles per row of the filmstrip (default 4)")
    parser.add_argument("--max-tiles", type=int, default=DEFAULT_MAX_TILES,
                        help="tiles drawn into the filmstrip (default 12)")
    parser.add_argument("--mp4", action="store_true",
                        help="also encode clip.mp4 with ffmpeg, when it is installed")
    parser.add_argument("--json", type=pathlib.Path, default=None,
                        help="write the findings to JSON as well as the table")
    args = parser.parse_args(argv)
    if not args.record.is_dir():
        print(f"ERROR: no such record directory: {args.record}", file=sys.stderr)
        return 1
    try:
        report, payload = analyze(args.record, args.columns, args.max_tiles, args.mp4)
    except CaptureError as refusal:
        print(f"ERROR: {refusal}", file=sys.stderr)
        return 1
    print(report)
    if args.json is not None:
        args.json.write_text(json.dumps(payload, indent=2), encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))






