<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CodeIndexTest.gd` — `class_name CodeIndexTest` extends `GdUnitTestSuite`

`393` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for Tools/CodeIndexParser.gd, the pure parsing layer behind the generated navigation set (Docs/). Each fixture is an inline script so the test nev…

Constants:
- L8 `SCRIPT_PATH: String = "res://Fixture/Thing.gd"`
- L9 `SCENE_PATH: String = "res://Fixture/Thing.tscn"`

Public API:
- L97-102 `test_script_header_doc_becomes_the_summary() -> void`
- L105-110 `test_member_doc_is_not_the_file_summary() -> void`
- L115-120 `test_the_overview_role_is_capped_without_touching_short_roles() -> void` — The overview table is the one artifact with a hard byte budget, so its role cell is capped harder than a page header; the full sentence stays on the script's pa…
- L123-139 `test_declarations_are_classified_by_kind() -> void`
- L159-176 `test_regions_and_two_line_annotations_are_collected() -> void`
- L179-188 `test_a_member_doc_block_belongs_to_the_declaration_below_it() -> void`
- L193-205 `test_an_unrelated_annotation_cancels_the_pending_export() -> void` — An annotation that is neither `@export` nor `@onready` drops whatever was pending, so a `@tool` sitting between the annotation and its `var` leaves a plain vari…
- L208-217 `test_wrapped_signature_keeps_arguments_and_return_type() -> void`
- L220-225 `test_last_function_range_reaches_the_end_of_the_file() -> void`
- L228-236 `test_enum_block_range_and_values() -> void`
- L239-249 `test_one_line_enum_is_parsed() -> void`
- L252-270 `test_inner_class_is_listed_without_flattening_members() -> void`
- L273-279 `test_crlf_input_matches_lf_input() -> void`
- L282-288 `test_scene_script_reference_uses_the_path_not_the_uid() -> void`
- L291-300 `test_scene_node_depths_and_instance() -> void`
- L303-311 `test_scene_without_a_script_still_parses() -> void`
- L314-320 `test_data_file_shape_entries_and_keys() -> void`
- L323-327 `test_data_file_array_shape() -> void`
- L330-333 `test_page_file_names_are_derived_from_the_source_path() -> void`
- L336-348 `test_dependency_scan_ignores_comments() -> void`
- L354-367 `test_dependency_scan_ignores_class_names_inside_string_literals() -> void` — A class name that only ever appears inside a string - a tool's rule list, a fixture, a scene path - is not a dependency. Counted as one, it inflates the class's…
- L372-378 `test_strip_literals_keeps_the_lines_shape() -> void` — The literal is blanked rather than removed, so the line's shape - and therefore a whole-word match next to it - is unchanged. A trailing comment is dropped.
- L381-392 `test_resource_refs_are_deduplicated_and_skip_addons() -> void`

Private:
- L11-41 `_script_fixture`
- L44-55 `_member_doc_fixture`
- L58-64 `_function_named`
- L69-74 `_entry_at`
- L77-94 `_scene_fixture`
- L142-156 `_annotation_fixture`

Uses: CodeIndexParser
Used by: —
Loads: res://Fixture/Thing.gd, res://Fixture/Thing.tscn, res://Scenes/Cards/CardUI.tscn, res://Data/json/units.json, res://Data/json/waves.json

