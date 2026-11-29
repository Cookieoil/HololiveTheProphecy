<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Telemetry/JsonlFileSink.gd` — `class_name JsonlFileSink` extends `TelemetrySink`

`91` lines · [back to the map](../../../CODEBASE_MAP.md)

> Stage 1 telemetry sink: appends one JSON object per line to a per-run file under user://telemetry/spool/. Every line is flushed as it is written, so a crash or…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L11 `DEFAULT_DIR: String = "user://telemetry/spool"`
- L12 `FILE_PREFIX: String = "run_"`
- L13 `FILE_SUFFIX: String = ".jsonl"`

State:
- L17 `dir_path: String = DEFAULT_DIR`
- L18 `file_path: String = ""`
- L19 `event_count: int = 0`
- L23 `_file: FileAccess = null`

Public API:
- L35-40 `open(run_id: String) -> void` — Truncates (or creates) the spool file for one run id.
- L43-48 `write_event(event: Dictionary) -> void`
- L51-53 `flush() -> void`
- L56-59 `close() -> void`
- L62-63 `is_open() -> bool`
- L67-82 `read_all() -> Array` — Reads every event back (used by the analyser and by tests).

Private:
- L27-30 `_init`
- L86-89 `_ensure_dir`

Uses: TelemetrySink
Used by: Core/Telemetry/HttpBatchSink.gd, GDTest/TelemetryTest.gd, GDTest/TelemetryUploaderTest.gd, Managers/TelemetryManager.gd, Managers/TelemetryUploader.gd
Loads: —

