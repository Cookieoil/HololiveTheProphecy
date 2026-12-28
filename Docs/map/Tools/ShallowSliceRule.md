<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ShallowSliceRule.gd` — `class_name ShallowSliceRule` extends `RefCounted`

`155` lines · [back to the map](../../CODEBASE_MAP.md)

> Shallow-slicing rule behind Tools/review_diff.gd: a brand-new `*Helper`/`*Binding`/ `*Utils` file, or a new script whose public methods are mostly one-line pass…

Sections: Constants · Public Methods · Private Methods

Constants:
- L12 `RULE: String = "shallow_slice"`
- L13 `SCRIPT_SUFFIX: String = ".gd"`
- L14 `GAME_PREFIXES: Array[String]`
- L16 `SLICE_SUFFIXES: Array[String]` — Basename suffixes that name a file for what it does to another file, not what it owns.
- L18 `MIN_PUBLIC_METHODS: int = 4` — How many public methods a new script needs before a pass-through ratio is read.
- L19 `PASSTHROUGH_RATIO: float = 0.6`

Public API:
- L25-32 `static findings(files: Array[Dictionary]) -> Array[Dictionary]` — Findings for a parsed diff: `shallow_slice` on a new game script born as a helper or made mostly of one-line delegations.

Private:
- L36-42 `_is_new_game_script`
- L45-59 `_file_findings`
- L62-85 `_passthrough_counts`
- L88-91 `_is_body_line`
- L94-106 `_is_passthrough`
- L109-121 `_code_text`
- L124-135 `_declared_name`
- L138-146 `_finding`
- L149-153 `_dict`

Uses: CodeIndexParser
Used by: Tools/DiffReviewParser.gd
Loads: —

