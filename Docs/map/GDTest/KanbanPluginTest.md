<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/KanbanPluginTest.gd` — `class_name KanbanPluginTest` extends `GdUnitTestSuite`

`387` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the vendored Kanban board's schema and the scripts this project edited. Every GDScript gate in `Tools/preflight.ps1` skips `addons/`, so a broken preload…

Constants:
- L10 `BOARD`
- L11 `TASK`
- L12 `STAGE`
- L14 `EDITED_SCRIPTS: PackedStringArray = [`

Public API:
- L42-45 `test_every_edited_script_parses_and_resolves_its_preloads() -> void`
- L48-72 `test_legacy_tasks_get_sequential_codes_and_round_trip() -> void`
- L75-87 `test_cloning_a_task_mints_a_new_code_instead_of_reusing_one() -> void`
- L90-107 `test_sprint_media_fields_survive_a_round_trip() -> void`
- L110-116 `test_a_done_column_is_data_not_a_title_match() -> void`
- L119-136 `test_a_repaired_code_never_reuses_a_deleted_task_number() -> void`
- L139-141 `test_a_new_task_is_stamped_in_utc() -> void`
- L144-155 `test_a_media_path_is_resolved_inside_the_media_folder_only() -> void`
- L158-194 `test_a_long_media_list_scrolls_instead_of_growing_the_dialog() -> void`
- L197-211 `test_the_sprint_bar_names_when_the_card_was_measured() -> void`
- L214-224 `test_the_sprint_refresh_never_spawns_outside_the_editor() -> void`
- L227-257 `test_the_goal_row_is_editable_and_its_commands_are_hyphen_safe() -> void`
- L260-274 `test_a_goal_edit_never_spawns_outside_the_editor() -> void`
- L277-300 `test_a_media_thumbnail_is_cached_and_downscaled() -> void`
- L303-320 `test_a_renamed_done_column_still_closes_and_a_task_round_trips_its_stamp() -> void`
- L323-346 `test_a_task_closed_today_is_stamped_then_archived_after_thirty_days() -> void`
- L349-357 `test_a_task_that_never_closed_is_never_archived() -> void`
- L360-371 `test_the_shared_stamp_rule_starts_the_clock_on_entering_done() -> void`
- L374-386 `test_a_board_with_no_done_column_archives_nothing() -> void`

Private:
- L26-39 `_board_json`

Uses: —
Used by: —
Loads: res://kanban_media/a.png

