<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/TelemetryUploader.gd` — `class_name TelemetryUploader` extends `Node`

`681` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L42 `HEADER_CONTENT_ENCODING: String = "Content-Encoding: gzip"` — Added to the headers only when the body really is gzip, so a tiny batch that would grow by the gzip header and trailer stays plain and keeps no misleading encod…
- L44 `MAX_EVENTS: int = 500` — Events per POST; the Edge function rejects larger batches.
- L52 `MAX_BATCH_BYTES: int = 786432` — The largest request body the client will build, in UTF-8 bytes. The Edge function and the edge gateway both refuse a body past their own `MAX_BODY_BYTES` (1 MiB…
- L55 `BATCH_ENVELOPE_BYTES: int = 16` — The `{"events":[...]}` envelope, charged to `MAX_BATCH_BYTES` so the budget bounds the bytes that go on the wire rather than the events alone.
- L57 `BATCH_SEPARATOR_BYTES: int = 1` — The comma the serialiser puts between two events in the array.
- L58 `REQUEST_TIMEOUT: float = 20.0`
- L61 `RETRY_DELAY: float = 60.0` — Seconds to wait before retrying the outbox after a failed drain, and the ceiling the exponential backoff climbs to.
- L62 `RETRY_MAX_DELAY: float = 600.0`
- L67 `RETRY_JITTER: float = 0.25` — Fraction of the exponential backoff that is randomised. A fleet that all failed at the same moment (a server restart, a shared outage) would otherwise retry in…
- L70 `MAX_AUTH_FAILURES: int = 3` — Consecutive credential refusals after which this launch stops retrying: a revoked key never heals within a session, and the queued files survive for a build tha…
- L74 `ARCHIVE_KEEP: int = 200` — How many delivered runs the local archive keeps. The archive is a diagnostic trail, not the record (the server holds that), so it is capped rather than left to…
- L77 `REJECTED_KEEP: int = 50` — How many quarantined runs the rejected folder keeps, so a permanently bad batch cannot grow that folder without bound.
- L80 `OUTBOX_KEEP: int = 200` — How many undelivered runs the outbox keeps. A player who returns after a long time offline must not hand the server an unbounded backlog (or fill their disk).

Exports:
- L85 `endpoint_override: String = ""` — Overrides the `telemetry/endpoint` project setting when set (tests use this).
- L87 `anon_key_override: String = ""` — Overrides the `telemetry/anon_key` project setting when set (tests use this).

State:
- L94 `telemetry_root: String = "user://telemetry"` — The folder the telemetry subdirectories live in. Defaults to the real `user://telemetry`; a suite points it at a scratch folder so it never reads or moves the p…
- L97 `archive_keep: int = ARCHIVE_KEEP` — How many delivered runs the archive keeps (see ARCHIVE_KEEP); a suite lowers it instead of creating hundreds of files.
- L99 `rejected_keep: int = REJECTED_KEEP` — How many quarantined runs the rejected folder keeps (see REJECTED_KEEP).
- L101 `outbox_keep: int = OUTBOX_KEEP` — How many undelivered runs the outbox keeps (see OUTBOX_KEEP).
- L104 `max_batch_bytes: int = MAX_BATCH_BYTES` — The POST byte budget (see MAX_BATCH_BYTES); a suite lowers it instead of building hundreds of kilobytes of events to prove a run is split by size.
- L107 `retry_jitter: float = RETRY_JITTER` — Fraction of the exponential backoff that is randomised (see RETRY_JITTER). A suite sets it to 0 so the deterministic backoff assertions stay exact.
- L109 `max_auth_failures: int = MAX_AUTH_FAILURES` — Consecutive credential refusals before this launch stops retrying (see MAX_AUTH_FAILURES).
- L113 `transport_override: Callable = Callable()` — Test seam: when set, replaces the HTTPRequest so a suite can drive response codes without a socket. `Callable(url: String, anon_key: String, body: String) -> Ar…
- L118 `overrides_are_authoritative: bool = false` — Test seam: makes `endpoint_override` and `anon_key_override` the whole configuration, so an empty override means "none" rather than "fall back to the project se…
- L121 `ignore_gates: bool = false` — Test seam: skips the headless / consent gates so a suite can exercise the drain state machine. Never set in game code.
- L123 `last_rejected: int = 0` — Diagnostics only: files quarantined by the most recent drain pass.
- L126 `gzip_override: int = -1` — Test seam: forces gzip on (1) or off (0); -1 uses the shipped default (on). A suite uses it to exercise the encoder without standing a whole database up.
- L130 `raw_transport_override: Callable = Callable()` — Test seam: receives the encoded payload so a suite can inspect the gzip header and badge without a socket. `Callable(url: String, headers: PackedStringArray, by…
- L134 `_http: HTTPRequest`
- L135 `_retry_timer: Timer`
- L136 `_jitter_rng: RandomNumberGenerator`
- L137 `_busy: bool = false`
- L138 `_orphans_promoted: bool = false`
- L139 `_pending_files: PackedStringArray = PackedStringArray()`
- L140 `_current_file: String = ""`
- L141 `_current_batches: Array = []`
- L142 `_current_index: int = 0`
- L143 `_sent: int = 0`
- L144 `_failed: int = 0`
- L145 `_rejected: int = 0`
- L146 `_retry_delay: float = RETRY_DELAY`
- L148 `_auth_failures: int = 0`
- L149 `_auth_abandoned: bool = false`

Public API:
- L173-180 `is_enabled() -> bool` — True when an endpoint is configured and the player agreed to telemetry during this launch (a stored answer from an earlier session is not enough).
- L183-188 `endpoint() -> String`
- L191-196 `anon_key() -> String`
- L202-205 `gzip_enabled() -> bool` — True when a batch should go on the wire with `Content-Encoding: gzip`. The override forces it for a suite; otherwise gzip is on, and `encode_payload()` still ke…
- L211-220 `encode_payload(json_body: String) -> Dictionary` — The bytes and headers one POST carries: `{bytes: PackedByteArray, headers: PackedStringArray}`. Gzip is used only when it is on *and* the compressed body is sma…
- L226-227 `outbox_path() -> String` — The four telemetry directories, resolved from `telemetry_root` so a suite only has to redirect one path. Each is derived from the same constant the game uses (H…
- L231-232 `archive_path() -> String` — Where a delivered run is parked (see `_archive`).
- L236-237 `rejected_path() -> String` — Where a batch the server refused outright is parked (see `_reject_current`).
- L241-242 `spool_path() -> String` — The Stage 1 spool, swept once per launch for crash orphans when the uploader is enabled.
- L247-249 `static reset_launch_auth_state() -> void` — Test seam: forgets that this launch abandoned its credential, so one suite cannot disarm the next. Game code never calls it - a player's dead key stays dead unt…
- L256-266 `drain() -> void` — Starts one drain pass. Safe to call often: a second call while a pass is in flight is ignored, a disabled uploader does nothing, and a launch abandoned over a r…
- L276-281 `retry_later(min_delay: float = 0.0) -> void` — Waits, then tries the whole outbox again (a dropped connection is temporary). The wait doubles after each failed pass so a server that is down is not hammered o…
- L292-304 `retry_after_from(headers: PackedStringArray) -> float` — The `Retry-After` a throttling gateway sent, in seconds, or 0 when it sent none. Only the delta-seconds form (RFC 9110 `1*DIGIT`) is read: the HTTP-date form is…

Private:
- L153-167 `_ready`
- L310-318 `_list_files`
- L321-322 `_consent_granted`
- L325-330 `_promote_orphans`
- L333-355 `_next_file`
- L358-378 `_read_batches`
- L381-386 `_batches_of`
- L389-394 `_lines_of`
- L397-414 `_split_batches`
- L417-434 `_post_current`
- L437-442 `_payload_headers`
- L445-450 `_payload_bytes`
- L453-465 `_headers`
- L468-470 `_game_version`
- L473-483 `_apply_transport`
- L486-496 `_apply_raw_transport`
- L499-510 `_coerce_headers`
- L513-523 `_coerce_int`
- L526-542 `_apply_response`
- L545-546 `_is_success`
- L549-556 `_is_transient`
- L559-562 `_is_auth_refusal`
- L566-577 `_note_auth_failure`
- L580-590 `_advance_batch`
- L593-597 `_archive`
- L600-605 `_reject_current`
- L608-613 `_reject_file`
- L616-622 `_move_to`
- L625-629 `_fail_current`
- L632-635 `_finish`
- L638-639 `_reset_backoff`
- L642-647 `_jittered_delay`
- L650-667 `_prune_dir`
- L672-678 `_on_request_completed`

Uses: JsonlFileSink, TelemetryConsent
Used by: GDTest/TelemetryTest.gd, GDTest/TelemetryUploaderAuthTest.gd, GDTest/TelemetryUploaderTest.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/ConsentGateBinding.gd
Loads: —

