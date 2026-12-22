<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/KanbanPluginTest.gd` — `class_name KanbanPluginTest` extends `GdUnitTestSuite`

`249` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the vendored Kanban board's schema and the scripts this project edited. Every GDScript gate in `Tools/preflight.ps1` skips `addons/`, so a broken preload…

Constants:
- L10 `BOARD`
- L11 `TASK`
- L12 `STAGE`
- L14 `EDITED_SCRIPTS: PackedStringArray = [`

Public API:
- L40-43 `test_every_edited_script_parses_and_resolves_its_preloads() -> void`
- L46-70 `test_legacy_tasks_get_sequential_codes_and_round_trip() -> void`
- L73-85 `test_cloning_a_task_mints_a_new_code_instead_of_reusing_one() -> void`
- L88-105 `test_sprint_media_fields_survive_a_round_trip() -> void`
- L108-114 `test_a_done_column_is_data_not_a_title_match() -> void`
- L117-134 `test_a_repaired_code_never_reuses_a_deleted_task_number() -> void`
- L137-139 `test_a_new_task_is_stamped_in_utc() -> void`
- L142-153 `test_a_media_path_is_resolved_inside_the_media_folder_only() -> void`
- L156-192 `test_a_long_media_list_scrolls_instead_of_growing_the_dialog() -> void`
- L195-209 `test_the_sprint_bar_names_when_the_card_was_measured() -> void`
- L212-222 `test_the_sprint_refresh_never_spawns_outside_the_editor() -> void`
- L225-248 `test_a_media_thumbnail_is_cached_and_downscaled() -> void`

Private:
- L24-37 `_board_json`

Uses: —
Used by: —
Loads: res://kanban_media/a.png

