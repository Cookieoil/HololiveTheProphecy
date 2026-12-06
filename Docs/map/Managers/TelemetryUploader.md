<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/TelemetryUploader.gd` — `class_name TelemetryUploader` extends `Node`

`582` lines · [back to the map](../../CODEBASE_MAP.md)

> Drains the telemetry outbox to the metric server, in the background. It picks up the per-run JSONL files HttpBatchSink leaves in user://telemetry/outbox/, POSTs…

Sections: Signals · Constants · Exports · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · (+1 more)

Signals:
- L37 `drain_finished(sent: int, failed: int, rejected: int)` — Emitted after one drain pass: `sent` files moved to the archive, `failed` kept in the outbox for a later retry, `rejected` quarantined as permanently undelivera…

Constants:
- L41 `OUTBOX_DIR: String = "user://telemetry/outbox"`
- L42 `ARCHIVE_DIR: String = "user://telemetry/archive"`
- L45 `REJECTED_DIR: String = "user://telemetry/rejected"` — Files the server refused outright (a malformed batch) are parked here instead of being retried forever, which would block every later run behind them.
- L46 `ENDPOINT_SETTING: String = "telemetry/endpoint"`
- L47 `ANON_KEY_SETTING: String = "telemetry/anon_key"`
- L50 `USER_AGENT_PRODUCT: String = "HololiveTheProphecy"` — The product token in this client's `User-Agent`, so a gateway or function log can tell the game apart from a `curl` without parsing a body.
- L55 `GAME_VERSION_SETTING: String = "application/config/version"` — Where the build's own version comes from - `application/config/version` in project.godot, the same string the game shows and the telemetry payload reports as `g…
- L57 `MAX_EVENTS: int = 500` — Events per POST; the Edge function rejects larger batches.
- L65 `MAX_BATCH_BYTES: int = 786432` — The largest request body the client will build, in UTF-8 bytes. The Edge function and the edge gateway both refuse a body past their own `MAX_BODY_BYTES` (1 MiB…
- L68 `BATCH_ENVELOPE_BYTES: int = 16` — The `{"events":[...]}` envelope, charged to `MAX_BATCH_BYTES` so the budget bounds the bytes that go on the wire rather than the events alone.
- L70 `BATCH_SEPARATOR_BYTES: int = 1` — The comma the serialiser puts between two events in the array.
- L71 `REQUEST_TIMEOUT: float = 20.0`
- L74 `RETRY_DELAY: float = 60.0` — Seconds to wait before retrying the outbox after a failed drain, and the ceiling the exponential backoff climbs to.
- L75 `RETRY_MAX_DELAY: float = 600.0`
- L80 `RETRY_JITTER: float = 0.25` — Fraction of the exponential backoff that is randomised. A fleet that all failed at the same moment (a server restart, a shared outage) would otherwise retry in…
- L84 `ARCHIVE_KEEP: int = 200` — How many delivered runs the local archive keeps. The archive is a diagnostic trail, not the record (the server holds that), so it is capped rather than left to…
- L87 `REJECTED_KEEP: int = 50` — How many quarantined runs the rejected folder keeps, so a permanently bad batch cannot grow that folder without bound.
- L90 `OUTBOX_KEEP: int = 200` — How many undelivered runs the outbox keeps. A player who returns after a long time offline must not hand the server an unbounded backlog (or fill their disk).

Exports:
- L95 `endpoint_override: String = ""` — Overrides the `telemetry/endpoint` project setting when set (tests use this).
- L97 `anon_key_override: String = ""` — Overrides the `telemetry/anon_key` project setting when set (tests use this).

State:
- L104 `telemetry_root: String = "user://telemetry"` — The folder the telemetry subdirectories live in. Defaults to the real `user://telemetry`; a suite points it at a scratch folder so it never reads or moves the p…
- L107 `archive_keep: int = ARCHIVE_KEEP` — How many delivered runs the archive keeps (see ARCHIVE_KEEP); a suite lowers it instead of creating hundreds of files.
- L109 `rejected_keep: int = REJECTED_KEEP` — How many quarantined runs the rejected folder keeps (see REJECTED_KEEP).
- L111 `outbox_keep: int = OUTBOX_KEEP` — How many undelivered runs the outbox keeps (see OUTBOX_KEEP).
- L114 `max_batch_bytes: int = MAX_BATCH_BYTES` — The POST byte budget (see MAX_BATCH_BYTES); a suite lowers it instead of building hundreds of kilobytes of events to prove a run is split by size.
- L117 `retry_jitter: float = RETRY_JITTER` — Fraction of the exponential backoff that is randomised (see RETRY_JITTER). A suite sets it to 0 so the deterministic backoff assertions stay exact.
- L121 `transport_override: Callable = Callable()` — Test seam: when set, replaces the HTTPRequest so a suite can drive response codes without a socket. `Callable(url: String, anon_key: String, body: String) -> Ar…
- L126 `overrides_are_authoritative: bool = false` — Test seam: makes `endpoint_override` and `anon_key_override` the whole configuration, so an empty override means "none" rather than "fall back to the project se…
- L129 `ignore_gates: bool = false` — Test seam: skips the headless / consent gates so a suite can exercise the drain state machine. Never set in game code.
- L131 `last_rejected: int = 0` — Diagnostics only: files quarantined by the most recent drain pass.
- L135 `_http: HTTPRequest`
- L138 `_retry_timer: Timer`
- L139 `_jitter_rng: RandomNumberGenerator`
- L140 `_busy: bool = false`
- L141 `_pending_files: PackedStringArray = PackedStringArray()`
- L142 `_current_file: String = ""`
- L143 `_current_batches: Array = []`
- L144 `_current_index: int = 0`
- L145 `_sent: int = 0`
- L146 `_failed: int = 0`
- L147 `_rejected: int = 0`
- L148 `_retry_delay: float = RETRY_DELAY`

Public API:
- L177-186 `is_enabled() -> bool` — True when an endpoint is configured and the player agreed to telemetry during this launch (a stored answer from an earlier session is not enough).
- L189-194 `endpoint() -> String`
- L197-202 `anon_key() -> String`
- L208-209 `outbox_path() -> String` — The four telemetry directories, resolved from `telemetry_root` so a suite only has to redirect one path. Each is derived from the same constant the game uses (H…
- L213-214 `archive_path() -> String` — Where a delivered run is parked (see `_archive`).
- L218-219 `rejected_path() -> String` — Where a batch the server refused outright is parked (see `_reject_current`).
- L223-224 `spool_path() -> String` — The Stage 1 spool, swept for crash orphans when a server is configured.
- L229-238 `drain() -> void` — Starts one drain pass. Safe to call often: a second call while a pass is in flight is ignored, and a disabled uploader does nothing.
- L248-253 `retry_later(min_delay: float = 0.0) -> void` — Waits, then tries the whole outbox again (a dropped connection is temporary). The wait doubles after each failed pass so a server that is down is not hammered o…
- L264-276 `retry_after_from(headers: PackedStringArray) -> float` — The `Retry-After` a throttling gateway sent, in seconds, or 0 when it sent none. Only the delta-seconds form (RFC 9110 `1*DIGIT`) is read: the HTTP-date form is…

Private:
- L152-171 `_ready`
- L282-290 `_list_files`
- L297-301 `_promote_orphans`
- L304-319 `_next_file`
- L322-342 `_read_batches`
- L345-362 `_split_batches`
- L365-376 `_post_current`
- L383-395 `_headers`
- L398-400 `_game_version`
- L405-415 `_apply_transport`
- L418-429 `_coerce_headers`
- L432-442 `_coerce_int`
- L445-452 `_apply_response`
- L455-456 `_is_success`
- L468-475 `_is_transient`
- L478-488 `_advance_batch`
- L493-497 `_archive`
- L502-509 `_reject_current`
- L514-520 `_move_to`
- L524-528 `_fail_current`
- L531-534 `_finish`
- L537-538 `_reset_backoff`
- L541-546 `_jittered_delay`
- L551-568 `_prune_dir`
- L573-579 `_on_request_completed`

Uses: JsonlFileSink, TelemetryConsent
Used by: GDTest/TelemetryTest.gd, GDTest/TelemetryUploaderTest.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

