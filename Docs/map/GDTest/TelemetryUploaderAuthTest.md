<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TelemetryUploaderAuthTest.gd` — `class_name TelemetryUploaderAuthTest` extends `GdUnitTestSuite`

`264` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the uploader's credential circuit breaker (Managers/TelemetryUploader.gd): a refused credential is retried, because a key rotation heals, but a *run* of r…

Sections: Helpers · Credential circuit breaker

Constants:
- L14 `TEMP_ROOT: String = "user://telemetry_uploader_auth_test"`
- L15 `ENDPOINT: String = "https://metrics.invalid/ingest"`

Public API:
- L19-20 `before_test() -> void`
- L23-25 `after() -> void`
- L97-119 `test_repeated_credential_refusals_stop_this_launch_without_arming_the_retry() -> void` — A revoked key never heals within one session, so after MAX_AUTH_FAILURES refusals the pass ends without arming the retry timer: the run stays queued for a build…
- L125-157 `test_an_accepted_batch_resets_the_credential_failure_count() -> void` — The cap counts *consecutive* refusals, not cumulative ones: a batch the server accepts in between resets it, so a key rotation that answers 401 for a moment doe…
- L162-197 `test_an_answered_non_auth_status_breaks_the_refusal_streak() -> void` — A non-auth answer breaks the refusal streak: a 5xx between two 401s means the refusals were not consecutive, so the cap must count again from that point instead…
- L203-235 `test_a_rejected_batch_breaks_the_refusal_streak() -> void` — The streak ends on a rejected batch as well: a 400 quarantines the file and the refusal count starts again from zero, so a 401 on the run behind it does not tip…
- L240-262 `test_the_breaker_outlives_the_node_a_scene_reload_rebuilds() -> void` — "Play Again" reloads BattleScene, which builds a new uploader - so a breaker held on the node would forget the dead key at every reload and spend three more req…

Private:
- L28-35 `_remove_tree`
- L38-39 `_new_uploader`
- L42-58 `_uploader_at`
- L61-63 `_mount`
- L66-73 `_write_run`
- L76-84 `_count_runs`
- L87-88 `_retry_timer`

Uses: JsonlFileSink, TelemetrySchema, TelemetryUploader
Used by: —
Loads: —

