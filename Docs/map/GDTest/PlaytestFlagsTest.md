<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/PlaytestFlagsTest.gd` — `class_name PlaytestFlagsTest` extends `GdUnitTestSuite`

`120` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the `--flag` grammar a capture is configured with (Tools/PlaytestFlags.gd). The failure this pins is a quiet one: a runner that ignored an override still…

Public API:
- L12-18 `test_a_value_lands_as_a_bool() -> void`
- L21-31 `test_every_spelled_word_resolves_to_its_bool() -> void`
- L34-39 `test_the_later_argument_wins() -> void`
- L42-49 `test_an_argument_without_a_value_is_refused_by_name() -> void`
- L52-59 `test_a_value_that_is_not_a_bool_is_refused() -> void`
- L62-71 `test_a_name_that_is_not_snake_case_is_refused() -> void`
- L74-82 `test_an_unknown_but_well_formed_name_is_still_accepted() -> void`
- L85-92 `test_a_command_line_without_flags_changes_nothing() -> void`
- L95-101 `test_a_bad_flag_does_not_stop_the_good_one_beside_it() -> void`

Private:
- L104-109 `_flag`
- L113-118 `_flag_missing`

Uses: PlaytestFlags
Used by: —
Loads: —

