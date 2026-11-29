<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/CodeIndexParser.gd` — `class_name CodeIndexParser` extends `RefCounted`

`869` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure parsing layer behind Tools/gen_code_index.gd. Every function here takes text in and returns plain Dictionaries: no file system access, no rendering, no CLI…

Sections: Constants · Public Methods · Private Methods
- L57 `class ScriptScan extends ` (members are not indexed)

Constants:
- L13 `TEST_DIR_PREFIX: String = "GDTest/"` — Tests live here; they get their own overview table so game code stays visible.
- L15 `RES_SCHEME: String = "res://"` — Every resource reference starts with this scheme.
- L17 `MAX_ITEM_KEYS: int = 24` — Caps that keep the generated artifacts cheap to read.
- L18 `MAX_DOC_CHARS: int = 160`
- L23 `OVERVIEW_ROLE_CHARS: int = 72` — The role cell in the overview table is capped harder than a page header, because the overview has a byte budget and one line per script (see overview_role()). 9…
- L24 `MAX_REFS_LISTED: int = 20`
- L25 `HEADER_SCAN_LINES: int = 40`
- L26 `KEY_COLLECT_DEPTH: int = 3`

Public API:
- L31-32 `static normalized_text(text: String) -> String` — Normalises line endings, so CRLF and LF sources produce identical output.
- L35-38 `static repo_path(res_path: String) -> String`
- L44-50 `static parse_script(res_path: String, text: String) -> Dictionary` — Parses one script into a flat record. Only top-level declarations (column 0) are indexed; function bodies and inner-class members are skipped on purpose, which…
- L258-316 `static parse_scene(res_path: String, text: String) -> Dictionary` — Parses one .tscn into a summary plus its full node tree, so @onready paths and instanced scenes can be checked without opening the scene file.
- L322-327 `static node_depth(parent_path: String) -> int` — Depth of a .tscn node. The root carries no parent attribute; `parent="."` is a direct child of the root; every other parent path adds one level per segment, so…
- L331-354 `static parse_data_file(res_path: String, text: String) -> Dictionary` — Shape of one runtime data file, so balancing work rarely needs the JSON open.
- L367-380 `static apply_dependencies(infos: Array[Dictionary], texts: Dictionary, class_names: PackedStringArray) -> void` — Records which `class_name` symbols and res:// paths each script touches, so a page can answer "what else do I have to check if I change this?". Two scans, becau…
- L384-390 `static strip_comments(text: String) -> String` — Drops whole-line `#` comments, which keeps prose out of the dependency scan.
- L396-400 `static strip_literals(text: String) -> String` — Blanks every quoted literal (and a trailing `#` comment), so a dependency scan of the result only ever sees code. Offsets are preserved - a literal becomes spac…
- L404-428 `static line_without_literals(line: String) -> String` — One line with its quoted literals and comment replaced by spaces.
- L432-433 `static script_page_file(repo_path_value: String) -> String` — Core/Card.gd -> Core/Card.md, relative to the directory holding the map.
- L437-438 `static scene_page_file(repo_path_value: String) -> String` — Scenes/BattleScene/BattleScene.tscn -> .../BattleScene.scene.md
- L442-447 `static line_range(record: Dictionary) -> String` — `12` for a single line, `12-40` for a range.
- L451-463 `static declaration_detail(record: Dictionary, with_value: bool) -> String` — Type/argument/value suffix used by both the TSV rows and the detail pages.
- L470-473 `static overview_role(role: String) -> String` — A shorter role for the overview table only. The per-script page carries the full sentence; the overview has a hard byte budget it has to stay inside (see Tools/…
- L478-493 `static script_role(info: Dictionary) -> String` — The map's "role" cell: the file's own header doc when it has one, otherwise a structural summary, so the column is never empty for a real file.
- L497-502 `static dict_string(source: Dictionary, key: String, fallback: String = "") -> String`
- L505-513 `static dict_int(source: Dictionary, key: String, fallback: int = 0) -> int`
- L516-521 `static dict_array(source: Dictionary, key: String) -> Array`
- L524-535 `static dict_string_array(source: Dictionary, key: String) -> PackedStringArray`
- L538-543 `static dict_bool(source: Dictionary, key: String, fallback: bool = false) -> bool`
- L548-558 `static function_end(lines: PackedStringArray, from_index: int, start_line: int) -> int` — Last line of a function body: everything up to the next column-0 declaration, which is what makes `path:start-end` ranges safe to read directly.
- L564-576 `static header_end_index(lines: PackedStringArray) -> int` — End (0-based, exclusive) of the file's leading `##` block, or -1 when there is none. A `##` block that sits after a real declaration is a member's doc comment,…
- L581-591 `static has_declaration_before(lines: PackedStringArray, index: int) -> bool` — True when anything other than the class_name/extends preamble, an annotation, a comment or a blank line already appeared before `index`.
- L594-603 `static header_summary(lines: PackedStringArray, header_end: int) -> String`
- L606-607 `static doc_text(line: String) -> String`
- L611-621 `static join_doc(doc: PackedStringArray) -> String` — Joins a `##` block into one line, dropping empty lines and `@tag` metadata.
- L624-629 `static leading_identifier(text: String) -> String`
- L632-639 `static is_identifier_char(character: String) -> bool`
- L643-651 `static extract_between(text: String, prefix: String, suffix: String) -> String` — Text between the first `prefix` and the next `suffix` after it, or "".
- L656-657 `static attribute(line: String, attribute_name: String) -> String` — Value of a `name="value"` attribute inside a .tscn header line, or "". The leading space keeps `id="..."` from matching inside `uid="..."`.
- L660-673 `static parse_signal(line: String) -> Dictionary`
- L676-702 `static parse_function(signature: String, line_number: int) -> Dictionary`
- L706-729 `static parse_named_declaration(line: String, keyword: String) -> Dictionary` — Splits `var/const/static var NAME: TYPE = VALUE` into its three parts.
- L734-756 `static parse_enum(lines: PackedStringArray, start_index: int, header_line: String) -> Dictionary` — Reads `enum Name { A, B = 3 }` in both the one-line and the block form. `next` is the 0-based index of the first line after the enum.
- L759-771 `static enum_values(body: String) -> PackedStringArray`
- L775-786 `static signature_complete(signature: String) -> bool` — True once a (possibly wrapped) function header ends in `:` with balanced brackets.
- L789-790 `static is_resource_path_char(character: String) -> bool`
- L794-808 `static contains_word(text: String, word: String) -> bool` — Whole-word search, so `Unit` does not match `UnitUI`.
- L814-828 `static scan_resource_refs(text: String) -> PackedStringArray` — res:// paths referenced by a script (preload/load), deduplicated and without vendor paths. The scan starts after the `res://` scheme itself, otherwise the first…
- L833-846 `static collect_keys(values: Array, depth: int) -> PackedStringArray` — Union of the dictionary keys found in `values`, walking nested arrays and objects a few levels deep. Capped so a wide schema cannot bloat the map.
- L850-854 `static keys_of(raw_keys: Array) -> PackedStringArray` — Stringifies raw JSON keys (object roots), then dedupes, sorts and caps them.
- L857-867 `static finalize_keys(keys: PackedStringArray) -> PackedStringArray`

Private:
- L83-104 `_parse_script_line`
- L107-109 `_collect_doc`
- L113-132 `_parse_preamble_line`
- L140-155 `_parse_annotation_line`
- L158-162 `_annotated_declaration`
- L166-179 `_parse_member_line`
- L184-188 `_described`
- L191-197 `_parse_enum_line`
- L199-209 `_parse_variable_line`
- L215-229 `_parse_function_line`
- L233-252 `_script_record`

Uses: —
Used by: GDTest/CodeIndexTest.gd, GDTest/DiffReviewTest.gd, GDTest/TriageParserTest.gd, Tools/DiffReviewFormatter.gd, Tools/DiffReviewParser.gd, Tools/TriageParser.gd, Tools/check_navigation.gd, Tools/gen_code_index.gd, Tools/review_diff.gd, Tools/triage.gd
Loads: res://

