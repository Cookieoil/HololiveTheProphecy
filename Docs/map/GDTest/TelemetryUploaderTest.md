<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TelemetryUploaderTest.gd` — `class_name TelemetryUploaderTest` extends `GdUnitTestSuite`

`543` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the uploader's delivery rules (Managers/TelemetryUploader.gd), which decide whether a finished run reaches the metric server or is lost: - a batch the ser…

Sections: Helpers · Refused batches · Transient failures · Credentials · Batching · Crash orphans and the archive cap

Constants:
- L20 `TEMP_ROOT: String = "user://telemetry_uploader_test"`
- L21 `ENDPOINT: String = "https://metrics.invalid/ingest"`
- L24 `RETRYABLE_CODES: Array[int] = [` — The 4xx codes a retry can still fix: 408/429 are timing, 401/403 are a deployment or a key problem (see TelemetryUploader._is_transient).

Public API:
- L33-34 `after() -> void`
- L159-176 `test_a_refused_batch_is_quarantined_and_the_drain_continues() -> void` — A 400 means the batch itself is wrong: retrying it would block every later run behind it, so it is quarantined and the drain moves on.
- L183-207 `test_a_transient_failure_keeps_the_file_and_backs_the_retry_off() -> void` — A dropped connection, a 5xx or a throttle is worth retrying: the file stays put and the pass is retried later, with the wait doubling each time.
- L213-216 `test_a_timeout_a_throttle_and_a_credential_error_are_retried_not_quarantined() -> void` — The 4xx codes a retry *can* fix: 408 and 429 are timing, 401 and 403 are a deployment or key problem. None may be mistaken for the permanent kind - quarantining…
- L222-241 `test_the_retry_backoff_is_spread_but_never_shortened() -> void` — A fleet that all failed at the same moment must not retry in lockstep: each wait carries a random spread of up to `RETRY_JITTER` of the backoff, and never drops…
- L246-262 `test_a_transient_failure_with_jitter_waits_within_the_jittered_band() -> void` — The jitter is wired into the timer, not merely available: a transient failure with jitter on leaves a wait inside [RETRY_DELAY, RETRY_DELAY * (1 + RETRY_JITTER)…
- L268-285 `test_a_retry_after_header_raises_the_wait_to_the_servers_value() -> void` — A throttling gateway's Retry-After is honoured: the client waits the server's own time rather than the shorter default, so a rate-limited client backs off exact…
- L290-305 `test_a_retry_after_past_the_ceiling_is_clamped() -> void` — A hostile or mistaken Retry-After cannot park the outbox for days: it is clamped to the same ceiling the exponential backoff climbs to.
- L310-326 `test_an_unreadable_retry_after_falls_back_to_the_default_backoff() -> void` — A Retry-After the client cannot read - the HTTP-date form, or a typo - falls back to the ordinary backoff rather than a made-up wait.
- L331-353 `test_retry_after_from_reads_only_the_delta_seconds_form() -> void` — The pure reader behind the three behaviours above: it takes the delta-seconds form, case-insensitively, and nothing else.
- L359-362 `test_a_batch_the_server_calls_malformed_is_quarantined() -> void` — The other side of the boundary, so the rule above cannot be satisfied by never quarantining anything: a 400/413/422 *is* the batch, so the drain parks it.
- L371-381 `test_requests_carry_the_anon_key_as_a_bearer_token_too() -> void` — Supabase reads the anon key as `apikey` at the gateway and as `Authorization: Bearer` at the Edge function's JWT check. Sending only `apikey` is a 401 on the de…
- L386-393 `test_no_credential_header_is_invented_without_a_key() -> void` — With no key configured there is nothing to authenticate with, so no credential header is invented. (A local, endpoint-less build never gets here: `is_enabled()`…
- L400-412 `test_a_multi_batch_run_is_posted_in_pieces_then_archived() -> void` — A run with more events than one POST carries is uploaded in pieces, and the file is only archived once the last piece has landed.
- L417-426 `test_an_empty_run_file_is_archived_without_a_request() -> void` — A half-written or truncated file carries nothing worth sending, so it is archived without a request rather than blocking the queue.
- L434-442 `test_a_crash_orphan_in_the_spool_is_promoted_when_a_server_is_configured() -> void` — With a server configured the sink is HttpBatchSink, which only promotes a run to the outbox in `close()`, so a run still in the spool is a crash orphan: it is r…
- L447-456 `test_the_spool_is_left_alone_without_a_server() -> void` — Without an endpoint the spool *is* the record - Tools/analyze_telemetry.py reads it - so the sweep must leave it exactly where it is.
- L461-471 `test_the_archive_is_pruned_to_the_cap() -> void` — The archive is a diagnostic trail, not the record, so it is capped instead of growing until it fills the player's disk.
- L477-491 `test_the_outbox_is_pruned_to_the_cap() -> void` — The outbox is bounded too: a player who returns after a long time offline must not hand the server an unbounded backlog (or fill their own disk). The prune runs…
- L496-510 `test_the_rejected_folder_is_pruned_to_the_cap() -> void` — The rejected folder is bounded too: a permanently bad batch that keeps being produced cannot grow it without bound.
- L516-526 `test_the_local_spool_is_pruned_to_the_cap() -> void` — The local spool is bounded too: a local-only player's spool *is* the record (Tools/analyze_telemetry.py reads it), so the oldest runs are dropped rather than le…
- L531-541 `test_a_zero_spool_cap_keeps_only_the_new_run() -> void` — A cap of 0 means "keep only the run being opened": the folder is emptied without an out-of-bounds index, which is what the un-clamped count would have produced.

Private:
- L37-44 `_remove_tree`
- L51-69 `_new_uploader`
- L72-74 `_mount`
- L77-84 `_write_run`
- L87-95 `_count_runs`
- L98-99 `_retry_timer`
- L102-111 `_sent_events`
- L114-122 `_has_header`
- L127-135 `_drained_uploader_with_response`
- L138-143 `_quarantined_codes`
- L146-152 `_calls_that_left_the_run_queued`

Uses: JsonlFileSink, TelemetrySchema, TelemetryUploader
Used by: —
Loads: —

