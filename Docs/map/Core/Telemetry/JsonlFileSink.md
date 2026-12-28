<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Telemetry/JsonlFileSink.gd` — `class_name JsonlFileSink` extends `TelemetrySink`

`125` lines · [back to the map](../../../CODEBASE_MAP.md)

> Stage 1 telemetry sink: appends one JSON object per line to a per-run file under user://telemetry/spool/. Every line is flushed as it is written, so a crash or…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L11 `DEFAULT_DIR: String = "user://telemetry/spool"`
- L12 `FILE_PREFIX: String = "run_"`
- L13 `FILE_SUFFIX: String = ".jsonl"`
- L17 `SPOOL_KEEP: int = 200` — How many runs the local spool keeps. A run bound for the server is promoted to the outbox in `close()`, so this only bites a local-only player, whose spool is t…

State:
- L21 `dir_path: String = DEFAULT_DIR`
- L22 `file_path: String = ""`
- L23 `event_count: int = 0`
- L26 `spool_keep: int = SPOOL_KEEP` — How many runs the spool keeps (see SPOOL_KEEP); a suite lowers it instead of creating hundreds of files.
- L30 `_file: FileAccess = null`

Public API:
- L42-48 `open(run_id: String) -> void` — Truncates (or creates) the spool file for one run id.
- L51-56 `write_event(event: Dictionary) -> void`
- L59-61 `flush() -> void`
- L64-67 `close() -> void`
- L70-71 `is_open() -> bool`
- L75-90 `read_all() -> Array` — Reads every event back (used by the analyser and by tests).

Private:
- L34-37 `_init`
- L94-117 `_prune_spool`
- L120-123 `_ensure_dir`

Uses: TelemetrySink
Used by: Core/Telemetry/HttpBatchSink.gd, GDTest/TelemetryTest.gd, GDTest/TelemetryUploaderAuthTest.gd, GDTest/TelemetryUploaderTest.gd, Managers/TelemetryManager.gd, Managers/TelemetryUploader.gd
Loads: —

