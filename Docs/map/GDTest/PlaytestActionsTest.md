<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/PlaytestActionsTest.gd` — `class_name PlaytestActionsTest` extends `GdUnitTestSuite`

`180` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the playtest action-script parser (Tools/PlaytestActions.gd). The parser is the gate on the playtest runner's input, so a step it silently drops is a gree…

Constants:
- L9 `LINE_SCRIPT: String`
- L10 `JSON_SCRIPT: String = """`

Public API:
- L19-30 `test_the_line_form_parses_every_action() -> void`
- L33-39 `test_the_json_form_parses_and_coerces_numbers() -> void`
- L42-45 `test_an_empty_script_is_refused() -> void`
- L48-51 `test_an_unknown_action_is_refused_by_name() -> void`
- L54-57 `test_an_unknown_key_on_a_step_is_refused() -> void`
- L60-71 `test_the_required_fields_of_each_action_are_enforced() -> void`
- L74-77 `test_a_broken_json_script_is_refused() -> void`
- L80-83 `test_usage_lists_every_action() -> void`
- L86-97 `test_dragging_a_handle_and_clicking_a_tab_parse() -> void`
- L100-107 `test_the_new_actions_require_their_fields() -> void`
- L110-116 `test_scrubbing_a_slider_parses_a_normalised_value() -> void`
- L119-130 `test_a_scrub_without_a_usable_value_is_refused() -> void`
- L133-143 `test_a_record_step_parses_its_shorthands() -> void`
- L146-157 `test_a_record_step_defaults_its_stride_and_takes_a_json_watch_list() -> void`
- L160-178 `test_a_record_step_that_could_write_outside_the_capture_is_refused() -> void`

Uses: PlaytestActions
Used by: —
Loads: —

