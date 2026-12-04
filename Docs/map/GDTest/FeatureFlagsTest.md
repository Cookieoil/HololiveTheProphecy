<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/FeatureFlagsTest.gd` — `class_name FeatureFlagsTest` extends `GdUnitTestSuite`

`321` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the feature-flag registry (Core/FeatureFlags.gd): deterministic bucketing, the precedence order, and the rule that an unknown flag is always off.

Constants:
- L6 `SHIPPED_PATH: String = "res://Data/json/features.json"`

Public API:
- L56-59 `test_the_shipped_features_file_is_valid() -> void`
- L62-66 `test_bucketing_is_deterministic_and_in_range() -> void`
- L69-76 `test_a_flag_spreads_across_buckets() -> void`
- L79-88 `test_precedence_override_then_kill_switch_then_rollout() -> void`
- L91-95 `test_an_unknown_flag_is_off() -> void`
- L98-103 `test_a_half_rollout_is_on_for_roughly_half_the_seeds() -> void`
- L106-119 `test_a_malformed_registry_reports_every_problem() -> void`
- L122-128 `test_evaluate_reports_flags_in_name_order() -> void`
- L133-145 `test_a_typoed_key_is_rejected_instead_of_defaulting_to_full_rollout() -> void` — The typo trap this guard exists for: `rollout_pct` would otherwise read as "rollout_percent unset", and unset means 100% - a 5% canary shipping to everyone.
- L182-194 `test_an_unreadable_rollout_percent_fails_closed() -> void` — A value nobody can read must never become a full rollout: the fallback for a broken `rollout_percent` is off, not everyone (it used to fall back to 100%).
- L197-209 `test_a_valid_rollout_percent_is_kept() -> void`
- L215-227 `test_a_staged_rollout_needs_a_declared_reason() -> void` — The default is every run, so a share below it is only allowed when the entry says why. A switch staged on a quarter of the runs is a switch three players in fou…
- L233-237 `test_a_blank_canary_reason_is_rejected() -> void` — A blank reason is the field failing at its one job, so it is reported on its own line as well as leaving the share unexplained - two findings for one broken fie…
- L241-246 `test_a_canary_reason_that_is_not_text_is_rejected() -> void` — A reason that is not text cannot be read as one either, for the same two findings.
- L251-256 `test_a_canary_reason_on_a_full_rollout_is_stale() -> void` — A full rollout keeps no argument it no longer needs: a canary note beside a flag every run gets is the stale copy that goes on saying 25% beside a value of 100.
- L261-276 `test_a_run_can_flip_a_flag_through_the_debug_tool() -> void` — The tester tool path: a flag flipped mid-run re-resolves through the same code the setup path uses, and an unknown name is refused instead of invented.
- L280-289 `test_an_override_beats_the_rollout() -> void` — An override is the highest precedence, so it wins over a rollout of zero.
- L293-298 `test_a_run_without_flags_reports_nothing() -> void` — A run with no flags still reports an empty registry rather than failing.
- L301-308 `test_an_unknown_top_level_key_is_rejected() -> void`
- L311-320 `test_a_non_string_description_is_rejected() -> void`

Private:
- L9-18 `_state_with_flags`
- L21-53 `_definitions`
- L150-156 `_errors_for`
- L161-177 `_stored_percent`

Uses: FeatureFlags, GameState
Used by: —
Loads: res://Data/json/features.json

