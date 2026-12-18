<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CodeIndexTest.gd` — `class_name CodeIndexTest` extends `GdUnitTestSuite`

`384` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for Tools/CodeIndexParser.gd, the pure parsing layer behind the generated navigation set (Docs/). Each fixture is an inline script so the test nev…

Constants:
- L8 `SCRIPT_PATH: String = "res://Fixture/Thing.gd"`
- L9 `SCENE_PATH: String = "res://Fixture/Thing.tscn"`

Public API:
- L95-100 `test_script_header_doc_becomes_the_summary() -> void`
- L103-106 `test_member_doc_is_not_the_file_summary() -> void`
- L111-116 `test_the_overview_role_is_capped_without_touching_short_roles() -> void` — The overview table is the one artifact with a hard byte budget, so its role cell is capped harder than a page header; the full sentence stays on the script's pa…
- L119-135 `test_declarations_are_classified_by_kind() -> void`
- L155-171 `test_regions_and_two_line_annotations_are_collected() -> void`
- L174-182 `test_a_member_doc_block_belongs_to_the_declaration_below_it() -> void`
- L187-199 `test_an_unrelated_annotation_cancels_the_pending_export() -> void` — An annotation that is neither `@export` nor `@onready` drops whatever was pending, so a `@tool` sitting between the annotation and its `var` leaves a plain vari…
- L202-210 `test_wrapped_signature_keeps_arguments_and_return_type() -> void`
- L213-218 `test_last_function_range_reaches_the_end_of_the_file() -> void`
- L221-229 `test_enum_block_range_and_values() -> void`
- L232-242 `test_one_line_enum_is_parsed() -> void`
- L245-262 `test_inner_class_is_listed_without_flattening_members() -> void`
- L265-271 `test_crlf_input_matches_lf_input() -> void`
- L274-280 `test_scene_script_reference_uses_the_path_not_the_uid() -> void`
- L283-291 `test_scene_node_depths_and_instance() -> void`
- L294-302 `test_scene_without_a_script_still_parses() -> void`
- L305-311 `test_data_file_shape_entries_and_keys() -> void`
- L314-318 `test_data_file_array_shape() -> void`
- L321-324 `test_page_file_names_are_derived_from_the_source_path() -> void`
- L327-339 `test_dependency_scan_ignores_comments() -> void`
- L345-358 `test_dependency_scan_ignores_class_names_inside_string_literals() -> void` — A class name that only ever appears inside a string - a tool's rule list, a fixture, a scene path - is not a dependency. Counted as one, it inflates the class's…
- L363-369 `test_strip_literals_keeps_the_lines_shape() -> void` — The literal is blanked rather than removed, so the line's shape - and therefore a whole-word match next to it - is unchanged. A trailing comment is dropped.
- L372-383 `test_resource_refs_are_deduplicated_and_skip_addons() -> void`

Private:
- L11-41 `_script_fixture`
- L44-55 `_member_doc_fixture`
- L58-64 `_function_named`
- L67-72 `_entry_at`
- L75-92 `_scene_fixture`
- L138-152 `_annotation_fixture`

Uses: CodeIndexParser
Used by: —
Loads: res://Fixture/Thing.gd, res://Fixture/Thing.tscn, res://Scenes/Cards/CardUI.tscn, res://Data/json/units.json, res://Data/json/waves.json

