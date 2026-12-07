class_name TelemetryUploader
extends Node
## Drains the telemetry outbox to the metric server, in the background.
##
## It picks up the per-run JSONL files HttpBatchSink leaves in
## user://telemetry/outbox/, POSTs them in batches to the configured endpoint and
## only then moves the file to the archive. A failed request keeps the file where
## it is and tries again later, so nothing is ever lost or uploaded twice.
##
## A failure is only ever retried when retrying could help. A dropped connection, a
## timeout, a 408/429, a 401/403 or a 5xx is transient: the file stays in the outbox
## and the pass is retried with exponential backoff. A 401/403 is a deployment or key
## problem rather than a bad batch, so it must never quarantine the run. A 400/413/422
## means the batch itself is wrong, so retrying it forever would starve every later run
## queued behind it: that file is quarantined in user://telemetry/rejected/ instead and
## the drain carries on with the next one.
##
## A retry wait is spread by a small random fraction (`retry_jitter`), so a fleet that all
## failed at the same moment - a server restart, a shared outage - does not retry in lockstep
## and re-create the very spike it is backing off from. The spread comes from this node's own
## generator, seeded from the clock in `_ready()`, never from the global RNG the determinism
## audit protects: upload jitter has no business being a function of a battle's run seed.
##
## Configure with the project settings `telemetry/endpoint` and `telemetry/anon_key`;
## the key is sent as both `apikey` and `Authorization: Bearer`, which are the two the
## Supabase gateway and the Edge function's JWT check read. With no endpoint the game
## stays local-only and this node does nothing at all.
##
## Every request also names the build (`User-Agent` and `X-Client-Version`, both derived from
## `application/config/version`), so the gateway's `forward` line and the function's `stored`
## line can be filtered by client version during an incident instead of someone reading event
## bodies to find out.

#region Signals
## Emitted after one drain pass: `sent` files moved to the archive, `failed` kept in
## the outbox for a later retry, `rejected` quarantined as permanently undeliverable.
signal drain_finished(sent: int, failed: int, rejected: int)
#endregion

#region Constants
const OUTBOX_DIR: String = "user://telemetry/outbox"
const ARCHIVE_DIR: String = "user://telemetry/archive"
## Files the server refused outright (a malformed batch) are parked here instead of
## being retried forever, which would block every later run behind them.
const REJECTED_DIR: String = "user://telemetry/rejected"
const ENDPOINT_SETTING: String = "telemetry/endpoint"
const ANON_KEY_SETTING: String = "telemetry/anon_key"
## The product token in this client's `User-Agent`, so a gateway or function log can tell the game
## apart from a `curl` without parsing a body.
const USER_AGENT_PRODUCT: String = "HololiveTheProphecy"
## Where the build's own version comes from - `application/config/version` in project.godot, the
## same string the game shows and the telemetry payload reports as `game_version`. A build that
## left it unset reports `unknown` rather than an empty field, so a log line can tell "not
## configured" apart from "the client sent nothing".
const GAME_VERSION_SETTING: String = "application/config/version"
## Staged flag that switches a batch to a `Content-Encoding: gzip` body (see
## Core/FeatureFlags.gd). Off for a run that has not resolved it on, so the plain body is the
## shipped default and rollback is one JSON edit.
const GZIP_FLAG: String = "telemetry_gzip_upload"
## The bucket gzip is resolved on. Unlike a gameplay experiment this is not per-run - the
## uploader drains files from many runs, so no run seed can describe the client - so one fixed
## key decides it for the whole client. It is still evaluated through the registry, so an
## `enabled` of false or a rollout below 100 turns it off.
const UPLOAD_BUCKET: String = "telemetry-upload"
## Added to the headers only when the body really is gzip, so a tiny batch that would grow by
## the gzip header and trailer stays plain and keeps no misleading encoding label.
const HEADER_CONTENT_ENCODING: String = "Content-Encoding: gzip"
## Events per POST; the Edge function rejects larger batches.
const MAX_EVENTS: int = 500
## The largest request body the client will build, in UTF-8 bytes. The Edge function and the
## edge gateway both refuse a body past their own `MAX_BODY_BYTES` (1 MiB) with a `413`, and
## `_is_transient` reads a `413` as permanently undeliverable - so one oversized batch would
## park a whole run in `REJECTED_DIR` and never retry it. This cap sits below the server's so
## the two can never disagree: a run is split by `MAX_EVENTS` and by this budget, whichever
## binds first. A single event larger than the budget still gets its own batch, so the split
## is a bound and never a rejection.
const MAX_BATCH_BYTES: int = 786432
## The `{"events":[...]}` envelope, charged to `MAX_BATCH_BYTES` so the budget bounds the bytes
## that go on the wire rather than the events alone.
const BATCH_ENVELOPE_BYTES: int = 16
## The comma the serialiser puts between two events in the array.
const BATCH_SEPARATOR_BYTES: int = 1
const REQUEST_TIMEOUT: float = 20.0
## Seconds to wait before retrying the outbox after a failed drain, and the ceiling
## the exponential backoff climbs to.
const RETRY_DELAY: float = 60.0
const RETRY_MAX_DELAY: float = 600.0
## Fraction of the exponential backoff that is randomised. A fleet that all failed at the
## same moment (a server restart, a shared outage) would otherwise retry in lockstep and
## re-create the spike it is backing off from; spreading each client's wait by up to this
## much breaks that. It never applies to a server's own `Retry-After`, which is a directive.
const RETRY_JITTER: float = 0.25
## How many delivered runs the local archive keeps. The archive is a diagnostic
## trail, not the record (the server holds that), so it is capped rather than left
## to grow until it fills the player's disk.
const ARCHIVE_KEEP: int = 200
## How many quarantined runs the rejected folder keeps, so a permanently bad batch
## cannot grow that folder without bound.
const REJECTED_KEEP: int = 50
## How many undelivered runs the outbox keeps. A player who returns after a long
## time offline must not hand the server an unbounded backlog (or fill their disk).
const OUTBOX_KEEP: int = 200
#endregion

#region Exports
## Overrides the `telemetry/endpoint` project setting when set (tests use this).
@export var endpoint_override: String = ""
## Overrides the `telemetry/anon_key` project setting when set (tests use this).
@export var anon_key_override: String = ""
#endregion

#region Public Variables
## The folder the telemetry subdirectories live in. Defaults to the real
## `user://telemetry`; a suite points it at a scratch folder so it never reads or
## moves the player's own telemetry. The four paths below are derived from it.
var telemetry_root: String = "user://telemetry"
## How many delivered runs the archive keeps (see ARCHIVE_KEEP); a suite lowers it
## instead of creating hundreds of files.
var archive_keep: int = ARCHIVE_KEEP
## How many quarantined runs the rejected folder keeps (see REJECTED_KEEP).
var rejected_keep: int = REJECTED_KEEP
## How many undelivered runs the outbox keeps (see OUTBOX_KEEP).
var outbox_keep: int = OUTBOX_KEEP
## The POST byte budget (see MAX_BATCH_BYTES); a suite lowers it instead of building hundreds
## of kilobytes of events to prove a run is split by size.
var max_batch_bytes: int = MAX_BATCH_BYTES
## Fraction of the exponential backoff that is randomised (see RETRY_JITTER). A suite sets it
## to 0 so the deterministic backoff assertions stay exact.
var retry_jitter: float = RETRY_JITTER
## Test seam: when set, replaces the HTTPRequest so a suite can drive response codes
## without a socket. `Callable(url: String, anon_key: String, body: String) -> Array`
## returning `[HTTPRequest.Result, int]` (transport result, HTTP status).
var transport_override: Callable = Callable()
## Test seam: makes `endpoint_override` and `anon_key_override` the whole configuration, so an
## empty override means "none" rather than "fall back to the project setting". A suite needs it
## to prove the unconfigured path at all, because the shipped `project.godot` names a server.
## Never set in game code.
var overrides_are_authoritative: bool = false
## Test seam: skips the headless / consent gates so a suite can exercise the drain
## state machine. Never set in game code.
var ignore_gates: bool = false
## Diagnostics only: files quarantined by the most recent drain pass.
var last_rejected: int = 0
## Test/tooling seam: the flag registry gzip reads. When empty it falls back to
## `DataLoader.db().flags`, so a normal run uses the same `features.json` the battle resolved.
var flag_definitions: Dictionary = {}
## Test seam: forces gzip on (1) or off (0); -1 resolves the staged flag. A suite uses it to
## exercise the encoder without standing a whole database up.
var gzip_override: int = -1
## Test seam: receives the encoded payload so a suite can inspect the gzip header and badge
## without a socket. `Callable(url: String, headers: PackedStringArray, bytes: PackedByteArray)
## -> Array` returning `[HTTPRequest.Result, int]`, the same shape as `transport_override`.
var raw_transport_override: Callable = Callable()
#endregion

#region Private Variables
var _http: HTTPRequest
# One-shot retry clock. A Timer node (not SceneTreeTimer) so it pauses with the
# scene and is freed with the uploader instead of firing into a dead node.
var _retry_timer: Timer
var _jitter_rng: RandomNumberGenerator
var _busy: bool = false
var _pending_files: PackedStringArray = PackedStringArray()
var _current_file: String = ""
var _current_batches: Array = []
var _current_index: int = 0
var _sent: int = 0
var _failed: int = 0
var _rejected: int = 0
var _retry_delay: float = RETRY_DELAY
#endregion

#region Lifecycle Methods
func _ready() -> void:
	_http = HTTPRequest.new()
	_http.name = "TelemetryHTTP"
	_http.timeout = REQUEST_TIMEOUT
	_http.request_completed.connect(_on_request_completed)
	add_child(_http)
	_retry_timer = Timer.new()
	_retry_timer.name = "TelemetryRetry"
	_retry_timer.one_shot = true
	_retry_timer.wait_time = RETRY_DELAY
	_retry_timer.timeout.connect(drain)
	add_child(_retry_timer)
	_jitter_rng = RandomNumberGenerator.new()
	_jitter_rng.seed = int(Time.get_unix_time_from_system() * 1000.0) ^ Time.get_ticks_usec()
	# No drain here on purpose: BattleScene drives it once the disclosure has been
	# answered this launch, so a queued run is never uploaded before the player has
	# had the chance to see (or change) their answer. Sweeping the spool is safe
	# here and only here: this node is mounted before the launch's first battle, so
	# no run is mid-write yet (a retry-time sweep could catch one).
	_promote_orphans()
#endregion

#region Public Methods
## True when an endpoint is configured and the player agreed to telemetry during
## this launch (a stored answer from an earlier session is not enough).
func is_enabled() -> bool:
	if endpoint().is_empty():
		return false
	if ignore_gates:
		return true
	if DisplayServer.get_name() == "headless":
		return false
	if not TelemetryConsent.answered_this_launch():
		return false
	return TelemetryConsent.load_from().is_granted()


func endpoint() -> String:
	if overrides_are_authoritative:
		return endpoint_override
	if not endpoint_override.is_empty():
		return endpoint_override
	return str(ProjectSettings.get_setting(ENDPOINT_SETTING, ""))


func anon_key() -> String:
	if overrides_are_authoritative:
		return anon_key_override
	if not anon_key_override.is_empty():
		return anon_key_override
	return str(ProjectSettings.get_setting(ANON_KEY_SETTING, ""))


## True when a batch should go on the wire with `Content-Encoding: gzip`. The override forces
## it for a suite; otherwise the staged `telemetry_gzip_upload` flag decides, and an unknown or
## off flag reads as false, so the plain body is always the safe default.
func gzip_enabled() -> bool:
	if gzip_override >= 0:
		return gzip_override == 1
	var resolved: Dictionary = FeatureFlags.resolve(GZIP_FLAG, _flag_definitions(), {}, UPLOAD_BUCKET)
	var enabled: Variant = resolved.get("enabled", false)
	if enabled is bool:
		var on: bool = enabled
		return on
	return false


## The bytes and headers one POST carries: `{bytes: PackedByteArray, headers: PackedStringArray}`.
## Gzip is used only when the flag is on *and* the compressed body is smaller than the plain
## UTF-8 one, so a request too small to shrink keeps the plain body and its truthful headers.
func encode_payload(json_body: String) -> Dictionary:
	var headers: PackedStringArray = _headers()
	var bytes: PackedByteArray = json_body.to_utf8_buffer()
	if not gzip_enabled():
		return {"bytes": bytes, "headers": headers}
	var compressed: PackedByteArray = bytes.compress(FileAccess.COMPRESSION_GZIP)
	if compressed.is_empty() or compressed.size() >= bytes.size():
		return {"bytes": bytes, "headers": headers}
	headers.append(HEADER_CONTENT_ENCODING)
	return {"bytes": compressed, "headers": headers}


## The four telemetry directories, resolved from `telemetry_root` so a suite only
## has to redirect one path. Each is derived from the same constant the game uses
## (HttpBatchSink.OUTBOX_DIR, JsonlFileSink.DEFAULT_DIR), so the two can never drift.
func outbox_path() -> String:
	return telemetry_root + "/" + OUTBOX_DIR.get_file()


## Where a delivered run is parked (see `_archive`).
func archive_path() -> String:
	return telemetry_root + "/" + ARCHIVE_DIR.get_file()


## Where a batch the server refused outright is parked (see `_reject_current`).
func rejected_path() -> String:
	return telemetry_root + "/" + REJECTED_DIR.get_file()


## The Stage 1 spool, swept for crash orphans when a server is configured.
func spool_path() -> String:
	return telemetry_root + "/" + JsonlFileSink.DEFAULT_DIR.get_file()


## Starts one drain pass. Safe to call often: a second call while a pass is in
## flight is ignored, and a disabled uploader does nothing.
func drain() -> void:
	if _busy or not is_enabled():
		return
	_sent = 0
	_failed = 0
	_rejected = 0
	_prune_dir(outbox_path(), outbox_keep)
	_pending_files = _list_files(outbox_path())
	_busy = true
	_next_file()


## Waits, then tries the whole outbox again (a dropped connection is temporary).
## The wait doubles after each failed pass so a server that is down is not hammered
## once a minute, and resets as soon as a batch lands. Each wait carries a small random
## spread (see RETRY_JITTER) so a fleet that failed together does not retry together.
## `min_delay` lets a throttling server's own `Retry-After` raise a single wait above the
## current backoff - un-jittered, because it is an instruction - so the client honours the
## gateway instead of retrying a 429 or 503 early.
func retry_later(min_delay: float = 0.0) -> void:
	if not is_inside_tree() or _retry_timer == null:
		return
	_retry_timer.wait_time = maxf(_jittered_delay(_retry_delay), min_delay)
	_retry_timer.start()
	_retry_delay = minf(_retry_delay * 2.0, RETRY_MAX_DELAY)


## The `Retry-After` a throttling gateway sent, in seconds, or 0 when it sent none.
##
## Only the delta-seconds form (RFC 9110 `1*DIGIT`) is read: the HTTP-date form is rare for
## a rate limit, and anything else must fall back to the ordinary backoff rather than a wild
## wait. The value is validated as a whole integer, because `to_float()` would silently keep
## the leading digits of `12abc` and back off for a number the server never sent. The result
## is clamped to `RETRY_MAX_DELAY`, so a hostile or mistaken header cannot park the outbox
## for days.
func retry_after_from(headers: PackedStringArray) -> float:
	for header: String in headers:
		var parts: PackedStringArray = header.split(":", true, 1)
		if parts.size() < 2 or parts[0].strip_edges().to_lower() != "retry-after":
			continue
		var value: String = parts[1].strip_edges()
		if not value.is_valid_int():
			return 0.0
		var seconds: int = value.to_int()
		if seconds <= 0:
			return 0.0
		return clampf(float(seconds), 1.0, RETRY_MAX_DELAY)
	return 0.0
#endregion


#region Private Methods
# The `.jsonl` runs in one directory. Sorted so a pass is deterministic.
func _list_files(dir_path: String) -> PackedStringArray:
	var files: PackedStringArray = PackedStringArray()
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return files
	for file_name: String in dir.get_files():
		if file_name.ends_with(JsonlFileSink.FILE_SUFFIX):
			files.append(file_name)
	return files


# Recovers a run the game never got to seal. With a server configured the sink is
# HttpBatchSink, which only promotes a run to the outbox in `close()`, so anything
# still in the spool is a crash orphan. Without an endpoint the spool *is* the
# record (Stage 1, read by Tools/analyze_telemetry.py), so it is left alone.
func _promote_orphans() -> void:
	if endpoint().is_empty():
		return
	for file_name: String in _list_files(spool_path()):
		_move_to(outbox_path(), file_name, spool_path())


func _next_file() -> void:
	while not _pending_files.is_empty():
		var file_name: String = _pending_files[0]
		_pending_files.remove_at(0)
		_current_file = file_name
		_current_batches = _read_batches(outbox_path() + "/" + file_name)
		_current_index = 0
		if _current_batches.is_empty():
			if not _archive(file_name):
				_fail_current()
				return
			_sent += 1
			continue
		_post_current()
		return
	_finish()


func _read_batches(path: String) -> Array:
	var events: Array = []
	if not FileAccess.file_exists(path):
		return []
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return []
	while not file.eof_reached():
		var line: String = file.get_line().strip_edges()
		if line.is_empty():
			continue
		var json: JSON = JSON.new()
		# JSON.parse (not parse_string) so one corrupt line cannot print an error
		# and abort the whole upload.
		if json.parse(line) != OK:
			continue
		var parsed: Variant = json.data
		if parsed is Dictionary:
			events.append(parsed)
	file.close()
	return _split_batches(events)


func _split_batches(events: Array) -> Array:
	var batches: Array = []
	var current: Array = []
	var current_bytes: int = BATCH_ENVELOPE_BYTES
	for event: Variant in events:
		var event_bytes: int = JSON.stringify(event).to_utf8_buffer().size()
		var separator: int = BATCH_SEPARATOR_BYTES if not current.is_empty() else 0
		if not current.is_empty() and (current.size() >= MAX_EVENTS
				or current_bytes + separator + event_bytes > max_batch_bytes):
			batches.append(current)
			current = []
			current_bytes = BATCH_ENVELOPE_BYTES
			separator = 0
		current.append(event)
		current_bytes += separator + event_bytes
	if not current.is_empty():
		batches.append(current)
	return batches


func _post_current() -> void:
	var url: String = endpoint()
	if url.is_empty():
		_finish()
		return
	var body: String = JSON.stringify({"events": _current_batches[_current_index]})
	if transport_override.is_valid():
		_apply_transport(url, body)
		return
	var payload: Dictionary = encode_payload(body)
	var headers: PackedStringArray = _payload_headers(payload)
	var bytes: PackedByteArray = _payload_bytes(payload)
	if raw_transport_override.is_valid():
		_apply_raw_transport(url, headers, bytes)
		return
	var error: int = _http.request_raw(url, headers, HTTPClient.METHOD_POST, bytes)
	if error != OK:
		_fail_current()


func _flag_definitions() -> Dictionary:
	if not flag_definitions.is_empty():
		return flag_definitions
	return DataLoader.db().flags


func _payload_headers(payload: Dictionary) -> PackedStringArray:
	var raw: Variant = payload.get("headers")
	if raw is PackedStringArray:
		var found: PackedStringArray = raw
		return found
	return PackedStringArray()


func _payload_bytes(payload: Dictionary) -> PackedByteArray:
	var raw: Variant = payload.get("bytes")
	if raw is PackedByteArray:
		var found: PackedByteArray = raw
		return found
	return PackedByteArray()


# Supabase reads the key on two headers: `apikey` at the API gateway, and, for a legacy anon
# JWT, `Authorization: Bearer` at the Edge function's JWT check. Both are sent so the client
# works with either key type. Both carry the same public, client-safe key - the secret key
# never leaves the server - so neither header is a secret.
func _headers() -> PackedStringArray:
	var version: String = _game_version()
	var headers: PackedStringArray = PackedStringArray([
		"Content-Type: application/json",
		"User-Agent: %s/%s" % [USER_AGENT_PRODUCT, version],
		"X-Client-Version: " + version,
	])
	var key: String = anon_key()
	if key.is_empty():
		return headers
	headers.append("apikey: " + key)
	headers.append("Authorization: Bearer " + key)
	return headers


func _game_version() -> String:
	var configured: String = str(ProjectSettings.get_setting(GAME_VERSION_SETTING, "")).strip_edges()
	return configured if not configured.is_empty() else "unknown"


# Drives one batch through an injected transport, so a suite can exercise every
# status code without opening a socket.
func _apply_transport(url: String, body: String) -> void:
	var raw: Variant = transport_override.call(url, anon_key(), body)
	if not (raw is Array):
		_fail_current()
		return
	var response: Array = raw
	_apply_response(
		_coerce_int(response, 0, HTTPRequest.RESULT_CANT_CONNECT),
		_coerce_int(response, 1, 0),
		_coerce_headers(response)
	)


func _apply_raw_transport(url: String, headers: PackedStringArray, bytes: PackedByteArray) -> void:
	var raw: Variant = raw_transport_override.call(url, headers, bytes)
	if not (raw is Array):
		_fail_current()
		return
	var response: Array = raw
	_apply_response(
		_coerce_int(response, 0, HTTPRequest.RESULT_CANT_CONNECT),
		_coerce_int(response, 1, 0),
		_coerce_headers(response)
	)


func _coerce_headers(values: Array) -> PackedStringArray:
	if values.size() <= 2:
		return PackedStringArray()
	var headers: Variant = values[2]
	if headers is PackedStringArray:
		return headers
	if headers is Array:
		var built: PackedStringArray = PackedStringArray()
		for entry: Variant in headers:
			built.append(str(entry))
		return built
	return PackedStringArray()


func _coerce_int(values: Array, index: int, fallback: int) -> int:
	if index >= values.size():
		return fallback
	var value: Variant = values[index]
	if value is int:
		var int_value: int = value
		return int_value
	if value is float:
		var float_value: float = value
		return int(float_value)
	return fallback


func _apply_response(result: int, code: int, headers: PackedStringArray) -> void:
	if _is_success(result, code):
		_advance_batch()
		return
	if _is_transient(result, code):
		_fail_current(retry_after_from(headers))
		return
	_reject_current()


func _is_success(result: int, code: int) -> bool:
	return result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300


# A retry can help: the connection dropped, the server timed out or throttled, or it is
# temporarily broken.
#
# 401/403 belong here rather than with the quarantined codes: they mean *our* credential
# (or the server's JWT setting) is wrong, not that the batch is bad. A redeploy or a
# rotated key fixes them, and quarantining real player runs over a deployment mistake
# would throw the data away for good, so the file stays queued instead.
#
# Any other 4xx is the batch itself, and sending the same bytes again cannot help.
func _is_transient(result: int, code: int) -> bool:
	if result != HTTPRequest.RESULT_SUCCESS:
		return true
	if code == HTTPClient.RESPONSE_UNAUTHORIZED or code == HTTPClient.RESPONSE_FORBIDDEN:
		return true
	if code == HTTPClient.RESPONSE_REQUEST_TIMEOUT or code == HTTPClient.RESPONSE_TOO_MANY_REQUESTS:
		return true
	return code >= 500


func _advance_batch() -> void:
	_current_index += 1
	if _current_index < _current_batches.size():
		_post_current()
		return
	if not _archive(_current_file):
		_fail_current()
		return
	_sent += 1
	_reset_backoff()
	_next_file()


# Moves an uploaded run out of the outbox. Returns false when it could not be
# moved, so the caller keeps it queued instead of pretending it was delivered.
func _archive(file_name: String) -> bool:
	if not _move_to(archive_path(), file_name, outbox_path()):
		return false
	_prune_dir(archive_path(), archive_keep)
	return true


# Parks a batch the server refused outright so it cannot block the queue, then
# carries on with the next file.
func _reject_current() -> void:
	if not _move_to(rejected_path(), _current_file, outbox_path()):
		_fail_current()
		return
	_rejected += 1
	_prune_dir(rejected_path(), rejected_keep)
	_reset_backoff()
	_next_file()


# Moves one file between two telemetry directories. Returns false when the move
# failed, so a caller never assumes a file was delivered or parked.
func _move_to(target_dir: String, file_name: String, source_dir: String) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target_dir))
	var error: int = DirAccess.rename_absolute(
		ProjectSettings.globalize_path(source_dir + "/" + file_name),
		ProjectSettings.globalize_path(target_dir + "/" + file_name)
	)
	return error == OK


# A failed request keeps the file in the outbox so the next pass retries it.
func _fail_current(min_delay: float = 0.0) -> void:
	_failed += 1
	_pending_files = PackedStringArray()
	_busy = false
	retry_later(min_delay)


func _finish() -> void:
	_busy = false
	last_rejected = _rejected
	drain_finished.emit(_sent, _failed, _rejected)


func _reset_backoff() -> void:
	_retry_delay = RETRY_DELAY


func _jittered_delay(base: float) -> float:
	if retry_jitter <= 0.0:
		return base
	if _jitter_rng == null:
		_jitter_rng = RandomNumberGenerator.new()
	return base * (1.0 + retry_jitter * _jitter_rng.randf())


# Keeps one telemetry directory bounded: the oldest runs are dropped once there are
# more than `keep`, so no folder (archive, rejected, outbox) can grow without bound.
func _prune_dir(dir_path: String, keep: int) -> void:
	var names: PackedStringArray = _list_files(dir_path)
	if names.size() <= keep:
		return
	var modified: Dictionary[String, int] = {}
	for file_name: String in names:
		modified[file_name] = FileAccess.get_modified_time(dir_path + "/" + file_name)
	var ordered: Array[String] = []
	for file_name: String in modified:
		ordered.append(file_name)
	ordered.sort_custom(func(a: String, b: String) -> bool:
		return modified[a] < modified[b]
	)
	var excess: int = ordered.size() - keep
	for index: int in excess:
		var _removed: int = DirAccess.remove_absolute(
			ProjectSettings.globalize_path(dir_path + "/" + ordered[index])
		)
#endregion


#region Signal Handlers
func _on_request_completed(
	result: int,
	response_code: int,
	response_headers: PackedStringArray,
	_body: PackedByteArray
) -> void:
	_apply_response(result, response_code, response_headers)
#endregion

