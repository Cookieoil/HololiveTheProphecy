<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/TelemetryUploader.gd` — `class_name TelemetryUploader` extends `Node`

`521` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L45 `REQUEST_TIMEOUT: float = 20.0`
- L48 `RETRY_DELAY: float = 60.0` — Seconds to wait before retrying the outbox after a failed drain, and the ceiling the exponential backoff climbs to.
- L49 `RETRY_MAX_DELAY: float = 600.0`
- L54 `RETRY_JITTER: float = 0.25` — Fraction of the exponential backoff that is randomised. A fleet that all failed at the same moment (a server restart, a shared outage) would otherwise retry in…
- L58 `ARCHIVE_KEEP: int = 200` — How many delivered runs the local archive keeps. The archive is a diagnostic trail, not the record (the server holds that), so it is capped rather than left to…
- L61 `REJECTED_KEEP: int = 50` — How many quarantined runs the rejected folder keeps, so a permanently bad batch cannot grow that folder without bound.
- L64 `OUTBOX_KEEP: int = 200` — How many undelivered runs the outbox keeps. A player who returns after a long time offline must not hand the server an unbounded backlog (or fill their disk).

Exports:
- L69 `endpoint_override: String = ""` — Overrides the `telemetry/endpoint` project setting when set (tests use this).
- L71 `anon_key_override: String = ""` — Overrides the `telemetry/anon_key` project setting when set (tests use this).

State:
- L78 `telemetry_root: String = "user://telemetry"` — The folder the telemetry subdirectories live in. Defaults to the real `user://telemetry`; a suite points it at a scratch folder so it never reads or moves the p…
- L81 `archive_keep: int = ARCHIVE_KEEP` — How many delivered runs the archive keeps (see ARCHIVE_KEEP); a suite lowers it instead of creating hundreds of files.
- L83 `rejected_keep: int = REJECTED_KEEP` — How many quarantined runs the rejected folder keeps (see REJECTED_KEEP).
- L85 `outbox_keep: int = OUTBOX_KEEP` — How many undelivered runs the outbox keeps (see OUTBOX_KEEP).
- L88 `retry_jitter: float = RETRY_JITTER` — Fraction of the exponential backoff that is randomised (see RETRY_JITTER). A suite sets it to 0 so the deterministic backoff assertions stay exact.
- L92 `transport_override: Callable = Callable()` — Test seam: when set, replaces the HTTPRequest so a suite can drive response codes without a socket. `Callable(url: String, anon_key: String, body: String) -> Ar…
- L95 `ignore_gates: bool = false` — Test seam: skips the headless / consent gates so a suite can exercise the drain state machine. Never set in game code.
- L97 `last_rejected: int = 0` — Diagnostics only: files quarantined by the most recent drain pass.
- L101 `_http: HTTPRequest`
- L104 `_retry_timer: Timer`
- L105 `_jitter_rng: RandomNumberGenerator`
- L106 `_busy: bool = false`
- L107 `_pending_files: PackedStringArray = PackedStringArray()`
- L108 `_current_file: String = ""`
- L109 `_current_batches: Array = []`
- L110 `_current_index: int = 0`
- L111 `_sent: int = 0`
- L112 `_failed: int = 0`
- L113 `_rejected: int = 0`
- L114 `_retry_delay: float = RETRY_DELAY`

Public API:
- L143-152 `is_enabled() -> bool` — True when an endpoint is configured and the player agreed to telemetry during this launch (a stored answer from an earlier session is not enough).
- L155-158 `endpoint() -> String`
- L161-164 `anon_key() -> String`
- L170-171 `outbox_path() -> String` — The four telemetry directories, resolved from `telemetry_root` so a suite only has to redirect one path. Each is derived from the same constant the game uses (H…
- L175-176 `archive_path() -> String` — Where a delivered run is parked (see `_archive`).
- L180-181 `rejected_path() -> String` — Where a batch the server refused outright is parked (see `_reject_current`).
- L185-186 `spool_path() -> String` — The Stage 1 spool, swept for crash orphans when a server is configured.
- L191-200 `drain() -> void` — Starts one drain pass. Safe to call often: a second call while a pass is in flight is ignored, and a disabled uploader does nothing.
- L210-215 `retry_later(min_delay: float = 0.0) -> void` — Waits, then tries the whole outbox again (a dropped connection is temporary). The wait doubles after each failed pass so a server that is down is not hammered o…
- L226-238 `retry_after_from(headers: PackedStringArray) -> float` — The `Retry-After` a throttling gateway sent, in seconds, or 0 when it sent none. Only the delta-seconds form (RFC 9110 `1*DIGIT`) is read: the HTTP-date form is…

Private:
- L118-137 `_ready`
- L244-252 `_list_files`
- L259-263 `_promote_orphans`
- L266-281 `_next_file`
- L284-309 `_read_batches`
- L312-323 `_post_current`
- L331-339 `_headers`
- L344-354 `_apply_transport`
- L357-368 `_coerce_headers`
- L371-381 `_coerce_int`
- L384-391 `_apply_response`
- L394-395 `_is_success`
- L407-414 `_is_transient`
- L417-427 `_advance_batch`
- L432-436 `_archive`
- L441-448 `_reject_current`
- L453-459 `_move_to`
- L463-467 `_fail_current`
- L470-473 `_finish`
- L476-477 `_reset_backoff`
- L480-485 `_jittered_delay`
- L490-507 `_prune_dir`
- L512-518 `_on_request_completed`

Uses: JsonlFileSink, TelemetryConsent
Used by: GDTest/TelemetryTest.gd, GDTest/TelemetryUploaderTest.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

