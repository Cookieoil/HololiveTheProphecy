<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/TelemetryUploader.gd` — `class_name TelemetryUploader` extends `Node`

`704` lines · [back to the map](../../CODEBASE_MAP.md)

> Drains the telemetry outbox to the metric server, in the background: picks up the per-run JSONL files HttpBatchSink leaves in user://telemetry/outbox/, POSTs th…

Sections: Signals · Constants · Exports · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · (+1 more)

Signals:
- L21 `drain_finished(sent: int, failed: int, rejected: int)` — Emitted after one drain pass: `sent` files moved to the archive, `failed` kept in the outbox for a later retry, `rejected` quarantined as permanently undelivera…

Constants:
- L25 `OUTBOX_DIR: String = "user://telemetry/outbox"`
- L26 `ARCHIVE_DIR: String = "user://telemetry/archive"`
- L29 `REJECTED_DIR: String = "user://telemetry/rejected"` — Files the server refused outright (a malformed batch) are parked here instead of being retried forever, which would block every later run behind them.
- L30 `ENDPOINT_SETTING: String = "telemetry/endpoint"`
- L31 `ANON_KEY_SETTING: String = "telemetry/anon_key"`
- L34 `USER_AGENT_PRODUCT: String = "HololiveTheProphecy"` — The product token in this client's `User-Agent`, so a gateway or function log can tell the game apart from a `curl` without parsing a body.
- L39 `GAME_VERSION_SETTING: String = "application/config/version"` — Where the build's own version comes from - `application/config/version` in project.godot, the same string the game shows and the telemetry payload reports as `g…
- L43 `GZIP_FLAG: String = "telemetry_gzip_upload"` — Staged flag that switches a batch to a `Content-Encoding: gzip` body (see Core/FeatureFlags.gd). Off for a run that has not resolved it on, so the plain body is…
- L48 `UPLOAD_BUCKET: String = "telemetry-upload"` — The bucket gzip is resolved on. Unlike a gameplay experiment this is not per-run - the uploader drains files from many runs, so no run seed can describe the cli…
- L51 `HEADER_CONTENT_ENCODING: String = "Content-Encoding: gzip"` — Added to the headers only when the body really is gzip, so a tiny batch that would grow by the gzip header and trailer stays plain and keeps no misleading encod…
- L53 `MAX_EVENTS: int = 500` — Events per POST; the Edge function rejects larger batches.
- L61 `MAX_BATCH_BYTES: int = 786432` — The largest request body the client will build, in UTF-8 bytes. The Edge function and the edge gateway both refuse a body past their own `MAX_BODY_BYTES` (1 MiB…
- L64 `BATCH_ENVELOPE_BYTES: int = 16` — The `{"events":[...]}` envelope, charged to `MAX_BATCH_BYTES` so the budget bounds the bytes that go on the wire rather than the events alone.
- L66 `BATCH_SEPARATOR_BYTES: int = 1` — The comma the serialiser puts between two events in the array.
- L67 `REQUEST_TIMEOUT: float = 20.0`
- L70 `RETRY_DELAY: float = 60.0` — Seconds to wait before retrying the outbox after a failed drain, and the ceiling the exponential backoff climbs to.
- L71 `RETRY_MAX_DELAY: float = 600.0`
- L76 `RETRY_JITTER: float = 0.25` — Fraction of the exponential backoff that is randomised. A fleet that all failed at the same moment (a server restart, a shared outage) would otherwise retry in…
- L79 `MAX_AUTH_FAILURES: int = 3` — Consecutive credential refusals after which this launch stops retrying: a revoked key never heals within a session, and the queued files survive for a build tha…
- L83 `ARCHIVE_KEEP: int = 200` — How many delivered runs the local archive keeps. The archive is a diagnostic trail, not the record (the server holds that), so it is capped rather than left to…
- L86 `REJECTED_KEEP: int = 50` — How many quarantined runs the rejected folder keeps, so a permanently bad batch cannot grow that folder without bound.
- L89 `OUTBOX_KEEP: int = 200` — How many undelivered runs the outbox keeps. A player who returns after a long time offline must not hand the server an unbounded backlog (or fill their disk).

Exports:
- L94 `endpoint_override: String = ""` — Overrides the `telemetry/endpoint` project setting when set (tests use this).
- L96 `anon_key_override: String = ""` — Overrides the `telemetry/anon_key` project setting when set (tests use this).

State:
- L103 `telemetry_root: String = "user://telemetry"` — The folder the telemetry subdirectories live in. Defaults to the real `user://telemetry`; a suite points it at a scratch folder so it never reads or moves the p…
- L106 `archive_keep: int = ARCHIVE_KEEP` — How many delivered runs the archive keeps (see ARCHIVE_KEEP); a suite lowers it instead of creating hundreds of files.
- L108 `rejected_keep: int = REJECTED_KEEP` — How many quarantined runs the rejected folder keeps (see REJECTED_KEEP).
- L110 `outbox_keep: int = OUTBOX_KEEP` — How many undelivered runs the outbox keeps (see OUTBOX_KEEP).
- L113 `max_batch_bytes: int = MAX_BATCH_BYTES` — The POST byte budget (see MAX_BATCH_BYTES); a suite lowers it instead of building hundreds of kilobytes of events to prove a run is split by size.
- L116 `retry_jitter: float = RETRY_JITTER` — Fraction of the exponential backoff that is randomised (see RETRY_JITTER). A suite sets it to 0 so the deterministic backoff assertions stay exact.
- L118 `max_auth_failures: int = MAX_AUTH_FAILURES` — Consecutive credential refusals before this launch stops retrying (see MAX_AUTH_FAILURES).
- L122 `transport_override: Callable = Callable()` — Test seam: when set, replaces the HTTPRequest so a suite can drive response codes without a socket. `Callable(url: String, anon_key: String, body: String) -> Ar…
- L127 `overrides_are_authoritative: bool = false` — Test seam: makes `endpoint_override` and `anon_key_override` the whole configuration, so an empty override means "none" rather than "fall back to the project se…
- L130 `ignore_gates: bool = false` — Test seam: skips the headless / consent gates so a suite can exercise the drain state machine. Never set in game code.
- L132 `last_rejected: int = 0` — Diagnostics only: files quarantined by the most recent drain pass.
- L135 `flag_definitions: Dictionary = {}` — Test/tooling seam: the flag registry gzip reads. When empty it falls back to `DataLoader.db().flags`, so a normal run uses the same `features.json` the battle r…
- L138 `gzip_override: int = -1` — Test seam: forces gzip on (1) or off (0); -1 resolves the staged flag. A suite uses it to exercise the encoder without standing a whole database up.
- L142 `raw_transport_override: Callable = Callable()` — Test seam: receives the encoded payload so a suite can inspect the gzip header and badge without a socket. `Callable(url: String, headers: PackedStringArray, by…
- L146 `_http: HTTPRequest`
- L147 `_retry_timer: Timer`
- L148 `_jitter_rng: RandomNumberGenerator`
- L149 `_busy: bool = false`
- L150 `_orphans_promoted: bool = false`
- L151 `_pending_files: PackedStringArray = PackedStringArray()`
- L152 `_current_file: String = ""`
- L153 `_current_batches: Array = []`
- L154 `_current_index: int = 0`
- L155 `_sent: int = 0`
- L156 `_failed: int = 0`
- L157 `_rejected: int = 0`
- L158 `_retry_delay: float = RETRY_DELAY`
- L160 `_auth_failures: int = 0`
- L161 `_auth_abandoned: bool = false`

Public API:
- L185-192 `is_enabled() -> bool` — True when an endpoint is configured and the player agreed to telemetry during this launch (a stored answer from an earlier session is not enough).
- L195-200 `endpoint() -> String`
- L203-208 `anon_key() -> String`
- L214-222 `gzip_enabled() -> bool` — True when a batch should go on the wire with `Content-Encoding: gzip`. The override forces it for a suite; otherwise the staged `telemetry_gzip_upload` flag dec…
- L228-237 `encode_payload(json_body: String) -> Dictionary` — The bytes and headers one POST carries: `{bytes: PackedByteArray, headers: PackedStringArray}`. Gzip is used only when the flag is on *and* the compressed body…
- L243-244 `outbox_path() -> String` — The four telemetry directories, resolved from `telemetry_root` so a suite only has to redirect one path. Each is derived from the same constant the game uses (H…
- L248-249 `archive_path() -> String` — Where a delivered run is parked (see `_archive`).
- L253-254 `rejected_path() -> String` — Where a batch the server refused outright is parked (see `_reject_current`).
- L258-259 `spool_path() -> String` — The Stage 1 spool, swept once per launch for crash orphans when the uploader is enabled.
- L264-266 `static reset_launch_auth_state() -> void` — Test seam: forgets that this launch abandoned its credential, so one suite cannot disarm the next. Game code never calls it - a player's dead key stays dead unt…
- L273-283 `drain() -> void` — Starts one drain pass. Safe to call often: a second call while a pass is in flight is ignored, a disabled uploader does nothing, and a launch abandoned over a r…
- L293-298 `retry_later(min_delay: float = 0.0) -> void` — Waits, then tries the whole outbox again (a dropped connection is temporary). The wait doubles after each failed pass so a server that is down is not hammered o…
- L309-321 `retry_after_from(headers: PackedStringArray) -> float` — The `Retry-After` a throttling gateway sent, in seconds, or 0 when it sent none. Only the delta-seconds form (RFC 9110 `1*DIGIT`) is read: the HTTP-date form is…

Private:
- L165-179 `_ready`
- L327-335 `_list_files`
- L338-339 `_consent_granted`
- L342-347 `_promote_orphans`
- L350-372 `_next_file`
- L375-395 `_read_batches`
- L398-403 `_batches_of`
- L406-411 `_lines_of`
- L414-431 `_split_batches`
- L434-451 `_post_current`
- L454-457 `_flag_definitions`
- L460-465 `_payload_headers`
- L468-473 `_payload_bytes`
- L476-488 `_headers`
- L491-493 `_game_version`
- L496-506 `_apply_transport`
- L509-519 `_apply_raw_transport`
- L522-533 `_coerce_headers`
- L536-546 `_coerce_int`
- L549-565 `_apply_response`
- L568-569 `_is_success`
- L572-579 `_is_transient`
- L582-585 `_is_auth_refusal`
- L589-600 `_note_auth_failure`
- L603-613 `_advance_batch`
- L616-620 `_archive`
- L623-628 `_reject_current`
- L631-636 `_reject_file`
- L639-645 `_move_to`
- L648-652 `_fail_current`
- L655-658 `_finish`
- L661-662 `_reset_backoff`
- L665-670 `_jittered_delay`
- L673-690 `_prune_dir`
- L695-701 `_on_request_completed`

Uses: DataLoader, FeatureFlags, JsonlFileSink, TelemetryConsent
Used by: GDTest/TelemetryTest.gd, GDTest/TelemetryUploaderAuthTest.gd, GDTest/TelemetryUploaderTest.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/ConsentGateBinding.gd
Loads: —

