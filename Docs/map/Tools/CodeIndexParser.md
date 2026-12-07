<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/CodeIndexParser.gd` — `class_name CodeIndexParser` extends `RefCounted`

`872` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure parsing layer behind Tools/gen_code_index.gd. Every function here takes text in and returns plain Dictionaries: no file system access, no rendering, no CLI…

Sections: Constants · Public Methods · Private Methods
- L58 `class ScriptScan extends ` (members are not indexed)

Constants:
- L13 `TEST_DIR_PREFIX: String = "GDTest/"` — Tests live here; they get their own overview table so game code stays visible.
- L15 `RES_SCHEME: String = "res://"` — Every resource reference starts with this scheme.
- L17 `MAX_ITEM_KEYS: int = 24` — Caps that keep the generated artifacts cheap to read.
- L18 `MAX_DOC_CHARS: int = 160`
- L24 `OVERVIEW_ROLE_CHARS: int = 60` — The role cell in the overview table is capped harder than a page header, because the overview has a byte budget and one line per script (see overview_role()). T…
- L25 `MAX_REFS_LISTED: int = 20`
- L26 `HEADER_SCAN_LINES: int = 40`
- L27 `KEY_COLLECT_DEPTH: int = 3`

Public API:
- L32-33 `static normalized_text(text: String) -> String` — Normalises line endings, so CRLF and LF sources produce identical output.
- L36-39 `static repo_path(res_path: String) -> String`
- L45-51 `static parse_script(res_path: String, text: String) -> Dictionary` — Parses one script into a flat record. Only top-level declarations (column 0) are indexed; function bodies and inner-class members are skipped on purpose, which…
- L259-319 `static parse_scene(res_path: String, text: String) -> Dictionary` — Parses one .tscn into a summary plus its full node tree, so @onready paths and instanced scenes can be checked without opening the scene file.
- L325-330 `static node_depth(parent_path: String) -> int` — Depth of a .tscn node. The root carries no parent attribute; `parent="."` is a direct child of the root; every other parent path adds one level per segment, so…
- L334-357 `static parse_data_file(res_path: String, text: String) -> Dictionary` — Shape of one runtime data file, so balancing work rarely needs the JSON open.
- L370-383 `static apply_dependencies(infos: Array[Dictionary], texts: Dictionary, class_names: PackedStringArray) -> void` — Records which `class_name` symbols and res:// paths each script touches, so a page can answer "what else do I have to check if I change this?". Two scans, becau…
- L387-393 `static strip_comments(text: String) -> String` — Drops whole-line `#` comments, which keeps prose out of the dependency scan.
- L399-403 `static strip_literals(text: String) -> String` — Blanks every quoted literal (and a trailing `#` comment), so a dependency scan of the result only ever sees code. Offsets are preserved - a literal becomes spac…
- L407-431 `static line_without_literals(line: String) -> String` — One line with its quoted literals and comment replaced by spaces.
- L435-436 `static script_page_file(repo_path_value: String) -> String` — Core/Card.gd -> Core/Card.md, relative to the directory holding the map.
- L440-441 `static scene_page_file(repo_path_value: String) -> String` — Scenes/BattleScene/BattleScene.tscn -> .../BattleScene.scene.md
- L445-450 `static line_range(record: Dictionary) -> String` — `12` for a single line, `12-40` for a range.
- L454-466 `static declaration_detail(record: Dictionary, with_value: bool) -> String` — Type/argument/value suffix used by both the TSV rows and the detail pages.
- L473-476 `static overview_role(role: String) -> String` — A shorter role for the overview table only. The per-script page carries the full sentence; the overview has a hard byte budget it has to stay inside (see Tools/…
- L481-496 `static script_role(info: Dictionary) -> String` — The map's "role" cell: the file's own header doc when it has one, otherwise a structural summary, so the column is never empty for a real file.
- L500-505 `static dict_string(source: Dictionary, key: String, fallback: String = "") -> String`
- L508-516 `static dict_int(source: Dictionary, key: String, fallback: int = 0) -> int`
- L519-524 `static dict_array(source: Dictionary, key: String) -> Array`
- L527-538 `static dict_string_array(source: Dictionary, key: String) -> PackedStringArray`
- L541-546 `static dict_bool(source: Dictionary, key: String, fallback: bool = false) -> bool`
- L551-561 `static function_end(lines: PackedStringArray, from_index: int, start_line: int) -> int` — Last line of a function body: everything up to the next column-0 declaration, which is what makes `path:start-end` ranges safe to read directly.
- L567-579 `static header_end_index(lines: PackedStringArray) -> int` — End (0-based, exclusive) of the file's leading `##` block, or -1 when there is none. A `##` block that sits after a real declaration is a member's doc comment,…
- L584-594 `static has_declaration_before(lines: PackedStringArray, index: int) -> bool` — True when anything other than the class_name/extends preamble, an annotation, a comment or a blank line already appeared before `index`.
- L597-606 `static header_summary(lines: PackedStringArray, header_end: int) -> String`
- L609-610 `static doc_text(line: String) -> String`
- L614-624 `static join_doc(doc: PackedStringArray) -> String` — Joins a `##` block into one line, dropping empty lines and `@tag` metadata.
- L627-632 `static leading_identifier(text: String) -> String`
- L635-642 `static is_identifier_char(character: String) -> bool`
- L646-654 `static extract_between(text: String, prefix: String, suffix: String) -> String` — Text between the first `prefix` and the next `suffix` after it, or "".
- L659-660 `static attribute(line: String, attribute_name: String) -> String` — Value of a `name="value"` attribute inside a .tscn header line, or "". The leading space keeps `id="..."` from matching inside `uid="..."`.
- L663-676 `static parse_signal(line: String) -> Dictionary`
- L679-705 `static parse_function(signature: String, line_number: int) -> Dictionary`
- L709-732 `static parse_named_declaration(line: String, keyword: String) -> Dictionary` — Splits `var/const/static var NAME: TYPE = VALUE` into its three parts.
- L737-759 `static parse_enum(lines: PackedStringArray, start_index: int, header_line: String) -> Dictionary` — Reads `enum Name { A, B = 3 }` in both the one-line and the block form. `next` is the 0-based index of the first line after the enum.
- L762-774 `static enum_values(body: String) -> PackedStringArray`
- L778-789 `static signature_complete(signature: String) -> bool` — True once a (possibly wrapped) function header ends in `:` with balanced brackets.
- L792-793 `static is_resource_path_char(character: String) -> bool`
- L797-811 `static contains_word(text: String, word: String) -> bool` — Whole-word search, so `Unit` does not match `UnitUI`.
- L817-831 `static scan_resource_refs(text: String) -> PackedStringArray` — res:// paths referenced by a script (preload/load), deduplicated and without vendor paths. The scan starts after the `res://` scheme itself, otherwise the first…
- L836-849 `static collect_keys(values: Array, depth: int) -> PackedStringArray` — Union of the dictionary keys found in `values`, walking nested arrays and objects a few levels deep. Capped so a wide schema cannot bloat the map.
- L853-857 `static keys_of(raw_keys: Array) -> PackedStringArray` — Stringifies raw JSON keys (object roots), then dedupes, sorts and caps them.
- L860-870 `static finalize_keys(keys: PackedStringArray) -> PackedStringArray`

Private:
- L84-105 `_parse_script_line`
- L108-110 `_collect_doc`
- L114-133 `_parse_preamble_line`
- L141-156 `_parse_annotation_line`
- L159-163 `_annotated_declaration`
- L167-180 `_parse_member_line`
- L185-189 `_described`
- L192-198 `_parse_enum_line`
- L200-210 `_parse_variable_line`
- L216-230 `_parse_function_line`
- L234-253 `_script_record`

Uses: —
Used by: GDTest/CodeIndexTest.gd, GDTest/DiffReviewCommentTest.gd, GDTest/DiffReviewTest.gd, GDTest/OneWayDoorReviewTest.gd, GDTest/TriageParserTest.gd, Tools/DiffReviewFormatter.gd, Tools/DiffReviewParser.gd, Tools/OneWayDoorClassifier.gd, Tools/TriageParser.gd, Tools/check_navigation.gd, Tools/gen_code_index.gd, Tools/review_diff.gd, Tools/triage.gd
Loads: res://

