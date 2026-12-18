<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/TelemetryUploader.gd` — `class_name TelemetryUploader` extends `Node`

`657` lines · [back to the map](../../CODEBASE_MAP.md)

> Drains the telemetry outbox to the metric server, in the background: picks up the per-run JSONL files HttpBatchSink leaves in user://telemetry/outbox/, POSTs th…

Sections: Signals · Constants · Exports · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · (+1 more)

Signals:
- L20 `drain_finished(sent: int, failed: int, rejected: int)` — Emitted after one drain pass: `sent` files moved to the archive, `failed` kept in the outbox for a later retry, `rejected` quarantined as permanently undelivera…

Constants:
- L24 `OUTBOX_DIR: String = "user://telemetry/outbox"`
- L25 `ARCHIVE_DIR: String = "user://telemetry/archive"`
- L28 `REJECTED_DIR: String = "user://telemetry/rejected"` — Files the server refused outright (a malformed batch) are parked here instead of being retried forever, which would block every later run behind them.
- L29 `ENDPOINT_SETTING: String = "telemetry/endpoint"`
- L30 `ANON_KEY_SETTING: String = "telemetry/anon_key"`
- L33 `USER_AGENT_PRODUCT: String = "HololiveTheProphecy"` — The product token in this client's `User-Agent`, so a gateway or function log can tell the game apart from a `curl` without parsing a body.
- L38 `GAME_VERSION_SETTING: String = "application/config/version"` — Where the build's own version comes from - `application/config/version` in project.godot, the same string the game shows and the telemetry payload reports as `g…
- L42 `GZIP_FLAG: String = "telemetry_gzip_upload"` — Staged flag that switches a batch to a `Content-Encoding: gzip` body (see Core/FeatureFlags.gd). Off for a run that has not resolved it on, so the plain body is…
- L47 `UPLOAD_BUCKET: String = "telemetry-upload"` — The bucket gzip is resolved on. Unlike a gameplay experiment this is not per-run - the uploader drains files from many runs, so no run seed can describe the cli…
- L50 `HEADER_CONTENT_ENCODING: String = "Content-Encoding: gzip"` — Added to the headers only when the body really is gzip, so a tiny batch that would grow by the gzip header and trailer stays plain and keeps no misleading encod…
- L52 `MAX_EVENTS: int = 500` — Events per POST; the Edge function rejects larger batches.
- L60 `MAX_BATCH_BYTES: int = 786432` — The largest request body the client will build, in UTF-8 bytes. The Edge function and the edge gateway both refuse a body past their own `MAX_BODY_BYTES` (1 MiB…
- L63 `BATCH_ENVELOPE_BYTES: int = 16` — The `{"events":[...]}` envelope, charged to `MAX_BATCH_BYTES` so the budget bounds the bytes that go on the wire rather than the events alone.
- L65 `BATCH_SEPARATOR_BYTES: int = 1` — The comma the serialiser puts between two events in the array.
- L66 `REQUEST_TIMEOUT: float = 20.0`
- L69 `RETRY_DELAY: float = 60.0` — Seconds to wait before retrying the outbox after a failed drain, and the ceiling the exponential backoff climbs to.
- L70 `RETRY_MAX_DELAY: float = 600.0`
- L75 `RETRY_JITTER: float = 0.25` — Fraction of the exponential backoff that is randomised. A fleet that all failed at the same moment (a server restart, a shared outage) would otherwise retry in…
- L79 `ARCHIVE_KEEP: int = 200` — How many delivered runs the local archive keeps. The archive is a diagnostic trail, not the record (the server holds that), so it is capped rather than left to…
- L82 `REJECTED_KEEP: int = 50` — How many quarantined runs the rejected folder keeps, so a permanently bad batch cannot grow that folder without bound.
- L85 `OUTBOX_KEEP: int = 200` — How many undelivered runs the outbox keeps. A player who returns after a long time offline must not hand the server an unbounded backlog (or fill their disk).

Exports:
- L90 `endpoint_override: String = ""` — Overrides the `telemetry/endpoint` project setting when set (tests use this).
- L92 `anon_key_override: String = ""` — Overrides the `telemetry/anon_key` project setting when set (tests use this).

State:
- L99 `telemetry_root: String = "user://telemetry"` — The folder the telemetry subdirectories live in. Defaults to the real `user://telemetry`; a suite points it at a scratch folder so it never reads or moves the p…
- L102 `archive_keep: int = ARCHIVE_KEEP` — How many delivered runs the archive keeps (see ARCHIVE_KEEP); a suite lowers it instead of creating hundreds of files.
- L104 `rejected_keep: int = REJECTED_KEEP` — How many quarantined runs the rejected folder keeps (see REJECTED_KEEP).
- L106 `outbox_keep: int = OUTBOX_KEEP` — How many undelivered runs the outbox keeps (see OUTBOX_KEEP).
- L109 `max_batch_bytes: int = MAX_BATCH_BYTES` — The POST byte budget (see MAX_BATCH_BYTES); a suite lowers it instead of building hundreds of kilobytes of events to prove a run is split by size.
- L112 `retry_jitter: float = RETRY_JITTER` — Fraction of the exponential backoff that is randomised (see RETRY_JITTER). A suite sets it to 0 so the deterministic backoff assertions stay exact.
- L116 `transport_override: Callable = Callable()` — Test seam: when set, replaces the HTTPRequest so a suite can drive response codes without a socket. `Callable(url: String, anon_key: String, body: String) -> Ar…
- L121 `overrides_are_authoritative: bool = false` — Test seam: makes `endpoint_override` and `anon_key_override` the whole configuration, so an empty override means "none" rather than "fall back to the project se…
- L124 `ignore_gates: bool = false` — Test seam: skips the headless / consent gates so a suite can exercise the drain state machine. Never set in game code.
- L126 `last_rejected: int = 0` — Diagnostics only: files quarantined by the most recent drain pass.
- L129 `flag_definitions: Dictionary = {}` — Test/tooling seam: the flag registry gzip reads. When empty it falls back to `DataLoader.db().flags`, so a normal run uses the same `features.json` the battle r…
- L132 `gzip_override: int = -1` — Test seam: forces gzip on (1) or off (0); -1 resolves the staged flag. A suite uses it to exercise the encoder without standing a whole database up.
- L136 `raw_transport_override: Callable = Callable()` — Test seam: receives the encoded payload so a suite can inspect the gzip header and badge without a socket. `Callable(url: String, headers: PackedStringArray, by…
- L140 `_http: HTTPRequest`
- L141 `_retry_timer: Timer`
- L142 `_jitter_rng: RandomNumberGenerator`
- L143 `_busy: bool = false`
- L144 `_orphans_promoted: bool = false`
- L145 `_pending_files: PackedStringArray = PackedStringArray()`
- L146 `_current_file: String = ""`
- L147 `_current_batches: Array = []`
- L148 `_current_index: int = 0`
- L149 `_sent: int = 0`
- L150 `_failed: int = 0`
- L151 `_rejected: int = 0`
- L152 `_retry_delay: float = RETRY_DELAY`

Public API:
- L176-183 `is_enabled() -> bool` — True when an endpoint is configured and the player agreed to telemetry during this launch (a stored answer from an earlier session is not enough).
- L186-191 `endpoint() -> String`
- L194-199 `anon_key() -> String`
- L205-213 `gzip_enabled() -> bool` — True when a batch should go on the wire with `Content-Encoding: gzip`. The override forces it for a suite; otherwise the staged `telemetry_gzip_upload` flag dec…
- L219-228 `encode_payload(json_body: String) -> Dictionary` — The bytes and headers one POST carries: `{bytes: PackedByteArray, headers: PackedStringArray}`. Gzip is used only when the flag is on *and* the compressed body…
- L234-235 `outbox_path() -> String` — The four telemetry directories, resolved from `telemetry_root` so a suite only has to redirect one path. Each is derived from the same constant the game uses (H…
- L239-240 `archive_path() -> String` — Where a delivered run is parked (see `_archive`).
- L244-245 `rejected_path() -> String` — Where a batch the server refused outright is parked (see `_reject_current`).
- L249-250 `spool_path() -> String` — The Stage 1 spool, swept once per launch for crash orphans when the uploader is enabled.
- L256-266 `drain() -> void` — Starts one drain pass. Safe to call often: a second call while a pass is in flight is ignored, and a disabled uploader does nothing. The first pass of a launch…
- L276-281 `retry_later(min_delay: float = 0.0) -> void` — Waits, then tries the whole outbox again (a dropped connection is temporary). The wait doubles after each failed pass so a server that is down is not hammered o…
- L292-304 `retry_after_from(headers: PackedStringArray) -> float` — The `Retry-After` a throttling gateway sent, in seconds, or 0 when it sent none. Only the delta-seconds form (RFC 9110 `1*DIGIT`) is read: the HTTP-date form is…

Private:
- L156-170 `_ready`
- L310-318 `_list_files`
- L321-322 `_consent_granted`
- L325-330 `_promote_orphans`
- L333-355 `_next_file`
- L358-378 `_read_batches`
- L381-386 `_batches_of`
- L389-394 `_lines_of`
- L397-414 `_split_batches`
- L417-434 `_post_current`
- L437-440 `_flag_definitions`
- L443-448 `_payload_headers`
- L451-456 `_payload_bytes`
- L459-471 `_headers`
- L474-476 `_game_version`
- L479-489 `_apply_transport`
- L492-502 `_apply_raw_transport`
- L505-516 `_coerce_headers`
- L519-529 `_coerce_int`
- L532-539 `_apply_response`
- L542-543 `_is_success`
- L546-553 `_is_transient`
- L556-566 `_advance_batch`
- L569-573 `_archive`
- L576-581 `_reject_current`
- L584-589 `_reject_file`
- L592-598 `_move_to`
- L601-605 `_fail_current`
- L608-611 `_finish`
- L614-615 `_reset_backoff`
- L618-623 `_jittered_delay`
- L626-643 `_prune_dir`
- L648-654 `_on_request_completed`

Uses: DataLoader, FeatureFlags, JsonlFileSink, TelemetryConsent
Used by: GDTest/TelemetryTest.gd, GDTest/TelemetryUploaderTest.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/ConsentGateBinding.gd
Loads: —

