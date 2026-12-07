<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TelemetryUploaderTest.gd` — `class_name TelemetryUploaderTest` extends `GdUnitTestSuite`

`819` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the uploader's delivery rules (Managers/TelemetryUploader.gd), which decide whether a finished run reaches the metric server or is lost: - a batch the ser…

Sections: Helpers · Refused batches · Transient failures · Credentials · Batching · Gzip encoding · Crash orphans and the archive cap

Constants:
- L20 `TEMP_ROOT: String = "user://telemetry_uploader_test"`
- L21 `ENDPOINT: String = "https://metrics.invalid/ingest"`
- L24 `RETRYABLE_CODES: Array[int] = [` — The 4xx codes a retry can still fix: 408/429 are timing, 401/403 are a deployment or a key problem (see TelemetryUploader._is_transient).
- L33 `WIDE_CODEPOINT: int = 0x65E5` — One character of the multi-byte padding used by the byte-budget case, U+65E5: one character, three UTF-8 bytes. The budget is measured in bytes precisely becaus…
- L36 `WIDE_PAD_CHARS: int = 12` — Characters of `WIDE_CODEPOINT` in that padding. Twelve is enough for three padded events to fit a budget of 100 counted in characters and not even two counted i…

Public API:
- L40-41 `after() -> void`
- L211-228 `test_a_refused_batch_is_quarantined_and_the_drain_continues() -> void` — A 400 means the batch itself is wrong: retrying it would block every later run behind it, so it is quarantined and the drain moves on.
- L235-259 `test_a_transient_failure_keeps_the_file_and_backs_the_retry_off() -> void` — A dropped connection, a 5xx or a throttle is worth retrying: the file stays put and the pass is retried later, with the wait doubling each time.
- L265-268 `test_a_timeout_a_throttle_and_a_credential_error_are_retried_not_quarantined() -> void` — The 4xx codes a retry *can* fix: 408 and 429 are timing, 401 and 403 are a deployment or key problem. None may be mistaken for the permanent kind - quarantining…
- L274-293 `test_the_retry_backoff_is_spread_but_never_shortened() -> void` — A fleet that all failed at the same moment must not retry in lockstep: each wait carries a random spread of up to `RETRY_JITTER` of the backoff, and never drops…
- L298-314 `test_a_transient_failure_with_jitter_waits_within_the_jittered_band() -> void` — The jitter is wired into the timer, not merely available: a transient failure with jitter on leaves a wait inside [RETRY_DELAY, RETRY_DELAY * (1 + RETRY_JITTER)…
- L320-337 `test_a_retry_after_header_raises_the_wait_to_the_servers_value() -> void` — A throttling gateway's Retry-After is honoured: the client waits the server's own time rather than the shorter default, so a rate-limited client backs off exact…
- L342-357 `test_a_retry_after_past_the_ceiling_is_clamped() -> void` — A hostile or mistaken Retry-After cannot park the outbox for days: it is clamped to the same ceiling the exponential backoff climbs to.
- L362-378 `test_an_unreadable_retry_after_falls_back_to_the_default_backoff() -> void` — A Retry-After the client cannot read - the HTTP-date form, or a typo - falls back to the ordinary backoff rather than a made-up wait.
- L383-405 `test_retry_after_from_reads_only_the_delta_seconds_form() -> void` — The pure reader behind the three behaviours above: it takes the delta-seconds form, case-insensitively, and nothing else.
- L411-414 `test_a_batch_the_server_calls_malformed_is_quarantined() -> void` — The other side of the boundary, so the rule above cannot be satisfied by never quarantining anything: a 400/413/422 *is* the batch, so the drain parks it.
- L423-433 `test_requests_carry_the_anon_key_as_a_bearer_token_too() -> void` — Supabase reads the anon key as `apikey` at the gateway and as `Authorization: Bearer` at the Edge function's JWT check. Sending only `apikey` is a 401 on the de…
- L440-448 `test_no_credential_header_is_invented_without_a_key() -> void` — With no key configured there is nothing to authenticate with, so no credential header is invented. (A local, endpoint-less build never gets here: `is_enabled()`…
- L455-467 `test_requests_name_the_build_in_both_headers() -> void` — Every request names the build, with and without a key: it is what lets the gateway's `forward` line and the function's `stored` line be filtered by client versi…
- L472-477 `test_the_build_is_named_even_without_a_key() -> void` — A build with no key still names itself: the header is not part of the credential, and a deployment problem with the key would otherwise hide which build was tal…
- L484-496 `test_a_multi_batch_run_is_posted_in_pieces_then_archived() -> void` — A run with more events than one POST carries is uploaded in pieces, and the file is only archived once the last piece has landed.
- L503-521 `test_a_run_is_split_by_the_byte_budget_and_not_only_by_the_event_count() -> void` — The event count is only half the bound: the server refuses a body past 1 MiB with a 413, and a 413 is *permanent* to this uploader, so a batch split only by MAX…
- L526-538 `test_an_event_larger_than_the_budget_becomes_its_own_batch() -> void` — One event larger than the whole budget still gets its own batch rather than the split looping forever trying to fit it inside a batch that can never hold it.
- L547-585 `test_the_byte_budget_measures_utf8_bytes_and_not_characters() -> void` — The budget counts UTF-8 *bytes* - what the server's 1 MiB cap counts - not characters, or a CJK run (three bytes a glyph) reads inside the budget yet is refused…
- L590-599 `test_an_empty_run_file_is_archived_without_a_request() -> void` — A half-written or truncated file carries nothing worth sending, so it is archived without a request rather than blocking the queue.
- L606-617 `test_gzip_off_sends_plain_utf8_without_an_encoding_header() -> void` — Without the flag (the override is enough to state it) the body is the plain UTF-8 JSON and carries no `Content-Encoding`, so a server that never opted in sees e…
- L622-637 `test_gzip_on_sends_compressed_body_that_decompresses_to_the_json() -> void` — With the flag on, a body large enough to shrink goes out gzip-ed: the `Content-Encoding` header is set and the bytes are gzip (magic 1f 8b) that decompress back…
- L642-653 `test_a_tiny_batch_stays_plain_even_with_gzip_on() -> void` — A request too small to shrink keeps the plain body: gzip would add a header and a trailer and make it larger, and a truthful body is worth more than an unused e…
- L658-672 `test_gzip_follows_the_staged_flag() -> void` — The flag resolves through the registry, not a hard-coded on: an entry switched off, a share of zero, or a name the registry does not know all read as plain.
- L677-692 `test_a_drained_run_is_sent_gzip_through_the_raw_transport() -> void` — The real drain path routes the encoded payload to the raw transport, so a run is delivered as gzip and the file is archived exactly as when the body was plain.
- L707-715 `test_a_crash_orphan_in_the_spool_is_promoted_when_a_server_is_configured() -> void` — With a server configured the sink is HttpBatchSink, which only promotes a run to the outbox in `close()`, so a run still in the spool is a crash orphan: it is r…
- L722-732 `test_the_spool_is_left_alone_without_a_server() -> void` — Without an endpoint the spool *is* the record - Tools/analyze_telemetry.py reads it - so the sweep must leave it exactly where it is. An empty `endpoint_overrid…
- L737-747 `test_the_archive_is_pruned_to_the_cap() -> void` — The archive is a diagnostic trail, not the record, so it is capped instead of growing until it fills the player's disk.
- L753-767 `test_the_outbox_is_pruned_to_the_cap() -> void` — The outbox is bounded too: a player who returns after a long time offline must not hand the server an unbounded backlog (or fill their own disk). The prune runs…
- L772-786 `test_the_rejected_folder_is_pruned_to_the_cap() -> void` — The rejected folder is bounded too: a permanently bad batch that keeps being produced cannot grow it without bound.
- L792-802 `test_the_local_spool_is_pruned_to_the_cap() -> void` — The local spool is bounded too: a local-only player's spool *is* the record (Tools/analyze_telemetry.py reads it), so the oldest runs are dropped rather than le…
- L807-817 `test_a_zero_spool_cap_keeps_only_the_new_run() -> void` — A cap of 0 means "keep only the run being opened": the folder is emptied without an out-of-bounds index, which is what the un-clamped count would have produced.

Private:
- L44-51 `_remove_tree`
- L58-76 `_new_uploader`
- L79-96 `_new_raw_uploader`
- L100-102 `_mount`
- L105-112 `_write_run`
- L118-126 `_write_padded_run`
- L129-136 `_write_wide_run`
- L139-147 `_count_runs`
- L150-151 `_retry_timer`
- L154-163 `_sent_events`
- L166-174 `_has_header`
- L179-187 `_drained_uploader_with_response`
- L190-195 `_quarantined_codes`
- L198-204 `_calls_that_left_the_run_queued`
- L695-699 `_has_encoding_header`

Uses: JsonlFileSink, TelemetrySchema, TelemetryUploader
Used by: —
Loads: —

