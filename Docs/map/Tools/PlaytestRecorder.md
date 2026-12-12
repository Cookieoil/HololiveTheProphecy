<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRecorder.gd` — `class_name PlaytestRecorder` extends `RefCounted`

`304` lines · [back to the map](../../CODEBASE_MAP.md)

> Samples one `record` step: a trace row per frame per watched target, plus a downscaled PNG every stride frames, written together under `<output>/records/<name>`…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L21 `TRACE_NAME: String = "trace.json"`
- L22 `FRAMES_DIR_NAME: String = "frames"`
- L23 `FRAME_PREFIX: String = "frame"`
- L24 `RECORDS_DIR_NAME: String = "records"`
- L25 `FPS: int = 60`
- L28 `DOWNSCALE: int = 4` — PNGs are written at a quarter of the window: a tile only has to be readable, and `shot` is the step for a full-resolution frame.
- L31 `DESCENDANT_PROBE_LIMIT: int = 64` — How many visible children one row reads. A card's visual root sits near the top of its own subtree, so the cap bounds a 600-frame record's cost without ever mis…
- L32 `LEGEND: Dictionary = {`

State:
- L54 `_output_abs: String = ""`
- L55 `_resolve: Callable`
- L56 `_viewport: Viewport`
- L57 `_records: Array[Dictionary] = []`

Public API:
- L63-66 `setup(output_abs: String, resolve: Callable, viewport: Viewport) -> void` — Hands the recorder the capture root, the runner's target resolver and the viewport to read frames from. Call once, before the first `record` step.
- L70-71 `records() -> Array[Dictionary]` — The manifest rows for every record this run wrote, in the order the steps ran.
- L75-128 `record(step: Dictionary) -> Dictionary` — Captures one step and answers `{ok, detail}`, the shape `PlaytestRunner._record` logs.

Private:
- L132-133 `_failure`
- L136-144 `_trace_row`
- L147-172 `_node_trace`
- L175-191 `_child_bounds`
- L194-208 `_animation_trace`
- L211-237 `_spine_trace`
- L240-246 `_node_with_method`
- L249-254 `_playing_animation`
- L257-267 `_number_of`
- L270-277 `_bool_of`
- L280-287 `_save_frame`
- L290-293 `_window`
- L296-302 `_write_json`

Uses: PlaytestActions
Used by: GDTest/PlaytestRecorderTest.gd, Tools/PlaytestRunner.gd
Loads: —

