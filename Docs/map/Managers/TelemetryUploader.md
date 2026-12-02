<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/TelemetryUploader.gd` — `class_name TelemetryUploader` extends `Node`

`552` lines · [back to the map](../../CODEBASE_MAP.md)

> Drains the telemetry outbox to the metric server, in the background. It picks up the per-run JSONL files HttpBatchSink leaves in user://telemetry/outbox/, POSTs…

Sections: Signals · Constants · Exports · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · (+1 more)

Signals:
- L32 `drain_finished(sent: int, failed: int, rejected: int)` — Emitted after one drain pass: `sent` files moved to the archive, `failed` kept in the outbox for a later retry, `rejected` quarantined as permanently undelivera…

Constants:
- L36 `OUTBOX_DIR: String = "user://telemetry/outbox"`
- L37 `ARCHIVE_DIR: String = "user://telemetry/archive"`
- L40 `REJECTED_DIR: String = "user://telemetry/rejected"` — Files the server refused outright (a malformed batch) are parked here instead of being retried forever, which would block every later run behind them.
- L41 `ENDPOINT_SETTING: String = "telemetry/endpoint"`
- L42 `ANON_KEY_SETTING: String = "telemetry/anon_key"`
- L44 `MAX_EVENTS: int = 500` — Events per POST; the Edge function rejects larger batches.
- L52 `MAX_BATCH_BYTES: int = 786432` — The largest request body the client will build, in UTF-8 bytes. The Edge function and the edge gateway both refuse a body past their own `MAX_BODY_BYTES` (1 MiB…
- L55 `BATCH_ENVELOPE_BYTES: int = 16` — The `{"events":[...]}` envelope, charged to `MAX_BATCH_BYTES` so the budget bounds the bytes that go on the wire rather than the events alone.
- L57 `BATCH_SEPARATOR_BYTES: int = 1` — The comma the serialiser puts between two events in the array.
- L58 `REQUEST_TIMEOUT: float = 20.0`
- L61 `RETRY_DELAY: float = 60.0` — Seconds to wait before retrying the outbox after a failed drain, and the ceiling the exponential backoff climbs to.
- L62 `RETRY_MAX_DELAY: float = 600.0`
- L67 `RETRY_JITTER: float = 0.25` — Fraction of the exponential backoff that is randomised. A fleet that all failed at the same moment (a server restart, a shared outage) would otherwise retry in…
- L71 `ARCHIVE_KEEP: int = 200` — How many delivered runs the local archive keeps. The archive is a diagnostic trail, not the record (the server holds that), so it is capped rather than left to…
- L74 `REJECTED_KEEP: int = 50` — How many quarantined runs the rejected folder keeps, so a permanently bad batch cannot grow that folder without bound.
- L77 `OUTBOX_KEEP: int = 200` — How many undelivered runs the outbox keeps. A player who returns after a long time offline must not hand the server an unbounded backlog (or fill their disk).

Exports:
- L82 `endpoint_override: String = ""` — Overrides the `telemetry/endpoint` project setting when set (tests use this).
- L84 `anon_key_override: String = ""` — Overrides the `telemetry/anon_key` project setting when set (tests use this).

State:
- L91 `telemetry_root: String = "user://telemetry"` — The folder the telemetry subdirectories live in. Defaults to the real `user://telemetry`; a suite points it at a scratch folder so it never reads or moves the p…
- L94 `archive_keep: int = ARCHIVE_KEEP` — How many delivered runs the archive keeps (see ARCHIVE_KEEP); a suite lowers it instead of creating hundreds of files.
- L96 `rejected_keep: int = REJECTED_KEEP` — How many quarantined runs the rejected folder keeps (see REJECTED_KEEP).
- L98 `outbox_keep: int = OUTBOX_KEEP` — How many undelivered runs the outbox keeps (see OUTBOX_KEEP).
- L101 `max_batch_bytes: int = MAX_BATCH_BYTES` — The POST byte budget (see MAX_BATCH_BYTES); a suite lowers it instead of building hundreds of kilobytes of events to prove a run is split by size.
- L104 `retry_jitter: float = RETRY_JITTER` — Fraction of the exponential backoff that is randomised (see RETRY_JITTER). A suite sets it to 0 so the deterministic backoff assertions stay exact.
- L108 `transport_override: Callable = Callable()` — Test seam: when set, replaces the HTTPRequest so a suite can drive response codes without a socket. `Callable(url: String, anon_key: String, body: String) -> Ar…
- L111 `ignore_gates: bool = false` — Test seam: skips the headless / consent gates so a suite can exercise the drain state machine. Never set in game code.
- L113 `last_rejected: int = 0` — Diagnostics only: files quarantined by the most recent drain pass.
- L117 `_http: HTTPRequest`
- L120 `_retry_timer: Timer`
- L121 `_jitter_rng: RandomNumberGenerator`
- L122 `_busy: bool = false`
- L123 `_pending_files: PackedStringArray = PackedStringArray()`
- L124 `_current_file: String = ""`
- L125 `_current_batches: Array = []`
- L126 `_current_index: int = 0`
- L127 `_sent: int = 0`
- L128 `_failed: int = 0`
- L129 `_rejected: int = 0`
- L130 `_retry_delay: float = RETRY_DELAY`

Public API:
- L159-168 `is_enabled() -> bool` — True when an endpoint is configured and the player agreed to telemetry during this launch (a stored answer from an earlier session is not enough).
- L171-174 `endpoint() -> String`
- L177-180 `anon_key() -> String`
- L186-187 `outbox_path() -> String` — The four telemetry directories, resolved from `telemetry_root` so a suite only has to redirect one path. Each is derived from the same constant the game uses (H…
- L191-192 `archive_path() -> String` — Where a delivered run is parked (see `_archive`).
- L196-197 `rejected_path() -> String` — Where a batch the server refused outright is parked (see `_reject_current`).
- L201-202 `spool_path() -> String` — The Stage 1 spool, swept for crash orphans when a server is configured.
- L207-216 `drain() -> void` — Starts one drain pass. Safe to call often: a second call while a pass is in flight is ignored, and a disabled uploader does nothing.
- L226-231 `retry_later(min_delay: float = 0.0) -> void` — Waits, then tries the whole outbox again (a dropped connection is temporary). The wait doubles after each failed pass so a server that is down is not hammered o…
- L242-254 `retry_after_from(headers: PackedStringArray) -> float` — The `Retry-After` a throttling gateway sent, in seconds, or 0 when it sent none. Only the delta-seconds form (RFC 9110 `1*DIGIT`) is read: the HTTP-date form is…

Private:
- L134-153 `_ready`
- L260-268 `_list_files`
- L275-279 `_promote_orphans`
- L282-297 `_next_file`
- L300-320 `_read_batches`
- L323-340 `_split_batches`
- L343-354 `_post_current`
- L362-370 `_headers`
- L375-385 `_apply_transport`
- L388-399 `_coerce_headers`
- L402-412 `_coerce_int`
- L415-422 `_apply_response`
- L425-426 `_is_success`
- L438-445 `_is_transient`
- L448-458 `_advance_batch`
- L463-467 `_archive`
- L472-479 `_reject_current`
- L484-490 `_move_to`
- L494-498 `_fail_current`
- L501-504 `_finish`
- L507-508 `_reset_backoff`
- L511-516 `_jittered_delay`
- L521-538 `_prune_dir`
- L543-549 `_on_request_completed`

Uses: JsonlFileSink, TelemetryConsent
Used by: GDTest/TelemetryTest.gd, GDTest/TelemetryUploaderTest.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

