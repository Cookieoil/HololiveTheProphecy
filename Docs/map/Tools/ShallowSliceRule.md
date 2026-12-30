<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ShallowSliceRule.gd` — `class_name ShallowSliceRule` extends `RefCounted`

`205` lines · [back to the map](../../CODEBASE_MAP.md)

> Shallow-slicing rule behind Tools/review_diff.gd: a brand-new `*Helper`/`*Binding`/ `*Utils` file, or a new script whose public methods are mostly one-line pass…

Sections: Constants · Public Methods · Private Methods

Constants:
- L12 `RULE: String = "shallow_slice"`
- L14 `RULE_LAYER: String = "shallow_slice_layer"` — The pass-through shape, which `--strict` promotes to blocking: it is a measured ratio, not a name.
- L15 `SCRIPT_SUFFIX: String = ".gd"`
- L16 `GAME_PREFIXES: Array[String]`
- L18 `SLICE_SUFFIXES: Array[String]` — Basename suffixes that name a file for what it does to another file, not what it owns.
- L20 `MIN_PUBLIC_METHODS: int = 4` — How many public methods a new script needs before a pass-through ratio is read.
- L21 `PASSTHROUGH_RATIO: float = 0.6`

Public API:
- L27-34 `static findings(files: Array[Dictionary]) -> Array[Dictionary]` — Findings for a parsed diff: `shallow_slice` on a new game script born as a helper or made mostly of one-line delegations.

Private:
- L38-44 `_is_new_game_script`
- L47-63 `_file_findings`
- L66-99 `_passthrough_counts`
- L102-105 `_signature_complete`
- L108-112 `_inline_body`
- L115-135 `_header_end`
- L138-141 `_is_body_line`
- L144-156 `_is_passthrough`
- L159-171 `_code_text`
- L174-185 `_declared_name`
- L188-196 `_finding`
- L199-203 `_dict`

Uses: CodeIndexParser
Used by: Tools/DiffReviewParser.gd
Loads: —

