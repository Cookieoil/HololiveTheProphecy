<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/review_diff.gd` extends `SceneTree`

`148` lines · [back to the map](../../CODEBASE_MAP.md)

> Second-pass reviewer for a branch: summarises the diff and flags the things a reviewer (human or the next agent) should look at, so the first look is a short re…

Sections: Constants · Lifecycle Methods · Private Methods

Constants:
- L35 `BASELINE_PATH: String = "res://Tools/slop_baseline.json"`
- L36 `ARG_BASE: String = "--base"`
- L37 `ARG_FORMAT: String = "--format"`
- L38 `ARG_OUTPUT: String = "--output"`
- L39 `ARG_STRICT: String = "--strict"`
- L40 `ARG_ADVERSARIAL: String = "--adversarial"`
- L41 `DEFAULT_BASE: String = "origin/main"`
- L42 `FORMAT_MARKDOWN: String = "markdown"`
- L43 `FORMAT_TEXT: String = "text"`
- L44 `GIT_FAILED: int = 2`
- L47 `MAP_DIR: String = "res://Docs/map"` — The generated map: its `Used by:` line is the measured fan-in that decides which changed scripts are trunk, whatever folder they happen to sit in.
- L48 `SCRIPT_SUFFIX: String = ".gd"`

Private:
- L52-76 `_initialize`
- L80-87 `_git_diff`
- L90-93 `_format`
- L96-97 `_is_markdown`
- L100-105 `_arg_value`
- L108-120 `_known_large_files`
- L123-134 `_measure_trunk_files`
- L137-146 `_write`

Uses: CodeIndexParser, DiffReviewFormatter, DiffReviewParser
Used by: —
Loads: res://Tools/slop_baseline.json, res://Docs/map

