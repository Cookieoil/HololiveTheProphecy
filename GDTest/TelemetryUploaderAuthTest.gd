class_name TelemetryUploaderAuthTest
extends GdUnitTestSuite
## Locks the uploader's credential circuit breaker (Managers/TelemetryUploader.gd): a refused
## credential is retried, because a key rotation heals, but a *run* of refusals ends the launch.
##
## A revoked key is the one delivery failure a session cannot wait out. Without the cap,
## `_is_transient` keeps a 401/403 queued and the backoff polls a dead key every ten minutes
## until the player quits - burning the endpoint's quota and the player's battery while the run
## never lands. With it, the pass ends without arming the retry timer and the files stay in the
## outbox for a build that carries a valid key, so nothing is thrown away.
##
## Every case drives a scripted transport, so no socket is opened and nothing is timed.

const TEMP_ROOT: String = "user://telemetry_uploader_auth_test"
const ENDPOINT: String = "https://metrics.invalid/ingest"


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
	return _uploader_at("%s/%s" % [TEMP_ROOT, TelemetrySchema.new_id()], responses, calls)


func _uploader_at(root: String, responses: Array, calls: Array[String]) -> TelemetryUploader:
	var uploader: TelemetryUploader = TelemetryUploader.new()
	uploader.name = "TestAuthUploader"
	uploader.telemetry_root = root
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
#endregion


#region Credential circuit breaker
## A revoked key never heals within one session, so after MAX_AUTH_FAILURES refusals the pass
## ends without arming the retry timer: the run stays queued for a build that carries a working
## key instead of spending a request every ten minutes until the player quits, and a later drain
## trigger in the same launch spends none either.
func test_repeated_credential_refusals_stop_this_launch_without_arming_the_retry() -> void:
	var calls: Array[String] = []
	var refusals: Array = []
	for _attempt: int in TelemetryUploader.MAX_AUTH_FAILURES:
		refusals.append([HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_UNAUTHORIZED])
	var uploader: TelemetryUploader = _new_uploader(refusals, calls)
	_write_run(uploader.outbox_path(), "run_revoked.jsonl", 1)
	_mount(uploader)

	for _attempt: int in TelemetryUploader.MAX_AUTH_FAILURES:
		uploader.drain()

	assert_int(calls.size()).is_equal(TelemetryUploader.MAX_AUTH_FAILURES)
	var timer: Timer = _retry_timer(uploader)
	assert_object(timer).is_not_null()
	if timer == null:
		return
	assert_bool(timer.is_stopped()).is_true()
	assert_int(_count_runs(uploader.outbox_path())).is_equal(1)
	assert_int(_count_runs(uploader.rejected_path())).is_equal(0)

	uploader.drain()
	assert_int(calls.size()).is_equal(TelemetryUploader.MAX_AUTH_FAILURES)


## The cap counts *consecutive* refusals, not cumulative ones: a batch the server accepts in
## between resets it, so a key rotation that answers 401 for a moment does not disarm the
## uploader for the rest of the session - and the cap still fires on the refusals after it.
func test_an_accepted_batch_resets_the_credential_failure_count() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader(
		[
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_FORBIDDEN],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_OK],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_FORBIDDEN],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_FORBIDDEN],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_FORBIDDEN],
		],
		calls
	)
	_write_run(uploader.outbox_path(), "run_first.jsonl", 1)
	_write_run(uploader.outbox_path(), "run_second.jsonl", 1)
	_mount(uploader)

	uploader.drain()
	uploader.drain()
	uploader.drain()

	var timer: Timer = _retry_timer(uploader)
	assert_object(timer).is_not_null()
	if timer == null:
		return
	assert_bool(timer.is_stopped()).is_false()
	assert_int(_count_runs(uploader.archive_path())).is_equal(1)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(1)

	uploader.drain()

	assert_bool(timer.is_stopped()).is_true()
	assert_int(calls.size()).is_equal(5)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(1)


## A non-auth answer breaks the refusal streak: a 5xx between two 401s means the refusals were
## not consecutive, so the cap must count again from that point instead of firing one early.
func test_an_answered_non_auth_status_breaks_the_refusal_streak() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader(
		[
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_UNAUTHORIZED],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_UNAUTHORIZED],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_SERVICE_UNAVAILABLE],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_UNAUTHORIZED],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_UNAUTHORIZED],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_UNAUTHORIZED],
		],
		calls
	)
	_write_run(uploader.outbox_path(), "run_flaky_key.jsonl", 1)
	_mount(uploader)

	uploader.drain()
	uploader.drain()
	uploader.drain()
	uploader.drain()
	uploader.drain()

	var timer: Timer = _retry_timer(uploader)
	assert_object(timer).is_not_null()
	if timer == null:
		return
	assert_int(calls.size()).is_equal(5)
	assert_bool(timer.is_stopped()).is_false()
	assert_int(_count_runs(uploader.outbox_path())).is_equal(1)

	uploader.drain()

	assert_int(calls.size()).is_equal(6)
	assert_bool(timer.is_stopped()).is_true()
	assert_int(_count_runs(uploader.outbox_path())).is_equal(1)
	assert_int(_count_runs(uploader.rejected_path())).is_equal(0)


## The streak ends on a rejected batch as well: a 400 quarantines the file and the refusal count
## starts again from zero, so a 401 on the run behind it does not tip the cap over and abandon a
## launch whose refusals were never consecutive.
func test_a_rejected_batch_breaks_the_refusal_streak() -> void:
	var calls: Array[String] = []
	var uploader: TelemetryUploader = _new_uploader(
		[
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_UNAUTHORIZED],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_UNAUTHORIZED],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_BAD_REQUEST],
			[HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_UNAUTHORIZED],
		],
		calls
	)
	_write_run(uploader.outbox_path(), "run_first.jsonl", 1)
	_write_run(uploader.outbox_path(), "run_second.jsonl", 1)
	_mount(uploader)

	uploader.drain()
	uploader.drain()
	uploader.drain()

	var timer: Timer = _retry_timer(uploader)
	assert_object(timer).is_not_null()
	if timer == null:
		return
	assert_int(calls.size()).is_equal(4)
	assert_bool(timer.is_stopped()).is_false()
	assert_int(_count_runs(uploader.rejected_path())).is_equal(1)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(1)

	uploader.drain()

	assert_int(calls.size()).is_equal(5)
	assert_int(_count_runs(uploader.archive_path())).is_equal(1)
	assert_int(_count_runs(uploader.outbox_path())).is_equal(0)


## "Play Again" reloads BattleScene, which builds a new uploader - so a breaker held on the node
## would forget the dead key at every reload and spend three more requests on every run after it.
func test_the_breaker_outlives_the_node_a_scene_reload_rebuilds() -> void:
	var root: String = "%s/%s" % [TEMP_ROOT, TelemetrySchema.new_id()]
	var first_calls: Array[String] = []
	var refusals: Array = []
	for _attempt: int in TelemetryUploader.MAX_AUTH_FAILURES:
		refusals.append([HTTPRequest.RESULT_SUCCESS, HTTPClient.RESPONSE_UNAUTHORIZED])
	var first: TelemetryUploader = _uploader_at(root, refusals, first_calls)
	_write_run(first.outbox_path(), "run_revoked.jsonl", 1)
	add_child(first)
	for _attempt: int in TelemetryUploader.MAX_AUTH_FAILURES:
		first.drain()
	assert_int(first_calls.size()).is_equal(TelemetryUploader.MAX_AUTH_FAILURES)
	remove_child(first)
	first.free()

	var second_calls: Array[String] = []
	var second: TelemetryUploader = _uploader_at(root, [], second_calls)
	_mount(second)

	second.drain()

	assert_int(second_calls.size()).is_equal(0)
	assert_int(_count_runs(second.outbox_path())).is_equal(1)
#endregion
