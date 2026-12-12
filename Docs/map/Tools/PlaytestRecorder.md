<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRecorder.gd` — `class_name PlaytestRecorder` extends `RefCounted`

`252` lines · [back to the map](../../CODEBASE_MAP.md)

> Samples one `record` step: a trace row per frame per watched target, plus a downscaled PNG every stride frames, written together under `<output>/records/<name>`…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L16 `TRACE_NAME: String = "trace.json"`
- L17 `FRAMES_DIR_NAME: String = "frames"`
- L18 `FRAME_PREFIX: String = "frame"`
- L19 `RECORDS_DIR_NAME: String = "records"`
- L20 `FPS: int = 60`
- L23 `DOWNSCALE: int = 4` — PNGs are written at a quarter of the window: a tile only has to be readable, and `shot` is the step for a full-resolution frame.
- L24 `LEGEND: Dictionary = {`

State:
- L44 `_output_abs: String = ""`
- L45 `_resolve: Callable`
- L46 `_viewport: Viewport`
- L47 `_records: Array[Dictionary] = []`

Public API:
- L53-56 `setup(output_abs: String, resolve: Callable, viewport: Viewport) -> void` — Hands the recorder the capture root, the runner's target resolver and the viewport to read frames from. Call once, before the first `record` step.
- L60-61 `records() -> Array[Dictionary]` — The manifest rows for every record this run wrote, in the order the steps ran.
- L65-118 `record(step: Dictionary) -> Dictionary` — Captures one step and answers `{ok, detail}`, the shape `PlaytestRunner._record` logs.

Private:
- L122-123 `_failure`
- L126-134 `_trace_row`
- L137-153 `_node_trace`
- L156-168 `_animation_trace`
- L174-195 `_spine_trace`
- L198-204 `_node_with_method`
- L207-212 `_playing_animation`
- L215-225 `_number_of`
- L228-235 `_save_frame`
- L238-241 `_window`
- L244-250 `_write_json`

Uses: PlaytestActions
Used by: Tools/PlaytestRunner.gd
Loads: —

