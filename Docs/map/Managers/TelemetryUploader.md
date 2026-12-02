<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/TelemetryUploader.gd` — `class_name TelemetryUploader` extends `Node`

`476` lines · [back to the map](../../CODEBASE_MAP.md)

> Drains the telemetry outbox to the metric server, in the background. It picks up the per-run JSONL files HttpBatchSink leaves in user://telemetry/outbox/, POSTs…

Sections: Signals · Constants · Exports · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · (+1 more)

Signals:
- L26 `drain_finished(sent: int, failed: int, rejected: int)` — Emitted after one drain pass: `sent` files moved to the archive, `failed` kept in the outbox for a later retry, `rejected` quarantined as permanently undelivera…

Constants:
- L30 `OUTBOX_DIR: String = "user://telemetry/outbox"`
- L31 `ARCHIVE_DIR: String = "user://telemetry/archive"`
- L34 `REJECTED_DIR: String = "user://telemetry/rejected"` — Files the server refused outright (a malformed batch) are parked here instead of being retried forever, which would block every later run behind them.
- L35 `ENDPOINT_SETTING: String = "telemetry/endpoint"`
- L36 `ANON_KEY_SETTING: String = "telemetry/anon_key"`
- L38 `MAX_EVENTS: int = 500` — Events per POST; the Edge function rejects larger batches.
- L39 `REQUEST_TIMEOUT: float = 20.0`
- L42 `RETRY_DELAY: float = 60.0` — Seconds to wait before retrying the outbox after a failed drain, and the ceiling the exponential backoff climbs to.
- L43 `RETRY_MAX_DELAY: float = 600.0`
- L47 `ARCHIVE_KEEP: int = 200` — How many delivered runs the local archive keeps. The archive is a diagnostic trail, not the record (the server holds that), so it is capped rather than left to…

Exports:
- L52 `endpoint_override: String = ""` — Overrides the `telemetry/endpoint` project setting when set (tests use this).
- L54 `anon_key_override: String = ""` — Overrides the `telemetry/anon_key` project setting when set (tests use this).

State:
- L61 `telemetry_root: String = "user://telemetry"` — The folder the telemetry subdirectories live in. Defaults to the real `user://telemetry`; a suite points it at a scratch folder so it never reads or moves the p…
- L64 `archive_keep: int = ARCHIVE_KEEP` — How many delivered runs the archive keeps (see ARCHIVE_KEEP); a suite lowers it instead of creating hundreds of files.
- L68 `transport_override: Callable = Callable()` — Test seam: when set, replaces the HTTPRequest so a suite can drive response codes without a socket. `Callable(url: String, anon_key: String, body: String) -> Ar…
- L71 `ignore_gates: bool = false` — Test seam: skips the headless / consent gates so a suite can exercise the drain state machine. Never set in game code.
- L73 `last_rejected: int = 0` — Diagnostics only: files quarantined by the most recent drain pass.
- L77 `_http: HTTPRequest`
- L80 `_retry_timer: Timer`
- L81 `_busy: bool = false`
- L82 `_pending_files: PackedStringArray = PackedStringArray()`
- L83 `_current_file: String = ""`
- L84 `_current_batches: Array = []`
- L85 `_current_index: int = 0`
- L86 `_sent: int = 0`
- L87 `_failed: int = 0`
- L88 `_rejected: int = 0`
- L89 `_retry_delay: float = RETRY_DELAY`

Public API:
- L116-125 `is_enabled() -> bool` — True when an endpoint is configured and the player agreed to telemetry during this launch (a stored answer from an earlier session is not enough).
- L128-131 `endpoint() -> String`
- L134-137 `anon_key() -> String`
- L143-144 `outbox_path() -> String` — The four telemetry directories, resolved from `telemetry_root` so a suite only has to redirect one path. Each is derived from the same constant the game uses (H…
- L148-149 `archive_path() -> String` — Where a delivered run is parked (see `_archive`).
- L153-154 `rejected_path() -> String` — Where a batch the server refused outright is parked (see `_reject_current`).
- L158-159 `spool_path() -> String` — The Stage 1 spool, swept for crash orphans when a server is configured.
- L164-172 `drain() -> void` — Starts one drain pass. Safe to call often: a second call while a pass is in flight is ignored, and a disabled uploader does nothing.
- L414-419 `retry_later(min_delay: float = 0.0) -> void` — Waits, then tries the whole outbox again (a dropped connection is temporary). The wait doubles after each failed pass so a server that is down is not hammered o…
- L427-436 `retry_after_from(headers: PackedStringArray) -> float` — The `Retry-After` a throttling gateway sent, in seconds, or 0 when it sent none. Only the delta-seconds form is read: the HTTP-date form is rare for a rate limi…

Private:
- L93-110 `_ready`
- L178-186 `_list_files`
- L193-197 `_promote_orphans`
- L200-215 `_next_file`
- L218-243 `_read_batches`
- L246-257 `_post_current`
- L265-273 `_headers`
- L278-288 `_apply_transport`
- L291-302 `_coerce_headers`
- L305-315 `_coerce_int`
- L318-325 `_apply_response`
- L328-329 `_is_success`
- L341-348 `_is_transient`
- L351-361 `_advance_batch`
- L366-370 `_archive`
- L375-381 `_reject_current`
- L386-392 `_move_to`
- L396-400 `_fail_current`
- L403-406 `_finish`
- L439-440 `_reset_backoff`
- L445-462 `_prune_archive`
- L467-473 `_on_request_completed`

Uses: JsonlFileSink, TelemetryConsent
Used by: GDTest/TelemetryTest.gd, GDTest/TelemetryUploaderTest.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

