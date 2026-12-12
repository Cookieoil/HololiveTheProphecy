#!/usr/bin/env python3
"""Regression suite for Tools/analyze_anim.py - the reader that turns a record into an answer.

    python Tools/analyze_anim_test.py

Why this exists: this tool is the only one that says an animation *broke*, and its two failure
directions are both silent. Too eager and every deal flight reads as a teleport, so the finding
nobody can act on teaches a reader to skip the list. Too lax and a 1-frame alpha snap - the whole
reason the trace samples every frame - passes as "none", which is a green tick over the bug that
was being hunted. So each finding is pinned with a capture that must raise it and one that must
not, and the filmstrip is pinned on the two things a reader uses it for: the frames around a
finding are in it, and its size is bounded no matter how long the record ran.
"""

from __future__ import annotations

import json
import pathlib
import shutil
import subprocess
import sys
import tempfile

import analyze_anim
import compare_snapshots

SCRIPT = pathlib.Path(__file__).with_name("analyze_anim.py")
WORK = pathlib.Path(tempfile.mkdtemp(prefix="analyze-anim-test-"))
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def solid(width: int, height: int, rgb: tuple = (40, 90, 140)) -> bytes:
    return bytes(rgb + (255,)) * (width * height)


def row(frame: int, x: float = 100.0, y: float = 100.0, width: float = 80.0,
        height: float = 60.0, scale: tuple = (1.0, 1.0), rot: float = 0.0,
        alpha: float = 1.0, visible: bool = True, z: int = 0, anim=None,
        path: str = "/root/Scene/Ally0") -> dict:
    entry = {
        "p": path,
        "r": [x, y, width, height],
        "s": list(scale),
        "rot": rot,
        "a": alpha,
        "v": visible,
        "z": z,
    }
    if anim is not None:
        entry["anim"] = anim
    return {"f": frame, "n": [entry]}


def capture(name: str, rows: list, frames: int = 60, stride: int = 3,
            window: tuple = (1280.0, 720.0), shots: list | None = None) -> pathlib.Path:
    record = WORK / name
    (record / "frames").mkdir(parents=True, exist_ok=True)
    trace = {
        "record": name,
        "frames": frames,
        "stride": stride,
        "fps": 60,
        "window": list(window),
        "watch": ["ally:0"],
        "legend": {"r": "global rect [x, y, width, height]"},
        "rows": rows,
    }
    (record / "trace.json").write_text(json.dumps(trace), encoding="utf-8")
    for frame in (range(0, frames, stride) if shots is None else shots):
        compare_snapshots.write_png(record / "frames" / f"frame_{frame:04d}.png",
                                    64, 36, solid(64, 36))
    return record


def kinds(findings: list) -> list:
    return [item["kind"] for item in findings]


# ------------------------------------------------------- what must NOT be a finding
clean = capture("clean", [row(frame, x=100.0 + frame * 2.0) for frame in range(60)])
trace = analyze_anim.load_trace(clean)
clean_findings = analyze_anim.find_anomalies(trace)
check("an even 2px-per-frame slide raises nothing", clean_findings == [],
      json.dumps(clean_findings)[:300])
summary = analyze_anim.target_summaries(analyze_anim.samples(trace))[0]
check("...while its travel and peak are still measured",
      abs(summary["travel"] - 118.0) < 1.0 and abs(summary["peak"] - 2.0) < 0.01,
      json.dumps({key: summary[key] for key in ("travel", "peak", "settle")}))
check("...and it is not reported as still", summary["still"] is False, str(summary["still"]))

fading = capture("fading", [row(frame, alpha=1.0 - frame * 0.02) for frame in range(30)])
fading_summary = analyze_anim.target_summaries(analyze_anim.samples(
    analyze_anim.load_trace(fading)))[0]
check("a target that only fades is not reported as still",
      fading_summary["still"] is False, str(fading_summary["still"]))

in_place = capture("in-place", [
    row(frame, anim={"name": "idle", "time": frame / 60.0}) for frame in range(20)
])
in_place_trace = analyze_anim.load_trace(in_place)
in_place_summary = analyze_anim.target_summaries(analyze_anim.samples(in_place_trace))[0]
check("...nor is an in-place clip whose playback time keeps advancing",
      in_place_summary["still"] is False
      and "FROZEN" not in kinds(analyze_anim.find_anomalies(in_place_trace)),
      str(in_place_summary["still"]))

child_rows = []
for frame in range(20):
    entry_row = row(frame)
    entry_row["n"][0]["c"] = [200.0, 150.0, 80.0, 60.0 - frame * 2.0]
    child_rows.append(entry_row)
child_trace = analyze_anim.load_trace(capture("child-union", child_rows))
child_summary = analyze_anim.target_summaries(analyze_anim.samples(child_trace))[0]
check("a child that grows while its host stays put is motion, not a frozen target",
      child_summary["still"] is False
      and "FROZEN" not in kinds(analyze_anim.find_anomalies(child_trace)),
      str(child_summary["still"]))

# ------------------------------------------------------- each finding, in both directions
teleport = capture("teleport", [row(0, x=100.0), row(1, x=380.0), row(2, x=900.0)])
teleport_findings = analyze_anim.find_anomalies(analyze_anim.load_trace(teleport))
check("a 520px jump in one frame is a TELEPORT", "TELEPORT" in kinds(teleport_findings),
      json.dumps(teleport_findings)[:300])
check("...reported on the frame it landed on, not the one it left",
      [item["frame"] for item in teleport_findings if item["kind"] == "TELEPORT"] == [2],
      json.dumps([item["frame"] for item in teleport_findings]))
check("a 280px jump of the same shape is not one (below the quarter-window threshold)",
      "TELEPORT" not in kinds(analyze_anim.find_anomalies(
          analyze_anim.load_trace(capture("small-jump", [row(0, x=100.0), row(1, x=380.0)])))),
      "")

flicker = capture("flicker", [row(frame, visible=frame != 2) for frame in range(6)])
flicker_findings = analyze_anim.find_anomalies(analyze_anim.load_trace(flicker))
check("a one-frame hide is a FLICKER", "FLICKER" in kinds(flicker_findings),
      json.dumps(flicker_findings)[:300])
check("...named at the frame it disappeared on",
      [item["frame"] for item in flicker_findings if item["kind"] == "FLICKER"] == [2], "")
check("a hide that lasts raises VISIBILITY but not FLICKER",
      "FLICKER" not in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(
          capture("long-hide", [row(frame, visible=frame < 2) for frame in range(10)])))),
      "")

alpha = capture("alpha", [row(0, alpha=0.9), row(1, alpha=0.2)])
check("an alpha snap of 0.7 in one frame is an ALPHA_POP",
      "ALPHA_POP" in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(alpha))), "")
check("a 12-frame fade is not an ALPHA_POP",
      "ALPHA_POP" not in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(
          capture("slow-fade", [row(frame, alpha=1.0 - frame * 0.07) for frame in range(12)])))),
      "")

scale = capture("scale", [row(0, scale=(1.0, 1.0)), row(1, scale=(1.9, 1.0))])
check("a scale snap of 0.9 is a SCALE_POP",
      "SCALE_POP" in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(scale))), "")

frozen = capture("frozen", [row(frame) for frame in range(20)])
check("a target that never moves is FROZEN - the usual shape of 'the animation never started'",
      "FROZEN" in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(frozen))), "")

stall = capture("stall", [row(frame, anim={"name": "idle", "time": 0.5}) for frame in range(20)])
check("a clip named for 19 frames with its time frozen is a STALL",
      "STALL" in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(stall))), "")
advancing = capture("advancing", [
    row(frame, anim={"name": "idle", "time": frame / 60.0}) for frame in range(20)
])
check("...and a clip whose time advances is not",
      "STALL" not in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(advancing))), "")

late_freeze = capture("late-freeze", [
    row(frame, anim={"name": "attack", "time": 0.5 if frame < 3 else 0.55})
    for frame in range(20)
])
check("a clip that advances for three frames and then freezes is still a STALL",
      "STALL" in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(late_freeze))), "")
wrapped = capture("loop-wrap", [
    row(frame, anim={"name": "idle", "time": (frame * 0.05) % 2.0}) for frame in range(41)
])
check("...while a loop that wraps back to the time it started on is not",
      "STALL" not in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(wrapped))), "")

check("the STALL names the first frozen frame, not the sample its count filled up on",
      [item["frame"] for item in analyze_anim.find_anomalies(analyze_anim.load_trace(late_freeze))
       if item["kind"] == "STALL"] == [3],
      json.dumps([item["frame"] for item in
                  analyze_anim.find_anomalies(analyze_anim.load_trace(late_freeze))]))

# A record with a stride leaves gaps between samples, so a count of equal samples and the elapsed
# frames they stand for disagree - the mismatch is what let a stalled clip in a light capture pass.
sparse_stall = capture("sparse-stall",
                       [row(frame, anim={"name": "idle", "time": 0.5})
                        for frame in (0, 3, 6, 9, 12, 15)], stride=3)
sparse_findings = analyze_anim.find_anomalies(analyze_anim.load_trace(sparse_stall))
check("a stalled clip sampled every third frame is still a STALL 12 elapsed frames in",
      [item["frame"] for item in sparse_findings if item["kind"] == "STALL"] == [0],
      json.dumps(sparse_findings)[:300])

# A one-shot clip that reaches its length stops advancing on purpose, so its flat time is the
# clip ending rather than the clip breaking - the reading a reader cannot argue with either way
# unless the trace carries the length.
parked = capture("parked", [
    row(frame, anim={"name": "attack", "time": 1.2, "length": 1.2, "loop": False})
    for frame in range(20)
])
parked_findings = analyze_anim.find_anomalies(analyze_anim.load_trace(parked))
check("a finished one-shot parked on its last frame is not a STALL",
      "STALL" not in kinds(parked_findings), json.dumps(parked_findings)[:300])
check("...and holding that final pose is not FROZEN either",
      "FROZEN" not in kinds(parked_findings), json.dumps(parked_findings)[:300])

parked_later = capture("parked-later", [
    row(frame, anim={"name": "attack", "time": 0.5 if frame < 8 else 1.2,
                     "length": 1.2, "loop": False})
    for frame in range(20)
])
check("...and a clip that plays out and then rests is not one either",
      "STALL" not in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(parked_later))), "")

mid_freeze = capture("mid-freeze", [
    row(frame, anim={"name": "attack", "time": 0.4, "length": 1.2, "loop": False})
    for frame in range(20)
])
check("a one-shot frozen before its own length is still a STALL",
      "STALL" in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(mid_freeze))), "")

loop_end = capture("loop-end", [
    row(frame, anim={"name": "idle", "time": 2.0, "length": 2.0, "loop": True})
    for frame in range(20)
])
loop_end_findings = analyze_anim.find_anomalies(analyze_anim.load_trace(loop_end))
check("a looping clip frozen at its length is a STALL - the loop never comes round",
      "STALL" in kinds(loop_end_findings), json.dumps(loop_end_findings)[:300])
check("...and FROZEN, because nothing else moved for it to hide behind",
      "FROZEN" in kinds(loop_end_findings), json.dumps(loop_end_findings)[:300])

unknown_loop = capture("unknown-loop", [
    row(frame, anim={"name": "idle", "time": 2.0, "length": 2.0}) for frame in range(20)
])
check("a trace with a length but no loop flag still reports the STALL rather than excusing it",
      "STALL" in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(unknown_loop))), "")

clipped = capture("clipped", [row(0, x=100.0), row(1, x=1260.0), row(2, x=1600.0)])
check("a target that rests outside the window is CLIPPED on its last frame",
      "CLIPPED" in kinds(analyze_anim.find_anomalies(analyze_anim.load_trace(clipped))), "")

# ------------------------------------------------------- the refusals
missing = WORK / "missing"
(missing / "frames").mkdir(parents=True, exist_ok=True)
try:
    analyze_anim.load_trace(missing)
    check("a directory with no trace.json is refused", False, "no error raised")
except analyze_anim.CaptureError as refusal:
    check("a directory with no trace.json is refused", "no trace.json" in str(refusal), str(refusal))
broken = WORK / "broken"
broken.mkdir(parents=True, exist_ok=True)
(broken / "trace.json").write_text("{not json", encoding="utf-8")
try:
    analyze_anim.load_trace(broken)
    check("a trace that is not JSON is refused rather than read as empty", False, "no error raised")
except analyze_anim.CaptureError as refusal:
    check("a trace that is not JSON is refused rather than read as empty",
          "JSON" in str(refusal), str(refusal))
empty = WORK / "empty"
empty.mkdir(parents=True, exist_ok=True)
(empty / "trace.json").write_text(json.dumps({"rows": {}}), encoding="utf-8")
try:
    analyze_anim.load_trace(empty)
    check("a trace whose rows are not a list is refused", False, "no error raised")
except analyze_anim.CaptureError as refusal:
    check("a trace whose rows are not a list is refused", "nothing" in str(refusal), str(refusal))
no_frames = capture("no-frames", [row(0), row(1)], frames=2, shots=[])
try:
    analyze_anim.build_filmstrip(no_frames)
    check("a record with no PNGs cannot make a filmstrip, and says which part is missing", False, "")
except analyze_anim.CaptureError as refusal:
    check("a record with no PNGs cannot make a filmstrip, and says which part is missing",
          "frames" in str(refusal), str(refusal))

# ------------------------------------------------------- the filmstrip
long_record = capture("long", [row(frame, x=100.0 + frame) for frame in range(600)],
                      frames=600, stride=3)
strip = analyze_anim.build_filmstrip(long_record, columns=4, max_tiles=12)
check("a long record is tiled to the tile cap, not one tile per shot",
      len(strip["shown"]) == 12 and strip["total"] == 200, str(strip)[:300])
check("...keeping the first and the last frame, so the window is still the window",
      strip["shown"][0] == 0 and strip["shown"][-1] == 597, str(strip["shown"]))
strip_width, strip_height, strip_pixels = compare_snapshots.read_png(strip["path"])
check("the filmstrip is a real PNG of the size it reports",
      (strip_width, strip_height) == (strip["width"], strip["height"])
      and len(strip_pixels) == strip_width * strip_height * 4,
      f"{strip_width}x{strip_height}")
check("...tall enough for a label strip under every tile, so no tile is anonymous",
      strip_height >= 3 * 36 + 3 * analyze_anim.LABEL_HEIGHT, str(strip_height))
check("...and every quarter of a long record is drawn, not just its first half",
      sum(1 for frame in strip["shown"] if frame >= 300) >= 4, str(strip["shown"]))

alert_record = capture("alert-strip", [row(frame, x=100.0 if frame < 10 else 900.0)
                                       for frame in range(60)], frames=60, stride=3)
alert_strip = analyze_anim.build_filmstrip(alert_record, columns=4, max_tiles=12)
alert_finding = analyze_anim.find_anomalies(analyze_anim.load_trace(alert_record))
nearest = min(alert_strip["shown"], key=lambda frame: abs(frame - alert_finding[0]["frame"]))
check("the filmstrip keeps a tile next to a finding instead of an arbitrary frame",
      abs(nearest - alert_finding[0]["frame"]) <= 3,
      json.dumps({"finding": alert_finding[0]["frame"], "nearest": nearest}))

check("downscaling halves a tile's width and keeps its aspect",
      analyze_anim.downscale(solid(200, 100), 200, 100, 100)[:2] == (100, 50), "")
check("...and leaves an already small tile alone",
      analyze_anim.downscale(solid(40, 20), 40, 20, 320)[:2] == (40, 20), "")

# ------------------------------------------------------- the whole answer, and the CLI
report, payload = analyze_anim.analyze(alert_record)
check("the report names the record, its filmstrip and its findings",
      "record: alert-strip" in report and "filmstrip:" in report and "## Findings (1)" in report,
      report[:400])
check("...and the JSON payload carries the same findings",
      isinstance(payload["findings"], list) and payload["findings"][0]["kind"] == "TELEPORT",
      json.dumps(payload["findings"])[:300])
check("the payload survives JSON encoding, so --json is usable", bool(json.dumps(payload)), "")

good = subprocess.run([sys.executable, str(SCRIPT), "--record", str(alert_record)],
                      capture_output=True, text=True, encoding="utf-8", errors="replace",
                      check=False)
check("the CLI prints a report and exits 0 for a capture it could read",
      good.returncode == 0 and "record: alert-strip" in good.stdout, good.stderr[-300:])
bad = subprocess.run([sys.executable, str(SCRIPT), "--record", str(WORK / "nowhere")],
                     capture_output=True, text=True, encoding="utf-8", errors="replace",
                     check=False)
check("...and exits 1, naming the directory, when there is nothing to read",
      bad.returncode == 1 and "nowhere" in bad.stderr, bad.stderr[-300:])

# ------------------------------------------------------- the optional clip
clip_record = capture("clip", [row(frame, x=100.0 + frame * 2.0) for frame in range(12)],
                      frames=12, stride=2)
clip_path, problem = analyze_anim.write_mp4(clip_record, 2)
if shutil.which("ffmpeg"):
    check("a record encodes to clip.mp4 and the staging folder it copied into is cleaned up",
          clip_path is not None and clip_path.is_file()
          and not (clip_record / "clip_frames").exists(),
          problem or str(clip_path))
else:
    check("without ffmpeg the clip is refused by name instead of raising",
          clip_path is None and "ffmpeg" in problem, problem)

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)


