class_name TelemetryUploaderTest
extends GdUnitTestSuite
## Locks the uploader's delivery rules (Managers/TelemetryUploader.gd), which decide
## whether a finished run reaches the metric server or is lost:
##
## - a batch the server refused outright is quarantined, and the drain carries on
##   with the next file instead of retrying the same bad bytes forever,
## - a transient failure keeps the file queued and backs the retry off (including a
##   401/403, which is a deployment or key problem rather than a bad batch),
## - the request carries the anon key as both `apikey` and `Authorization: Bearer`,
##   which are the two headers Supabase's gateway and JWT check read,
## - a run larger than one POST is uploaded in pieces and only then archived,
## - an empty file is archived without a request,
## - a crash orphan left in the spool is recovered once, on the launch drain that follows
##   the player's consent, and left alone when no server is configured or none answered.
##
## Every case drives a scripted transport, so no socket is ever opened and no
## response timing has to be guessed.

const TEMP_ROOT: String = "user://telemetry_uploader_test"
const ENDPOINT: String = "https://metrics.invalid/ingest"
## The 4xx codes a retry can still fix: 408/429 are timing, 401/403 are a deployment or a
## key problem (see TelemetryUploader._is_transient).
const RETRYABLE_CODES: Array[int] = [
	HTTPClient.RESPONSE_REQUEST_TIMEOUT,
	HTTPClient.RESPONSE_TOO_MANY_REQUESTS,
	HTTPClient.RESPONSE_UNAUTHORIZED,
	HTTPClient.RESPONSE_FORBIDDEN,
]
## One character of the multi-byte padding used by the byte-budget case, U+65E5: one character, three
## UTF-8 bytes. The budget is measured in bytes precisely because those two numbers differ on every
## event a player sends in a non-Latin script.
const WIDE_CODEPOINT: int = 0x65E5
## Characters of `WIDE_CODEPOINT` in that padding. Twelve is enough for three padded events to fit a
## budget of 100 counted in characters and not even two counted in bytes.
const WIDE_PAD_CHARS: int = 12


#region Helpers
func before_test() -> void:
	TelemetryUploader.reset_launch_auth_state()


func after() -> void:
	TelemetryUploader.reset_launch_auth_state()
	_remove_tree(TEMP_ROOT)


func _remove_tree(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir != null:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		for sub_name: String in dir.get_directories():
			_remove_tree(path + "/" + sub_name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _new_uploader(responses: Array, calls: Array[String]) -> TelemetryUploader:
	var uploader: TelemetryUploader = TelemetryUploader.new()
	uploader.name = "TestUploader"
	uploader.telemetry_root = "%s/%s" % [TEMP_ROOT, TelemetrySchema.new_id()]
	uploader.endpoint_override = ENDPOINT
	uploader.ignore_gates = true
	uploader.archive_keep = 3
	uploader.retry_jitter = 0.0
	var queue: Array = responses.duplicate(true)
	uploader.transport_override = func(_url: String, _key: String, body: String) -> Array:
		calls.append(body)
		if queue.is_empty():
			return [HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_OK]
		var response: Array = queue[0]
		queue.remove_at(0)
		return response
	return uploader


func _new_raw_uploader(responses: Array, headers_out: Array[PackedStringArray], bytes_out: Array[PackedByteArray]) -> TelemetryUploader:
	var uploader: TelemetryUploader = TelemetryUploader.new()
	uploader.name = "TestRawUploader"
	uploader.telemetry_root = "%s/%s" % [TEMP_ROOT, TelemetrySchema.new_id()]
	uploader.endpoint_override = ENDPOINT
	uploader.ignore_gates = true
	uploader.archive_keep = 3
	uploader.retry_jitter = 0.0
	var queue: Array = responses.duplicate(true)
	uploader.raw_transport_override = func(_url: String, headers: PackedStringArray, bytes: PackedByteArray) -> Array:
		headers_out.append(headers)
		bytes_out.append(bytes)
		if queue.is_empty():
			return [HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_OK]
		var response: Array = queue[0]
		queue.remove_at(0)
		return response
	return uploader



func _mount(uploader: TelemetryUploader) -> void:
	add_child(uploader)
	auto_free(uploader)


func _write_run(dir_path: String, file_name: String, event_count: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var file: FileAccess = FileAccess.open(dir_path + "/" + file_name, FileAccess.WRITE)
	if file == null:
		return
	for index: int in event_count:
		file.store_line(JSON.stringify({"i": index}))
	file.close()


func _write_raw_run(dir_path: String, file_name: String, lines: Array[String]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var file: FileAccess = FileAccess.open(dir_path + "/" + file_name, FileAccess.WRITE)
	if file == null:
		return
	for line: String in lines:
		file.store_line(line)
	file.close()


func _write_padded_run(dir_path: String, file_name: String, event_count: int, pad_len: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var file: FileAccess = FileAccess.open(dir_path + "/" + file_name, FileAccess.WRITE)
	if file == null:
		return
	var padding: String = "x".repeat(maxi(pad_len, 1))
	for index: int in event_count:
		file.store_line(JSON.stringify({"i": index, "pad": padding}))
	file.close()


func _write_wide_run(dir_path: String, file_name: String, event_count: int, pad: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var file: FileAccess = FileAccess.open(dir_path + "/" + file_name, FileAccess.WRITE)
	if file == null:
		return
	for _index: int in event_count:
		file.store_line(JSON.stringify({"pad": pad}))
	file.close()


func _count_runs(dir_path: String) -> int:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return 0
	var total: int = 0
	for file_name: String in dir.get_files():
		if file_name.ends_with(JsonlFileSink.FILE_SUFFIX):
			total += 1
	return total


func _retry_timer(uploader: TelemetryUploader) -> Timer:
	return uploader.get_node_or_null("TelemetryRetry") as Timer


func _sent_events(body: String) -> Array:
	var parsed: Variant = JSON.parse_string(body)
	if not (parsed is Dictionary):
		return []
	var payload: Dictionary = parsed
	var events: Variant = payload.get("events", [])
	if not (events is Array):
		return []
	var listed: Array = events
	return listed


func _has_header(headers: PackedStringArray, header_name: String, value: String) -> bool:
	for header: String in headers:
		var parts: PackedStringArray = header.split(":", true, 1)
		if parts.size() < 2:
			continue
		if parts[0].strip_edges().to_lower() == header_name.to_lower() \
				and parts[1].strip_edges() == value:
			return true
	return false


func _drained_uploader_with_response(code: int) -> TelemetryUploader:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([[HTTPRequest.RESULT_SUCCESS, code]], calls)
	_write_run(uploader.outbox_path(), "run_probe.jsonl", 1)
	_mount(uploader)

	uploader.drain()

	return uploader


func _quarantined_codes(codes: Array[int]) -> Array[int]:
	var quarantined: Array[int] = []
	for code: int in codes:
		if _count_runs(_drained_uploader_with_response(code).rejected_path()) != 0:
			quarantined.append(code)
	return quarantined


func _calls_that_left_the_run_queued(codes: Array[int]) -> Array[int]:
	var queued: Array[int] = []
	for code: int in codes:
		var uploader: TelemetryUploader = _drained_uploader_with_response(code)
		if _count_runs(uploader.outbox_path()) != 0 and _count_runs(uploader.archive_path()) == 0:
			queued.append(code)
	return queued
#endregion


#region Refused batches
## A 400 means the batch itself is wrong: retrying it would block every later run
## behind it, so it is quarantined and the drain moves on.
func test_a_refused_batch_is_quarantined_and_the_drain_continues() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader(
		[[HTTPRequest.RESULT_SUCCESS, 400], [HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_OK]],
		calls
	)
	_write_run(uploader.outbox_path(), "run_bad.jsonl", 1)
	_write_run(uploader.outbox_path(), "run_good.jsonl", 1)
	_mount(uploader)

	uploader.drain()

	assert_int(_count_runs(uploader.rejected_path())).is_equal(1)
	assert_int(_count_runs(uploader.archive_path())).is_equal(1)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(0)
	assert_int(uploader.last_rejected).is_equal(1)
	assert_int(calls.size()).is_equal(2)
#endregion


#region Transient failures
## A dropped connection, a 5xx or a throttle is worth retrying: the file stays put
## and the pass is retried later, with the wait doubling each time.
func test_a_transient_failure_keeps_the_file_and_backs_the_retry_off() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader(
		[[HTTPRequest.RESULT_SUCCESS, 503], [HTTPRequest.RESULT_SUCCESS, 503]],
		calls
	)
	_write_run(uploader.outbox_path(), "run_later.jsonl", 1)
	_mount(uploader)

	uploader.drain()

	assert_int(_count_runs(uploader.outbox_path())).is_equal(1)
	assert_int(_count_runs(uploader.archive_path())).is_equal(0)
	assert_int(_count_runs(uploader.rejected_path())).is_equal(0)
	var timer: Timer = _retry_timer(uploader)
	assert_object(timer).is_not_null()
	if timer == null:
		return
	assert_bool(timer.is_stopped()).is_false()
	assert_bool(is_equal_approx(timer.wait_time, TelemetryUploader.RETRY_DELAY)).is_true()

	uploader.drain()
	assert_bool(
		is_equal_approx(timer.wait_time, TelemetryUploader.RETRY_DELAY * 2.0)
	).is_true()


## The 4xx codes a retry *can* fix: 408 and 429 are timing, 401 and 403 are a deployment
## or key problem. None may be mistaken for the permanent kind - quarantining real player
## runs over a rotated key would throw the data away for good.
func test_a_timeout_a_throttle_and_a_credential_error_are_retried_not_quarantined() -> void:
	var quarantined: Array[int] = _quarantined_codes(RETRYABLE_CODES)

	assert_array(quarantined).is_empty()


## A fleet that all failed at the same moment must not retry in lockstep: each wait carries a
## random spread of up to `RETRY_JITTER` of the backoff, and never drops below it (a jitter
## that shortened the wait could retry before the server was ready).
func test_the_retry_backoff_is_spread_but_never_shortened() -> void:
	var uploader: TelemetryUploader = _new_uploader([], [])
	uploader.retry_jitter = TelemetryUploader.RETRY_JITTER
	auto_free(uploader)

	var base: float = TelemetryUploader.RETRY_DELAY
	var upper: float = base * (1.0 + TelemetryUploader.RETRY_JITTER)
	var seen_spread: bool = false
	for _attempt: int in 200:
		var delay: float = uploader._jittered_delay(base)
		assert_bool(delay >= base).is_true()
		assert_bool(delay <= upper).is_true()
		if delay > base:
			seen_spread = true
	assert_bool(seen_spread).is_true()

	# Jitter disabled is the exact backoff, which is what the deterministic cases rely on.
	uploader.retry_jitter = 0.0
	assert_bool(is_equal_approx(uploader._jittered_delay(base), base)).is_true()


## The jitter is wired into the timer, not merely available: a transient failure with jitter
## on leaves a wait inside [RETRY_DELAY, RETRY_DELAY * (1 + RETRY_JITTER)].
func test_a_transient_failure_with_jitter_waits_within_the_jittered_band() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([[HTTPRequest.RESULT_SUCCESS, 503]], calls)
	uploader.retry_jitter = TelemetryUploader.RETRY_JITTER
	_write_run(uploader.outbox_path(), "run_jitter.jsonl", 1)
	_mount(uploader)

	uploader.drain()

	var timer: Timer = _retry_timer(uploader)
	assert_object(timer).is_not_null()
	if timer == null:
		return
	assert_bool(timer.wait_time >= TelemetryUploader.RETRY_DELAY).is_true()
	assert_bool(
		timer.wait_time <= TelemetryUploader.RETRY_DELAY * (1.0 + TelemetryUploader.RETRY_JITTER)
	).is_true()


## A throttling gateway's Retry-After is honoured: the client waits the server's own time
## rather than the shorter default, so a rate-limited client backs off exactly as told
## instead of hammering the endpoint and being throttled again.
func test_a_retry_after_header_raises_the_wait_to_the_servers_value() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader(
		[[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_TOO_MANY_REQUESTS, ["Retry-After: 180"]]],
		calls
	)
	_write_run(uploader.outbox_path(), "run_throttled.jsonl", 1)
	_mount(uploader)

	uploader.drain()

	var timer: Timer = _retry_timer(uploader)
	assert_object(timer).is_not_null()
	if timer == null:
		return
	assert_bool(is_equal_approx(timer.wait_time, 180.0)).is_true()
	assert_int(_count_runs(uploader.outbox_path())).is_equal(1)


## A hostile or mistaken Retry-After cannot park the outbox for days: it is clamped to the
## same ceiling the exponential backoff climbs to.
func test_a_retry_after_past_the_ceiling_is_clamped() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader(
		[[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_TOO_MANY_REQUESTS, ["Retry-After: 100000"]]],
		calls
	)
	_write_run(uploader.outbox_path(), "run_huge.jsonl", 1)
	_mount(uploader)

	uploader.drain()

	var timer: Timer = _retry_timer(uploader)
	assert_object(timer).is_not_null()
	if timer == null:
		return
	assert_bool(is_equal_approx(timer.wait_time, TelemetryUploader.RETRY_MAX_DELAY)).is_true()


## A Retry-After the client cannot read - the HTTP-date form, or a typo - falls back to the
## ordinary backoff rather than a made-up wait.
func test_an_unreadable_retry_after_falls_back_to_the_default_backoff() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader(
		[[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_TOO_MANY_REQUESTS,
			["Retry-After: Wed, 21 Oct 2026 07:28:00 GMT"]]],
		calls
	)
	_write_run(uploader.outbox_path(), "run_date.jsonl", 1)
	_mount(uploader)

	uploader.drain()

	var timer: Timer = _retry_timer(uploader)
	assert_object(timer).is_not_null()
	if timer == null:
		return
	assert_bool(is_equal_approx(timer.wait_time, TelemetryUploader.RETRY_DELAY)).is_true()


## The pure reader behind the three behaviours above: it takes the delta-seconds form,
## case-insensitively, and nothing else.
func test_retry_after_from_reads_only_the_delta_seconds_form() -> void:
	var uploader: TelemetryUploader = _new_uploader([], [])
	auto_free(uploader)

	assert_bool(is_equal_approx(uploader.retry_after_from(PackedStringArray(["retry-after: 30"])), 30.0)).is_true()
	assert_bool(is_equal_approx(uploader.retry_after_from(PackedStringArray(["Retry-After: 0"])), 0.0)).is_true()
	assert_bool(is_equal_approx(uploader.retry_after_from(PackedStringArray(["Content-Type: application/json"])), 0.0)).is_true()
	assert_bool(is_equal_approx(uploader.retry_after_from(PackedStringArray()), 0.0)).is_true()
	assert_bool(
		is_equal_approx(
			uploader.retry_after_from(PackedStringArray(["Retry-After: 100000"])),
			TelemetryUploader.RETRY_MAX_DELAY
		)
	).is_true()
	assert_bool(
		is_equal_approx(uploader.retry_after_from(PackedStringArray(["Retry-After: 12abc"])), 0.0)
	).is_true()
	assert_bool(
		is_equal_approx(uploader.retry_after_from(PackedStringArray(["Retry-After: 1.5"])), 0.0)
	).is_true()



## The other side of the boundary, so the rule above cannot be satisfied by never
## quarantining anything: a 400/413/422 *is* the batch, so the drain parks it.
func test_a_batch_the_server_calls_malformed_is_quarantined() -> void:
	var still_queued: Array[int] = _calls_that_left_the_run_queued([400, 413, 422])

	assert_array(still_queued).is_empty()
#endregion


#region Credentials
## Supabase reads the anon key as `apikey` at the gateway and as `Authorization: Bearer`
## at the Edge function's JWT check. Sending only `apikey` is a 401 on the default
## deployment, so every batch would be refused (and, with the retry rule above, retried
## forever instead of being quarantined - correct, but it would never upload).
func test_requests_carry_the_anon_key_as_a_bearer_token_too() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	uploader.anon_key_override = "anon-key-123"
	_mount(uploader)

	var headers: PackedStringArray = uploader._headers()

	assert_bool(_has_header(headers, "content-type", "application/json")).is_true()
	assert_bool(_has_header(headers, "apikey", "anon-key-123")).is_true()
	assert_bool(_has_header(headers, "Authorization", "Bearer anon-key-123")).is_true()


## With no key configured there is nothing to authenticate with, so no credential header
## is invented. (A local, endpoint-less build never gets here: `is_enabled()` is false.)
## The overrides are made authoritative so "no key" is stated by the case rather than
## inherited from the shipped project.godot, which now names a real one.
func test_no_credential_header_is_invented_without_a_key() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	uploader.overrides_are_authoritative = true
	_mount(uploader)

	for header: String in uploader._headers():
		assert_bool(header.begins_with("apikey:")).is_false()
		assert_bool(header.begins_with("Authorization:")).is_false()


## Every request names the build, with and without a key: it is what lets the gateway's `forward`
## line and the function's `stored` line be filtered by client version during an incident. The
## server does not trust it (the gateway re-derives its own copy), so it is a diagnostic, and it
## must not be mistaken for a credential.
func test_requests_name_the_build_in_both_headers() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	uploader.anon_key_override = "anon-key-123"
	_mount(uploader)

	var version: String = uploader._game_version()
	var headers: PackedStringArray = uploader._headers()

	assert_bool(_has_header(headers, "x-client-version", version)).is_true()
	assert_bool(_has_header(
		headers, "user-agent", "%s/%s" % [TelemetryUploader.USER_AGENT_PRODUCT, version]
	)).is_true()


## A build with no key still names itself: the header is not part of the credential, and a
## deployment problem with the key would otherwise hide which build was talking.
func test_the_build_is_named_even_without_a_key() -> void:
	var uploader: TelemetryUploader = _new_uploader([], [])
	uploader.overrides_are_authoritative = true
	_mount(uploader)

	assert_bool(_has_header(uploader._headers(), "x-client-version", uploader._game_version())).is_true()
#endregion


#region Batching
## A run with more events than one POST carries is uploaded in pieces, and the file
## is only archived once the last piece has landed.
func test_a_multi_batch_run_is_posted_in_pieces_then_archived() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	_write_run(uploader.outbox_path(), "run_big.jsonl", TelemetryUploader.MAX_EVENTS + 1)
	_mount(uploader)

	uploader.drain()

	assert_int(calls.size()).is_equal(2)
	assert_int(_sent_events(calls[0]).size()).is_equal(TelemetryUploader.MAX_EVENTS)
	assert_int(_sent_events(calls[1]).size()).is_equal(1)
	assert_int(_count_runs(uploader.archive_path())).is_equal(1)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(0)


## The event count is only half the bound: the server refuses a body past 1 MiB with a 413,
## and a 413 is *permanent* to this uploader, so a batch split only by MAX_EVENTS could still
## be refused outright and take the whole run to the rejected folder. The byte budget is
## lowered here so the split is provable with small fixtures.
func test_a_run_is_split_by_the_byte_budget_and_not_only_by_the_event_count() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	uploader.max_batch_bytes = 300
	_write_padded_run(uploader.outbox_path(), "run_wide.jsonl", 5, 96)
	_mount(uploader)

	uploader.drain()

	assert_int(calls.size()).is_equal(3)
	assert_int(_sent_events(calls[0]).size()).is_equal(2)
	assert_int(_sent_events(calls[1]).size()).is_equal(2)
	assert_int(_sent_events(calls[2]).size()).is_equal(1)
	for body: String in calls:
		assert_bool(body.to_utf8_buffer().size() <= uploader.max_batch_bytes).is_true()
	assert_int(_count_runs(uploader.archive_path())).is_equal(1)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(0)


## One event larger than the whole budget still gets its own batch rather than the split
## looping forever trying to fit it inside a batch that can never hold it.
func test_an_event_larger_than_the_budget_becomes_its_own_batch() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	uploader.max_batch_bytes = 64
	_write_padded_run(uploader.outbox_path(), "run_giant.jsonl", 3, 200)
	_mount(uploader)

	uploader.drain()

	assert_int(calls.size()).is_equal(3)
	for body: String in calls:
		assert_int(_sent_events(body).size()).is_equal(1)
	assert_int(_count_runs(uploader.archive_path())).is_equal(1)


## The budget counts UTF-8 *bytes* - what the server's 1 MiB cap counts - not characters, or
## a CJK run (three bytes a glyph) reads inside the budget yet is refused with a permanent
## 413. The fixture is byte-wider than character-wide so the two readings disagree: at a
## budget of 100 one event fits either way, three fit in characters, and not even two fit in
## bytes, so 3 POSTs of one event prove the byte reading. Events carry no numeric field (the
## parser re-serialises a float two bytes longer), which would blur the boundary.
func test_the_byte_budget_measures_utf8_bytes_and_not_characters() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	var wide_char: String = String.chr(WIDE_CODEPOINT)
	var pad: String = wide_char.repeat(WIDE_PAD_CHARS)
	var event: Dictionary = {"pad": pad}
	var event_chars: int = JSON.stringify(event).length()
	var event_bytes: int = JSON.stringify(event).to_utf8_buffer().size()

	assert_int(wide_char.length()).is_equal(1)
	assert_int(wide_char.to_utf8_buffer().size()).is_equal(3)
	assert_bool(event_bytes > event_chars).override_failure_message(
		"the fixture is not multi-byte: %d byte(s) against %d character(s)" % [event_bytes, event_chars]
	).is_true()

	var envelope: int = TelemetryUploader.BATCH_ENVELOPE_BYTES
	var separator: int = TelemetryUploader.BATCH_SEPARATOR_BYTES
	uploader.max_batch_bytes = 100
	assert_bool(envelope + event_bytes <= uploader.max_batch_bytes).override_failure_message(
		"one event must fit the budget, or this case tests the over-budget rule instead"
	).is_true()
	assert_bool(envelope + 2 * event_bytes + separator > uploader.max_batch_bytes).override_failure_message(
		"two events must not fit this budget in bytes, or the split is not the thing under test"
	).is_true()
	assert_bool(envelope + 3 * event_chars + 2 * separator <= uploader.max_batch_bytes).override_failure_message(
		"three events must fit this budget in characters, or the two readings would not differ"
	).is_true()

	_write_wide_run(uploader.outbox_path(), "run_wide.jsonl", 3, pad)
	_mount(uploader)

	uploader.drain()

	assert_int(calls.size()).is_equal(3)
	for body: String in calls:
		assert_int(_sent_events(body).size()).is_equal(1)
		assert_bool(body.to_utf8_buffer().size() <= uploader.max_batch_bytes).is_true()
	assert_int(_count_runs(uploader.archive_path())).is_equal(1)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(0)


## A half-written or truncated file carries nothing worth sending, so it is archived
## without a request rather than blocking the queue.
func test_an_empty_run_file_is_archived_without_a_request() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	_write_run(uploader.outbox_path(), "run_empty.jsonl", 0)
	_mount(uploader)

	uploader.drain()

	assert_int(calls.size()).is_equal(0)
	assert_int(_count_runs(uploader.archive_path())).is_equal(1)


## A file whose every line is unreadable is quarantined, not archived: archiving it would count
## dropped events as delivered.
func test_an_unreadable_run_file_is_quarantined_instead_of_archived() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	_write_raw_run(uploader.outbox_path(), "run_corrupt.jsonl", ["{not json", "also not json"])
	_mount(uploader)

	uploader.drain()

	assert_int(calls.size()).is_equal(0)
	assert_int(_count_runs(uploader.archive_path())).is_equal(0)
	assert_int(_count_runs(uploader.rejected_path())).is_equal(1)
#endregion


#region Gzip encoding
## Without the flag (the override is enough to state it) the body is the plain UTF-8 JSON and
## carries no `Content-Encoding`, so a server that never opted in sees exactly what shipped.
func test_gzip_off_sends_plain_utf8_without_an_encoding_header() -> void:
	var uploader: TelemetryUploader = TelemetryUploader.new()
	uploader.gzip_override = 0

	var payload: Dictionary = uploader.encode_payload("{\"events\":[]}")

	var headers: PackedStringArray = uploader._payload_headers(payload)
	var bytes: PackedByteArray = uploader._payload_bytes(payload)
	uploader.free()

	assert_bool(_has_encoding_header(headers)).is_false()
	assert_str(bytes.get_string_from_utf8()).is_equal("{\"events\":[]}")


## With the flag on, a body large enough to shrink goes out gzip-ed: the `Content-Encoding`
## header is set and the bytes are gzip (magic 1f 8b) that decompress back to the exact JSON.
func test_gzip_on_sends_compressed_body_that_decompresses_to_the_json() -> void:
	var uploader: TelemetryUploader = TelemetryUploader.new()
	uploader.gzip_override = 1
	var body: String = "{\"events\":[%s]}" % "{\"i\":0,\"pad\":\"xxxxxxxxxxxxxxxxxxxxxxxx\"},".repeat(40).trim_suffix(",")

	var payload: Dictionary = uploader.encode_payload(body)

	var headers: PackedStringArray = uploader._payload_headers(payload)
	var bytes: PackedByteArray = uploader._payload_bytes(payload)
	uploader.free()

	assert_bool(_has_encoding_header(headers)).is_true()
	assert_int(bytes.size()).is_less(body.to_utf8_buffer().size())
	assert_int(bytes[0]).is_equal(0x1f)
	assert_int(bytes[1]).is_equal(0x8b)
	assert_str(bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()).is_equal(body)


## A request too small to shrink keeps the plain body: gzip would add a header and a trailer
## and make it larger, and a truthful body is worth more than an unused encoding label.
func test_a_tiny_batch_stays_plain_even_with_gzip_on() -> void:
	var uploader: TelemetryUploader = TelemetryUploader.new()
	uploader.gzip_override = 1

	var payload: Dictionary = uploader.encode_payload("{}")

	var headers: PackedStringArray = uploader._payload_headers(payload)
	var bytes: PackedByteArray = uploader._payload_bytes(payload)
	uploader.free()

	assert_bool(_has_encoding_header(headers)).is_false()
	assert_str(bytes.get_string_from_utf8()).is_equal("{}")


## The flag resolves through the registry, not a hard-coded on: an entry switched off, a share
## of zero, or a name the registry does not know all read as plain.
func test_gzip_follows_the_staged_flag() -> void:
	var uploader: TelemetryUploader = TelemetryUploader.new()
	uploader.flag_definitions = {
		TelemetryUploader.GZIP_FLAG: {"enabled": true, "rollout_percent": 100, "description": "on"},
	}
	assert_bool(uploader.gzip_enabled()).is_true()

	uploader.flag_definitions = {
		TelemetryUploader.GZIP_FLAG: {"enabled": false, "rollout_percent": 100, "description": "off"},
	}
	assert_bool(uploader.gzip_enabled()).is_false()

	uploader.flag_definitions = {"some_other_flag": {"enabled": true, "rollout_percent": 100, "description": "x"}}
	assert_bool(uploader.gzip_enabled()).is_false()
	uploader.free()


## The real drain path routes the encoded payload to the raw transport, so a run is delivered
## as gzip and the file is archived exactly as when the body was plain.
func test_a_drained_run_is_sent_gzip_through_the_raw_transport() -> void:
	var headers_out: Array[PackedStringArray] = []
	var bytes_out: Array[PackedByteArray] = []
	var uploader: TelemetryUploader = _new_raw_uploader([], headers_out, bytes_out)
	uploader.gzip_override = 1
	_write_padded_run(uploader.outbox_path(), "run_gzip.jsonl", 60, 40)

	_mount(uploader)
	uploader.drain()

	assert_int(headers_out.size()).is_greater(0)
	assert_int(bytes_out.size()).is_greater(0)
	assert_bool(_has_encoding_header(headers_out[0])).is_true()
	var decoded: String = bytes_out[0].decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	assert_bool(decoded.contains("\"events\":")).is_true()
	assert_int(_count_runs(uploader.archive_path())).is_equal(1)


func _has_encoding_header(headers: PackedStringArray) -> bool:
	for header: String in headers:
		if header.to_lower() == TelemetryUploader.HEADER_CONTENT_ENCODING.to_lower():
			return true
	return false
#endregion


#region Crash orphans and the archive cap
## With a server configured the sink is HttpBatchSink, which only promotes a run to
## the outbox in `close()`, so a run still in the spool is a crash orphan: it is
## recovered on the next launch instead of being stranded forever.
func test_a_crash_orphan_in_the_spool_is_promoted_when_a_server_is_configured() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	_write_run(uploader.spool_path(), "run_orphan.jsonl", 1)

	_mount(uploader)

	assert_int(_count_runs(uploader.outbox_path())).is_equal(1)
	assert_int(_count_runs(uploader.spool_path())).is_equal(0)


## Recovery is half of the delivery contract, so it waits for the consent the upload does: a
## run spooled on a launch the player had not answered (or had declined) must not be queued for
## a later launch to send. `_ready()` used to promote it whatever the answer was. A headless
## suite is refused as well, so a playtest cannot move the developer's own spool.
func test_a_launch_without_consent_leaves_the_spool_alone() -> void:
	TelemetryConsent.reset_launch_flag()
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	uploader.ignore_gates = false
	_write_run(uploader.spool_path(), "run_unconsented.jsonl", 1)

	_mount(uploader)

	assert_int(_count_runs(uploader.spool_path())).is_equal(1)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(0)


## The real launch order: `ConsentGateBinding.setup()` mounts the uploader while the gate is
## still unanswered, and only afterwards does the answer arrive and the launch drain run. The
## recovery has to happen on that drain, or a crash orphan is stranded for the rest of the
## launch - `_ready()` alone is too early to ever promote it in a real session.
func test_the_launch_drain_promotes_the_crash_orphan_once_the_player_answers() -> void:
	TelemetryConsent.reset_launch_flag()
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	uploader.ignore_gates = false
	_write_run(uploader.spool_path(), "run_orphan.jsonl", 1)

	_mount(uploader)

	assert_int(_count_runs(uploader.spool_path())).is_equal(1)

	uploader.ignore_gates = true
	uploader.drain()

	assert_int(calls.size()).is_equal(1)
	assert_int(_count_runs(uploader.spool_path())).is_equal(0)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(0)
	assert_int(_count_runs(uploader.archive_path())).is_equal(1)


## The sweep is once per launch, and the retry timer can fire a later drain mid-battle while
## the live sink holds its spool file open: renaming that file would upload a half-written run
## (POSIX rename succeeds on an open handle), so a later pass must leave the spool alone.
func test_a_later_drain_leaves_a_newly_spooled_run_alone() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	_write_run(uploader.spool_path(), "run_orphan.jsonl", 1)

	_mount(uploader)
	uploader.drain()
	_write_run(uploader.spool_path(), "run_live.jsonl", 1)
	uploader.drain()

	assert_int(_count_runs(uploader.spool_path())).is_equal(1)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(0)
	assert_int(calls.size()).is_equal(1)


## Without an endpoint the spool *is* the record - Tools/analyze_telemetry.py reads
## it - so the sweep must leave it exactly where it is. An empty `endpoint_override` cannot
## say "no endpoint" on its own: it falls back to the project setting, which now names a
## server, so the overrides are made authoritative as well.
func test_the_spool_is_left_alone_without_a_server() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	uploader.overrides_are_authoritative = true
	uploader.endpoint_override = ""
	_write_run(uploader.spool_path(), "run_local.jsonl", 1)

	_mount(uploader)

	assert_int(_count_runs(uploader.spool_path())).is_equal(1)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(0)


## The archive is a diagnostic trail, not the record, so it is capped instead of
## growing until it fills the player's disk.
func test_the_archive_is_pruned_to_the_cap() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader([], calls)
	for index: int in uploader.archive_keep:
		_write_run(uploader.archive_path(), "run_old_%d.jsonl" % index, 1)
	_write_run(uploader.outbox_path(), "run_new.jsonl", 1)
	_mount(uploader)

	uploader.drain()

	assert_int(_count_runs(uploader.archive_path())).is_equal(uploader.archive_keep)


## The outbox is bounded too: a player who returns after a long time offline must not
## hand the server an unbounded backlog (or fill their own disk). The prune runs at the
## start of a pass, so the cap holds even when the drain cannot deliver anything.
func test_the_outbox_is_pruned_to_the_cap() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader(
		[[HTTPRequest.RESULT_SUCCESS, 503]],
		calls
	)
	uploader.outbox_keep = 3
	for index: int in uploader.outbox_keep:
		_write_run(uploader.outbox_path(), "run_old_%d.jsonl" % index, 1)
	_write_run(uploader.outbox_path(), "run_new.jsonl", 1)
	_mount(uploader)

	uploader.drain()

	assert_int(_count_runs(uploader.outbox_path())).is_equal(uploader.outbox_keep)


## The rejected folder is bounded too: a permanently bad batch that keeps being produced
## cannot grow it without bound.
func test_the_rejected_folder_is_pruned_to_the_cap() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader(
		[[HTTPRequest.RESULT_SUCCESS, 400]],
		calls
	)
	uploader.rejected_keep = 2
	for index: int in uploader.rejected_keep:
		_write_run(uploader.rejected_path(), "run_bad_%d.jsonl" % index, 1)
	_write_run(uploader.outbox_path(), "run_bad_new.jsonl", 1)
	_mount(uploader)

	uploader.drain()

	assert_int(_count_runs(uploader.rejected_path())).is_equal(uploader.rejected_keep)


## The local spool is bounded too: a local-only player's spool *is* the record
## (Tools/analyze_telemetry.py reads it), so the oldest runs are dropped rather than
## letting a long play history fill the disk.
func test_the_local_spool_is_pruned_to_the_cap() -> void:
	var dir_path: String = "%s/%s/spool" % [TEMP_ROOT, TelemetrySchema.new_id()]
	for index: int in 4:
		_write_run(dir_path, "run_old_%d.jsonl" % index, 1)
	var sink: JsonlFileSink = JsonlFileSink.new(dir_path)
	sink.spool_keep = 3

	sink.open("run_new")

	assert_int(_count_runs(dir_path)).is_equal(3)
	sink.close()


## A cap of 0 means "keep only the run being opened": the folder is emptied without an
## out-of-bounds index, which is what the un-clamped count would have produced.
func test_a_zero_spool_cap_keeps_only_the_new_run() -> void:
	var dir_path: String = "%s/%s/spool_zero" % [TEMP_ROOT, TelemetrySchema.new_id()]
	for index: int in 2:
		_write_run(dir_path, "run_old_%d.jsonl" % index, 1)
	var sink: JsonlFileSink = JsonlFileSink.new(dir_path)
	sink.spool_keep = 0

	sink.open("run_new")

	assert_int(_count_runs(dir_path)).is_equal(1)
	sink.close()
#endregion
