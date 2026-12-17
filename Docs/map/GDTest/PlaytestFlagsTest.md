<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/PlaytestFlagsTest.gd` — `class_name PlaytestFlagsTest` extends `GdUnitTestSuite`

`171` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the `--flag` grammar a capture is configured with (Tools/PlaytestFlags.gd). The failure this pins is a quiet one: a runner that ignored an override still…

Public API:
- L14-20 `test_a_value_lands_as_a_bool() -> void`
- L23-33 `test_every_spelled_word_resolves_to_its_bool() -> void`
- L36-41 `test_the_later_argument_wins() -> void`
- L44-51 `test_an_argument_without_a_value_is_refused_by_name() -> void`
- L54-61 `test_a_value_that_is_not_a_bool_is_refused() -> void`
- L64-73 `test_a_name_that_is_not_snake_case_is_refused() -> void`
- L76-82 `test_an_unknown_but_well_formed_name_is_still_accepted() -> void`
- L85-92 `test_a_command_line_without_flags_changes_nothing() -> void`
- L95-101 `test_a_bad_flag_does_not_stop_the_good_one_beside_it() -> void`
- L104-110 `test_a_parked_flag_is_not_forced_back_on() -> void`
- L113-118 `test_a_staged_flag_is_still_forced_past_its_canary() -> void`
- L121-131 `test_an_explicit_argument_still_reaches_a_parked_flag() -> void`
- L134-136 `test_no_registry_keeps_every_override() -> void`
- L139-144 `test_a_zero_rollout_counts_as_parked() -> void`
- L147-153 `test_an_override_that_forces_off_survives_a_parked_switch() -> void`

Private:
- L156-161 `_flag`
- L164-169 `_flag_missing`

Uses: PlaytestFlags
Used by: —
Loads: —

